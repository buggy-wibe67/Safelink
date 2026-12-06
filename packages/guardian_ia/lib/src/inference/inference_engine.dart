// SPDX-License-Identifier: Apache-2.0
// SPDX-FileCopyrightText: 2026 SafeLink contributors

/// Interface commune des moteurs d'inférence de Guardian.
///
/// Guardian ne dépend d'aucun moteur en particulier : le moteur de règles
/// est toujours présent ; un classificateur léger et un modèle contextuel
/// (LLM local) sont optionnels et interchangeables.
library;

import '../analysis/context.dart';
import '../models.dart';

/// Rôle d'un moteur dans le pipeline.
enum EngineKind {
  /// Règles déterministes : toutes plateformes, hors ligne, rapide.
  rules,

  /// Classificateur spécialisé léger (ex. ONNX/TFLite, quelques Mo).
  classifier,

  /// Modèle contextuel génératif (LLM local), consulté en cas de doute.
  contextual,
}

enum EngineAvailability {
  ready,
  notInstalled,
  unsupportedPlatform,
  disabled,
  error
}

class EngineStatus {
  final EngineAvailability availability;
  final String detail;
  const EngineStatus(this.availability, [this.detail = '']);
  bool get isReady => availability == EngineAvailability.ready;
  @override
  String toString() =>
      '${availability.name}${detail.isEmpty ? '' : ' ($detail)'}';
}

class InferenceRequest {
  final GuardianMessage message;
  final ConversationContext context;
  final DataScope scope;

  /// Signaux déjà produits par les étapes précédentes (lecture seule).
  final List<RiskSignal> priorSignals;

  const InferenceRequest({
    required this.message,
    this.context = ConversationContext.empty,
    this.scope = DataScope.real,
    this.priorSignals = const [],
  });
}

class InferenceOutcome {
  final List<RiskSignal> signals;

  /// Le moteur a tourné mais ne se prononce pas.
  final bool abstained;

  /// Non nul si le moteur n'a pas pu tourner.
  final String? unavailableReason;

  const InferenceOutcome(this.signals, {this.abstained = false})
      : unavailableReason = null;
  const InferenceOutcome.unavailable(String reason)
      : signals = const [],
        abstained = false,
        unavailableReason = reason;

  bool get ran => unavailableReason == null;
}

abstract interface class GuardianInferenceEngine {
  String get id;
  EngineKind get kind;

  /// Disponibilité actuelle (modèle installé, plateforme, service local…).
  Future<EngineStatus> status();

  /// Analyse locale. Ne doit jamais lever d'exception : en cas d'erreur,
  /// renvoyer [InferenceOutcome.unavailable].
  Future<InferenceOutcome> infer(InferenceRequest request);
}
