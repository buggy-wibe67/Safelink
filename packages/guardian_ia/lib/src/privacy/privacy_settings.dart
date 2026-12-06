// SPDX-License-Identifier: Apache-2.0
// SPDX-FileCopyrightText: 2026 SafeLink contributors

/// Paramètres de confidentialité de Guardian, contrôlés par l'utilisateur
/// protégé (et, pour certains, par l'association avec un adulte de
/// confiance). Valeurs par défaut protectrices de la vie privée.
library;

import 'dart:convert';

import 'package:crypto/crypto.dart';

import '../models.dart';

/// Clé opaque (hachage salé) d'un identifiant, ex. un ID Matrix : Guardian
/// ne manipule jamais l'identifiant en clair. Le sel est propre à l'appareil.
String opaqueKey(String salt, String id) =>
    sha256.convert(utf8.encode('$salt|$id')).toString().substring(0, 24);

class PrivacySettings {
  /// Analyse locale activée.
  final bool analysisEnabled;
  final bool analyzeIncoming;
  final bool analyzeOutgoing;

  /// Autoriser un moteur d'IA locale (classificateur / LLM sur l'appareil).
  /// Désactivé par défaut.
  final bool allowLocalAi;

  /// Autoriser des alertes vers un adulte de confiance. Désactivé par défaut
  /// et sans effet en v0.2 hors mode démonstration.
  final bool allowTrustedAdultAlerts;

  /// Catégories pour lesquelles une alerte exige le consentement explicite
  /// de l'utilisateur protégé au moment de l'alerte (détresse par défaut).
  final Set<RiskCategory> requireConsentFor;

  /// Mode démonstration : comptes et conversations fictifs uniquement.
  final bool demoMode;

  const PrivacySettings({
    this.analysisEnabled = false,
    this.analyzeIncoming = true,
    this.analyzeOutgoing = true,
    this.allowLocalAi = false,
    this.allowTrustedAdultAlerts = false,
    this.requireConsentFor = const {RiskCategory.selfHarm},
    this.demoMode = false,
  });

  bool shouldAnalyze(MessageDirection d) =>
      analysisEnabled &&
      (d == MessageDirection.incoming ? analyzeIncoming : analyzeOutgoing);

  PrivacySettings copyWith({
    bool? analysisEnabled,
    bool? analyzeIncoming,
    bool? analyzeOutgoing,
    bool? allowLocalAi,
    bool? allowTrustedAdultAlerts,
    Set<RiskCategory>? requireConsentFor,
    bool? demoMode,
  }) =>
      PrivacySettings(
        analysisEnabled: analysisEnabled ?? this.analysisEnabled,
        analyzeIncoming: analyzeIncoming ?? this.analyzeIncoming,
        analyzeOutgoing: analyzeOutgoing ?? this.analyzeOutgoing,
        allowLocalAi: allowLocalAi ?? this.allowLocalAi,
        allowTrustedAdultAlerts:
            allowTrustedAdultAlerts ?? this.allowTrustedAdultAlerts,
        requireConsentFor: requireConsentFor ?? this.requireConsentFor,
        demoMode: demoMode ?? this.demoMode,
      );

  Map<String, Object?> toJson() => {
        'analysisEnabled': analysisEnabled,
        'analyzeIncoming': analyzeIncoming,
        'analyzeOutgoing': analyzeOutgoing,
        'allowLocalAi': allowLocalAi,
        'allowTrustedAdultAlerts': allowTrustedAdultAlerts,
        'requireConsentFor': [for (final c in requireConsentFor) c.name],
        'demoMode': demoMode,
      };

  factory PrivacySettings.fromJson(Map<String, Object?> j) => PrivacySettings(
        analysisEnabled: j['analysisEnabled'] == true,
        analyzeIncoming: j['analyzeIncoming'] != false,
        analyzeOutgoing: j['analyzeOutgoing'] != false,
        allowLocalAi: j['allowLocalAi'] == true,
        allowTrustedAdultAlerts: j['allowTrustedAdultAlerts'] == true,
        requireConsentFor: {
          for (final n in (j['requireConsentFor'] as List? ?? ['selfHarm']))
            ...RiskCategory.values.where((c) => c.name == n),
        },
        demoMode: j['demoMode'] == true,
      );
}
