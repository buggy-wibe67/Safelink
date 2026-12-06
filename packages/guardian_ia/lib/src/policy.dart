/// Politique de décision : transforme des signaux en une action.
///
/// La politique est pure et déterministe : mêmes signaux => même verdict.
/// Elle ne déclenche aucun envoi réseau ; le client décide de l'UI.
library;

import 'models.dart';

class PolicyThresholds {
  /// Confiance minimale pour qu'un signal soit pris en compte.
  final double minConfidence;

  /// Gravité à partir de laquelle on avertit / confirme / bloque.
  final Severity warnAt;
  final Severity confirmAt;
  final Severity blockAt;

  /// Catégories toujours escaladées au moins à [GuardianAction.confirmOrHide].
  final Set<RiskCategory> alwaysConfirm;

  const PolicyThresholds({
    this.minConfidence = 0.5,
    this.warnAt = Severity.low,
    this.confirmAt = Severity.medium,
    this.blockAt = Severity.critical,
    this.alwaysConfirm = const {},
  });

  /// Profil pour un enfant : plus protecteur.
  static const child = PolicyThresholds(
    minConfidence: 0.4,
    warnAt: Severity.low,
    confirmAt: Severity.medium,
    blockAt: Severity.high,
    alwaysConfirm: {RiskCategory.grooming, RiskCategory.sexualContent},
  );

  /// Profil adolescent.
  static const teen = PolicyThresholds(
    minConfidence: 0.5,
    warnAt: Severity.low,
    confirmAt: Severity.medium,
    blockAt: Severity.critical,
    alwaysConfirm: {RiskCategory.grooming},
  );

  /// Profil adulte : avertissements seulement, sauf gravité critique.
  static const adult = PolicyThresholds(
    minConfidence: 0.6,
    warnAt: Severity.medium,
    confirmAt: Severity.high,
    blockAt: Severity.critical,
  );
}

class DecisionPolicy {
  final PolicyThresholds thresholds;

  const DecisionPolicy([this.thresholds = const PolicyThresholds()]);

  GuardianVerdict decide(List<RiskSignal> signals, {bool degraded = false}) {
    final kept =
        signals.where((s) => s.confidence >= thresholds.minConfidence).toList();
    if (kept.isEmpty) {
      return GuardianVerdict(
          action: GuardianAction.allow, signals: const [], degraded: degraded);
    }
    var max = kept.first.severity;
    for (final s in kept) {
      max = SeverityOrder.max(max, s.severity);
    }

    var action = GuardianAction.allow;
    if (max >= thresholds.blockAt) {
      action = GuardianAction.block;
    } else if (max >= thresholds.confirmAt) {
      action = GuardianAction.confirmOrHide;
    } else if (max >= thresholds.warnAt) {
      action = GuardianAction.warn;
    }
    final forceConfirm =
        kept.any((s) => thresholds.alwaysConfirm.contains(s.category));
    if (forceConfirm && action.index < GuardianAction.confirmOrHide.index) {
      action = GuardianAction.confirmOrHide;
    }

    return GuardianVerdict(
      action: action,
      maxSeverity: max,
      signals: List.unmodifiable(kept),
      degraded: degraded,
    );
  }
}
