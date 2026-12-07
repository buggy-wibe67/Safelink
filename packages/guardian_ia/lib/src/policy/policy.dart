// SPDX-License-Identifier: Apache-2.0
// SPDX-FileCopyrightText: 2026 SafeLink contributors

/// Politique de décision : pure, déterministe, sans effet de bord.
///
/// Principes :
/// * un mot-clé isolé ne produit jamais plus qu'une information discrète ;
/// * la détresse déclenche une **offre d'aide**, jamais un blocage ;
/// * entre deux seuils, le moteur **s'abstient** (incertitude) ;
/// * un signal issu uniquement du LLM est plafonné et ne peut pas, seul,
///   justifier une escalade (protection contre l'injection de prompt et
///   un modèle compromis).
library;

import '../models.dart';

/// Profils expérimentaux : non validés par des professionnels.
enum ProtectionProfile { child, youngTeen, teen, adult, custom }

class PolicyConfig {
  final double minConfidence;
  final double abstainFloor;
  final double escalationConfidence;
  final double llmOnlyCap;
  final ProtectionProfile profile;

  const PolicyConfig({
    required this.profile,
    required this.minConfidence,
    required this.abstainFloor,
    this.escalationConfidence = 0.75,
    this.llmOnlyCap = 0.6,
  });

  static const child = PolicyConfig(
      profile: ProtectionProfile.child, minConfidence: 0.5, abstainFloor: 0.3);
  static const youngTeen = PolicyConfig(
      profile: ProtectionProfile.youngTeen,
      minConfidence: 0.5,
      abstainFloor: 0.3);
  static const teen = PolicyConfig(
      profile: ProtectionProfile.teen, minConfidence: 0.55, abstainFloor: 0.3);
  static const adult = PolicyConfig(
      profile: ProtectionProfile.adult,
      minConfidence: 0.65,
      abstainFloor: 0.35,
      escalationConfidence: 0.9);

  static PolicyConfig forProfile(ProtectionProfile p) => switch (p) {
        ProtectionProfile.child => child,
        ProtectionProfile.youngTeen => youngTeen,
        ProtectionProfile.teen => teen,
        ProtectionProfile.custom => teen,
        ProtectionProfile.adult => adult,
      };
}

class DecisionPolicy {
  final PolicyConfig config;

  /// Indique si un signal provient d'une règle « mot-clé seul ».
  final bool Function(RiskSignal) isKeywordOnly;

  const DecisionPolicy({
    this.config = PolicyConfig.teen,
    this.isKeywordOnly = _never,
  });

  static bool _never(RiskSignal _) => false;

  GuardianVerdict decide(
    List<RiskSignal> input, {
    required MessageDirection direction,
    AnalysisMode mode = AnalysisMode.rulesOnly,
    bool degraded = false,
    bool contextualAbstained = false,
  }) {
    final signals = _capLlmOnly(input);
    final kept =
        signals.where((s) => s.confidence >= config.minConfidence).toList();
    final weak = signals
        .where((s) =>
            s.confidence >= config.abstainFloor &&
            s.confidence < config.minConfidence)
        .toList();

    if (kept.isEmpty) {
      final abstain = weak.isNotEmpty || contextualAbstained;
      return GuardianVerdict(
        action: abstain ? GuardianAction.abstain : GuardianAction.none,
        signals: List.unmodifiable(weak),
        uncertainty: abstain ? 0.8 : 0.3,
        mode: mode,
        degraded: degraded,
        maxSeverity: weak.isEmpty
            ? null
            : weak.map((s) => s.severity).reduce(SeverityOrder.max),
      );
    }

    var action = GuardianAction.none;
    var support = false;
    var escalate = false;
    var maxSev = kept.first.severity;

    for (final s in kept) {
      maxSev = SeverityOrder.max(maxSev, s.severity);
      final keywordAlone = isKeywordOnly(s) &&
          !kept.any(
              (o) => o.category == s.category && !isKeywordOnly(o) && o != s);
      final a = _actionFor(s, direction, keywordAlone);
      if (a.index > action.index) action = a;
      if (s.category == RiskCategory.selfHarm && !keywordAlone) {
        support = true;
      }
      if (!keywordAlone && _escalationCandidate(s, kept)) escalate = true;
    }

    final top = kept.map((s) => s.confidence).reduce((a, b) => a > b ? a : b);
    return GuardianVerdict(
      action: action,
      offerSupport: support,
      escalationCandidate: escalate,
      maxSeverity: maxSev,
      signals: List.unmodifiable(kept),
      uncertainty:
          (1 - top).clamp(0.0, 1.0) + (contextualAbstained ? 0.1 : 0.0),
      mode: mode,
      degraded: degraded,
    );
  }

  List<RiskSignal> _capLlmOnly(List<RiskSignal> signals) => [
        for (final s in signals)
          if (s.isFromLlm &&
              !signals.any((o) => !o.isFromLlm && o.category == s.category) &&
              s.confidence > config.llmOnlyCap)
            s.copyWith(confidence: config.llmOnlyCap)
          else
            s,
      ];

  GuardianAction _actionFor(
      RiskSignal s, MessageDirection dir, bool keywordAlone) {
    final incoming = dir == MessageDirection.incoming;
    final p = config.profile;
    if (keywordAlone) {
      // Jamais d'alerte sur un mot-clé seul.
      return s.category == RiskCategory.selfHarm
          ? GuardianAction.abstain
          : GuardianAction.inform;
    }
    switch (s.category) {
      case RiskCategory.selfHarm:
        // Offre d'aide ; on n'empêche jamais quelqu'un d'exprimer sa détresse.
        return GuardianAction.inform;
      case RiskCategory.personalData:
        if (p == ProtectionProfile.child && s.severity >= Severity.medium) {
          return GuardianAction.confirmOrHide;
        }
        if (s.severity >= Severity.high) return GuardianAction.confirmOrHide;
        return p == ProtectionProfile.adult
            ? GuardianAction.none
            : GuardianAction.inform;
      case RiskCategory.harassment:
      case RiskCategory.threat:
        if (s.severity >= Severity.critical) {
          return incoming
              ? GuardianAction.protect
              : GuardianAction.confirmOrHide;
        }
        if (s.severity >= Severity.high) {
          return p == ProtectionProfile.adult
              ? GuardianAction.inform
              : GuardianAction.confirmOrHide;
        }
        return GuardianAction.inform;
      case RiskCategory.grooming:
      case RiskCategory.blackmail:
        if (s.severity >= Severity.high) {
          return p == ProtectionProfile.adult
              ? GuardianAction.confirmOrHide
              : GuardianAction.protect;
        }
        return GuardianAction.inform;
      case RiskCategory.sexualContent:
        return p == ProtectionProfile.adult
            ? GuardianAction.none
            : GuardianAction.confirmOrHide;
      case RiskCategory.scam:
        return s.severity >= Severity.high
            ? GuardianAction.confirmOrHide
            : GuardianAction.inform;
    }
  }

  bool _escalationCandidate(RiskSignal s, List<RiskSignal> kept) {
    if (config.profile == ProtectionProfile.adult) return false;
    if (s.confidence < config.escalationConfidence) return false;
    if (s.isFromLlm) return false; // jamais sur la seule foi du LLM
    return switch (s.category) {
      RiskCategory.grooming ||
      RiskCategory.blackmail ||
      RiskCategory.threat ||
      RiskCategory.selfHarm =>
        s.severity >= Severity.high,
      RiskCategory.harassment => s.severity >= Severity.critical,
      _ => false,
    };
  }
}
