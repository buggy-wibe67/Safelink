// SPDX-License-Identifier: Apache-2.0
// SPDX-FileCopyrightText: 2026 SafeLink contributors

/// Types de base du moteur Guardian IA.
///
/// Aucun de ces types ne dépend du SDK Matrix : le client convertit ses
/// événements déchiffrés *sur l'appareil* en [GuardianMessage].
library;

import 'analysis/context.dart' show ContextAssessment;
import 'policy/decision_engine.dart' show GuardianDecision;
import 'taxonomy.dart';

/// Sens du message par rapport à l'utilisateur protégé.
enum MessageDirection { incoming, outgoing }

/// Catégories de risque.
///
/// Il n'existe volontairement aucune catégorie liée à l'identité,
/// l'orientation sexuelle, la religion, les opinions ou les confidences :
/// ces sujets ne sont jamais un risque en soi.
enum RiskCategory {
  harassment,
  threat,
  selfHarm,
  sexualContent,
  grooming,
  blackmail,
  personalData,
  scam,
}

/// Gravité d'un signal, ordonnée.
enum Severity { low, medium, high, critical }

extension SeverityOrder on Severity {
  bool operator >=(Severity other) => index >= other.index;
  bool operator >(Severity other) => index > other.index;
  Severity bump() =>
      Severity.values[(index + 1).clamp(0, Severity.values.length - 1)];
  static Severity max(Severity a, Severity b) => a.index >= b.index ? a : b;
}

/// Origine des données analysées. En v0.2, seul [synthetic] est utilisé
/// pour les moteurs expérimentaux (Ollama).
enum DataScope { synthetic, real }

/// Message soumis à l'analyse. Le texte est déjà en clair sur l'appareil ;
/// le moteur ne le persiste pas et ne le transmet pas.
class GuardianMessage {
  final String text;
  final MessageDirection direction;

  /// Identifiant opaque de l'expéditeur (ex. hachage salé de l'ID Matrix),
  /// utilisé uniquement pour le contexte (répétition, routage des alertes).
  final String? senderKey;
  final DateTime? timestamp;

  const GuardianMessage({
    required this.text,
    required this.direction,
    this.senderKey,
    this.timestamp,
  });
}

/// Modificateur contextuel appliqué à un signal (pour l'explicabilité).
class Modifier {
  final String id;
  final double factor;
  final String description;
  const Modifier(this.id, this.factor, this.description);
  @override
  String toString() => '$id×$factor';
}

/// Un signal de risque produit par un moteur.
class RiskSignal {
  final RiskCategory category;
  final Severity severity;

  /// Confiance entre 0 et 1, après modificateurs.
  final double confidence;

  /// Origine : `rule:<id>`, `context:<id>`, `classifier:<id>`, `llm:<id>`.
  final String source;

  /// Explication courte, qui ne recopie jamais le message.
  final String reason;

  final List<Modifier> modifiers;

  /// Catégories de la taxonomie v1 (vide = correspondance par défaut,
  /// voir `labelsOf`).
  final Set<GuardianCategory> labels;

  const RiskSignal({
    required this.category,
    required this.severity,
    required this.confidence,
    required this.source,
    required this.reason,
    this.modifiers = const [],
    this.labels = const {},
  });

  RiskSignal copyWith({
    Severity? severity,
    double? confidence,
    List<Modifier>? modifiers,
  }) =>
      RiskSignal(
        category: category,
        severity: severity ?? this.severity,
        confidence: (confidence ?? this.confidence).clamp(0.0, 1.0),
        source: source,
        reason: reason,
        modifiers: modifiers ?? this.modifiers,
        labels: labels,
      );

  bool get isFromLlm => source.startsWith('llm:');

  @override
  String toString() =>
      'RiskSignal(${category.name}, ${severity.name}, ${confidence.toStringAsFixed(2)}, $source, $modifiers)';
}

/// Action recommandée au client.
enum GuardianAction {
  /// Aucun signal retenu. Cela NE signifie PAS que le message est sûr.
  none,

  /// Signaux faibles ou contradictoires : le moteur s'abstient.
  abstain,

  /// Information discrète (ex. « tu partages ton numéro »).
  inform,

  /// Sortant : confirmation avant envoi. Entrant : contenu masqué avec
  /// bouton « Afficher quand même ».
  confirmOrHide,

  /// Contenu masqué localement + aide et signalement proposés.
  protect,
}

extension GuardianActionOrder on GuardianAction {
  bool operator >=(GuardianAction other) => index >= other.index;
}

/// Mode d'analyse effectivement utilisé.
enum AnalysisMode {
  rulesOnly,
  rulesAndClassifier,
  rulesAndLocalAi,
  unavailable
}

/// Verdict final du moteur.
class GuardianVerdict {
  final GuardianAction action;

  /// Proposer des ressources d'aide (détresse). N'empêche jamais l'envoi.
  final bool offerSupport;

  /// Le verdict pourrait justifier une alerte à un adulte de confiance,
  /// sous réserve des paramètres de confidentialité et du routage.
  final bool escalationCandidate;

  final Severity? maxSeverity;
  final List<RiskSignal> signals;

  /// Incertitude globale entre 0 (sûr de son verdict) et 1.
  final double uncertainty;

  final AnalysisMode mode;

  /// Un moteur demandé était indisponible ou a échoué.
  final bool degraded;

  /// Décision du moteur déterministe v0.3 (`DecisionEngine`).
  final GuardianDecision? decision;

  /// Évaluation du contexte (éphémère, sans contenu).
  final ContextAssessment? context;

  const GuardianVerdict({
    required this.action,
    required this.signals,
    this.offerSupport = false,
    this.escalationCandidate = false,
    this.maxSeverity,
    this.uncertainty = 0,
    this.mode = AnalysisMode.rulesOnly,
    this.degraded = false,
    this.decision,
    this.context,
  });

  GuardianVerdict withDecision(
          GuardianDecision decision, ContextAssessment context) =>
      GuardianVerdict(
        action: action,
        signals: signals,
        offerSupport: offerSupport,
        escalationCandidate: escalationCandidate,
        maxSeverity: maxSeverity,
        uncertainty: uncertainty,
        mode: mode,
        degraded: degraded,
        decision: decision,
        context: context,
      );

  Set<RiskCategory> get categories => {for (final s in signals) s.category};

  /// Intervention visible pour l'utilisateur (mesure des faux positifs).
  bool get intervenes => action >= GuardianAction.confirmOrHide || offerSupport;

  @override
  String toString() => 'GuardianVerdict(${action.name}, support=$offerSupport, '
      'escalade=$escalationCandidate, max=${maxSeverity?.name}, '
      'incertitude=${uncertainty.toStringAsFixed(2)}, $signals)';
}
