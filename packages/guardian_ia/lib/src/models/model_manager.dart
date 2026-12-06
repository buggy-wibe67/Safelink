// SPDX-License-Identifier: Apache-2.0
// SPDX-FileCopyrightText: 2026 SafeLink contributors

/// Gestion des modèles d'IA embarqués (fondation v0.2).
///
/// Garanties :
/// * aucun téléchargement automatique : il faut un consentement explicite
///   portant sur le modèle et sa taille exacte ;
/// * plafond de taille par profil matériel ;
/// * vérification SHA-256 avant activation, suppression sinon ;
/// * liste blanche de licences ; les licences « à examiner » sont refusées
///   tant qu'elles n'ont pas été validées ;
/// * aucune télémétrie : ce module ne fait aucune requête lui-même, il
///   délègue à un [ModelFetcher] fourni par l'application.
library;

import 'dart:typed_data';

import 'package:crypto/crypto.dart';

enum ModelTask { classifier, contextual }

enum ModelFormat { gguf, onnx, tflite, litertlm }

enum HardwareProfile {
  lowEndPhone,
  midPhone,
  highPhone,
  desktopCpu,
  desktopGpu
}

class HardwareInfo {
  final int ramMb;
  final int cpuCores;
  final bool isMobile;
  final bool hasDedicatedGpu;
  const HardwareInfo({
    required this.ramMb,
    required this.cpuCores,
    required this.isMobile,
    this.hasDedicatedGpu = false,
  });
}

/// Budget par profil : tâches autorisées et taille maximale cumulée.
class ProfileBudget {
  final Set<ModelTask> tasks;
  final int maxTotalBytes;
  const ProfileBudget(this.tasks, this.maxTotalBytes);
}

const _mb = 1024 * 1024;

const profileBudgets = <HardwareProfile, ProfileBudget>{
  HardwareProfile.lowEndPhone: ProfileBudget({}, 0), // règles seules
  HardwareProfile.midPhone: ProfileBudget({ModelTask.classifier}, 150 * _mb),
  HardwareProfile.highPhone:
      ProfileBudget({ModelTask.classifier, ModelTask.contextual}, 1500 * _mb),
  HardwareProfile.desktopCpu:
      ProfileBudget({ModelTask.classifier, ModelTask.contextual}, 2500 * _mb),
  HardwareProfile.desktopGpu:
      ProfileBudget({ModelTask.classifier, ModelTask.contextual}, 5000 * _mb),
};

HardwareProfile selectProfile(HardwareInfo hw) {
  if (hw.isMobile) {
    if (hw.ramMb < 4096 || hw.cpuCores < 6) return HardwareProfile.lowEndPhone;
    if (hw.ramMb < 8192) return HardwareProfile.midPhone;
    return HardwareProfile.highPhone;
  }
  return hw.hasDedicatedGpu && hw.ramMb >= 8192
      ? HardwareProfile.desktopGpu
      : HardwareProfile.desktopCpu;
}

enum LicenseVerdict { allowed, needsReview, rejected }

class LicensePolicy {
  static const allowed = {'Apache-2.0', 'MIT', 'BSD-3-Clause', 'BSD-2-Clause'};

  /// Licences de modèles avec conditions d'usage à examiner au cas par cas.
  static const review = {
    'Gemma-Terms',
    'Llama-3.2-Community',
    'Llama-3.1-Community',
    'Qwen-License',
  };

  static LicenseVerdict check(String spdx) => allowed.contains(spdx)
      ? LicenseVerdict.allowed
      : review.contains(spdx)
          ? LicenseVerdict.needsReview
          : LicenseVerdict.rejected;
}

class ModelManifest {
  final String id;
  final String name;
  final ModelTask task;
  final ModelFormat format;
  final String license;
  final Uri source;
  final String sha256;
  final int sizeBytes;
  final int minRamMb;

  const ModelManifest({
    required this.id,
    required this.name,
    required this.task,
    required this.format,
    required this.license,
    required this.source,
    required this.sha256,
    required this.sizeBytes,
    required this.minRamMb,
  });
}

/// Consentement explicite à un téléchargement, lié au modèle et à sa taille.
class DownloadConsent {
  final String modelId;
  final int acknowledgedSizeBytes;
  final DateTime givenAt;
  const DownloadConsent(this.modelId, this.acknowledgedSizeBytes, this.givenAt);
}

abstract interface class ModelFetcher {
  Future<Uint8List> fetch(Uri source);
}

abstract interface class ModelStorage {
  Future<void> write(String id, Uint8List bytes);
  Future<void> delete(String id);
  Future<Set<String>> list();
}

class ModelInstallException implements Exception {
  final String message;
  ModelInstallException(this.message);
  @override
  String toString() => 'ModelInstallException: $message';
}

class ModelManager {
  final ModelFetcher fetcher;
  final ModelStorage storage;
  final HardwareInfo hardware;
  final Set<String> licensesValidatedByProject;

  ModelManager({
    required this.fetcher,
    required this.storage,
    required this.hardware,
    this.licensesValidatedByProject = const {},
  });

  HardwareProfile get profile => selectProfile(hardware);

  /// Raison du refus, ou null si le modèle est installable.
  String? checkInstallable(ModelManifest m, {int alreadyInstalledBytes = 0}) {
    final budget = profileBudgets[profile]!;
    if (!budget.tasks.contains(m.task)) {
      return 'Tâche ${m.task.name} non prévue pour le profil ${profile.name}';
    }
    if (alreadyInstalledBytes + m.sizeBytes > budget.maxTotalBytes) {
      return 'Taille au-delà du budget du profil ${profile.name}';
    }
    if (hardware.ramMb < m.minRamMb) return 'Mémoire insuffisante';
    switch (LicensePolicy.check(m.license)) {
      case LicenseVerdict.rejected:
        return 'Licence non autorisée : ${m.license}';
      case LicenseVerdict.needsReview:
        if (!licensesValidatedByProject.contains(m.license)) {
          return 'Licence à examiner avant usage : ${m.license}';
        }
      case LicenseVerdict.allowed:
        break;
    }
    if (!RegExp(r'^[0-9a-f]{64}$').hasMatch(m.sha256)) {
      return 'Empreinte SHA-256 absente ou invalide';
    }
    if (m.source.scheme != 'https') return 'Source non HTTPS';
    return null;
  }

  /// Installe un modèle après consentement explicite et vérification.
  Future<void> install(ModelManifest m, DownloadConsent consent,
      {int alreadyInstalledBytes = 0}) async {
    if (consent.modelId != m.id ||
        consent.acknowledgedSizeBytes != m.sizeBytes) {
      throw ModelInstallException(
          'Consentement absent ou ne correspondant pas');
    }
    final refusal =
        checkInstallable(m, alreadyInstalledBytes: alreadyInstalledBytes);
    if (refusal != null) throw ModelInstallException(refusal);
    final bytes = await fetcher.fetch(m.source);
    if (bytes.length != m.sizeBytes) {
      throw ModelInstallException('Taille inattendue');
    }
    final digest = sha256.convert(bytes).toString();
    if (digest != m.sha256) {
      throw ModelInstallException('Empreinte SHA-256 invalide : modèle rejeté');
    }
    await storage.write(m.id, bytes);
  }

  Future<void> remove(String id) => storage.delete(id);
}
