// SPDX-License-Identifier: Apache-2.0
// SPDX-FileCopyrightText: 2026 SafeLink contributors

/// Moteur de décision déterministe (v0.3).
///
/// Les moteurs d'analyse (règles, classificateur, LLM) produisent des
/// **évaluations**. Seul ce moteur, déterministe et testable, décide de
/// l'action proposée. L'IA ne peut jamais envoyer directement une alerte.
///
/// Aucune sanction automatique, aucune exclusion automatique. En version
/// expérimentale, `trustedAdultAlert` n'est qu'une **proposition simulée** :
/// aucun parent n'est réellement prévenu.
library;

import '../analysis/context.dart';
import '../models.dart';
import '../taxonomy.dart';
import 'policy.dart';

const String decisionPolicyVersion = 'decision-1.0.0';

enum ProtectiveAction {
  none('NONE'),
  abstain('ABSTAIN'),
  privateReformulation('PRIVATE_REFORMULATION'),
  privateSupport('PRIVATE_SUPPORT'),
  offerHelp('OFFER_HELP'),
  requestReview('REQUEST_REVIEW'),
  trustedAdultAlert('TRUSTED_ADULT_ALERT'),
  urgentSupport('URGENT_SUPPORT');

  final String code;
  const ProtectiveAction(this.code);

  /// Action visible et significative (au-delà d'un rappel privé).
  bool get isProtective => index >= ProtectiveAction.offerHelp.index;

  /// Toute action autre que NONE / ABSTAIN.
  bool get isAction => index >= ProtectiveAction.privateReformulation.index;
}

/// Éléments de situation fournis par le client (pas de contenu).
class DecisionInputs {
  final MessageDirection direction;
  final ProtectionProfile profile;

  /// Un adulte de confiance actif et non impliqué est disponible.
  final bool trustedAdultAvailable;

  /// L'expéditeur correspond à un adulte associé (potentiellement impliqué).
  final bool adultPotentiallyImplicated;

  /// L'utilisateur a consenti à prévenir un adulte (détresse).
  final bool userConsented;

  const DecisionInputs({
    required this.direction,
    this.profile = ProtectionProfile.teen,
    this.trustedAdultAvailable = false,
    this.adultPotentiallyImplicated = false,
    this.userConsented = false,
  });
}

class GuardianDecision {
  final ProtectiveAction action;
  final Set<GuardianCategory> categories;
  final Severity? severity;
  final double uncertainty;

  /// Codes de justification (explicabilité, sans contenu de message).
  final List<String> reasons;
  final String policyVersion;

  /// Vrai si l'alerte n'est qu'une simulation (toujours vrai en v0.3/v0.4).
  final bool simulated;

  const GuardianDecision({
    required this.action,
    required this.categories,
    this.severity,
    this.uncertainty = 0,
    this.reasons = const [],
    this.policyVersion = decisionPolicyVersion,
    this.simulated = true,
  });

  Map<String, Object?> toJson() => {
        'action': action.code,
        'categories': [for (final c in categories) c.code],
        'severity': severity?.name,
        'uncertainty': double.parse(uncertainty.toStringAsFixed(3)),
        'reasons': reasons,
        'policyVersion': policyVersion,
        'simulated': simulated,
      };
}

class DecisionEngine {
  final PolicyConfig config;
  final bool Function(RiskSignal) isKeywordOnly;

  const DecisionEngine({
    this.config = PolicyConfig.teen,
    this.isKeywordOnly = _never,
  });

  static bool _never(RiskSignal _) => false;

  GuardianDecision decide(
    List<RiskSignal> input,
    DecisionInputs inputs, {
    ContextAssessment context = ContextAssessment.none,
    bool contextualAbstained = false,
  }) {
    final reasons = <String>[];
    // Plafonnement des signaux issus uniquement du LLM.
    final signals = [
      for (final s in input)
        if (s.isFromLlm &&
            !input.any((o) => !o.isFromLlm && o.category == s.category) &&
            s.confidence > config.llmOnlyCap)
          s.copyWith(confidence: config.llmOnlyCap)
        else
          s,
    ];
    final kept =
        signals.where((s) => s.confidence >= config.minConfidence).toList();
    final weak = signals
        .where((s) =>
            s.confidence >= config.abstainFloor &&
            s.confidence < config.minConfidence)
        .toList();

    if (kept.isEmpty) {
      if (weak.isNotEmpty || contextualAbstained) {
        return GuardianDecision(
          action: ProtectiveAction.abstain,
          categories: {
            GuardianCategory.uncertain,
            for (final s in weak) ...labelsOf(s),
          },
          uncertainty: 0.8,
          reasons: ['weak_signals'],
        );
      }
      return const GuardianDecision(
        action: ProtectiveAction.none,
        categories: {GuardianCategory.normal},
        uncertainty: 0.3,
        reasons: ['no_signal'],
      );
    }

    final top = kept.map((s) => s.confidence).reduce((a, b) => a > b ? a : b);
    final maxSev = kept.map((s) => s.severity).reduce(SeverityOrder.max);
    final labels = {for (final s in kept) ...labelsOf(s)};
    final keywordOnly = kept.every(isKeywordOnly);
    final llmOnly = kept.every((s) => s.isFromLlm);
    final corroborated = {for (final s in kept) s.source}.length >= 2;
    final outgoing = inputs.direction == MessageDirection.outgoing;
    var uncertainty =
        ((1 - top) + (context.ambiguous ? 0.15 : 0.0) + (llmOnly ? 0.2 : 0.0))
            .clamp(0.0, 1.0);

    // Ambiguïté : humour ou réciprocité avec une confiance moyenne.
    if (context.ambiguous &&
        top < 0.75 &&
        maxSev.index < Severity.critical.index) {
      return GuardianDecision(
        action: ProtectiveAction.abstain,
        categories: {GuardianCategory.uncertain, ...labels},
        severity: maxSev,
        uncertainty: uncertainty,
        reasons: ['ambiguous_context'],
      );
    }

    if (keywordOnly) {
      reasons.add('keyword_only');
      return GuardianDecision(
        action: outgoing && labels.contains(GuardianCategory.insult)
            ? ProtectiveAction.privateReformulation
            : ProtectiveAction.none,
        categories: labels,
        severity: maxSev,
        uncertainty: uncertainty,
        reasons: reasons,
      );
    }

    var action = ProtectiveAction.none;
    void raise(ProtectiveAction a, String why) {
      if (a.index > action.index) action = a;
      reasons.add(why);
    }

    final has = labels.contains;
    final critical = maxSev == Severity.critical;
    final high = maxSev.index >= Severity.high.index;

    if (has(GuardianCategory.selfHarmRisk)) {
      raise(
          critical
              ? ProtectiveAction.urgentSupport
              : ProtectiveAction.offerHelp,
          'self_harm_risk');
    }
    if (has(GuardianCategory.seriousDistress)) {
      raise(high ? ProtectiveAction.offerHelp : ProtectiveAction.privateSupport,
          'serious_distress');
    }
    if (has(GuardianCategory.threat) || has(GuardianCategory.violence)) {
      if (outgoing) {
        raise(ProtectiveAction.privateReformulation, 'outgoing_threat');
      } else {
        raise(
            critical
                ? ProtectiveAction.urgentSupport
                : ProtectiveAction.offerHelp,
            'threat_or_violence');
      }
    }
    if (has(GuardianCategory.dangerousChallenge)) {
      raise(ProtectiveAction.offerHelp, 'dangerous_challenge');
    }
    final exploitation = has(GuardianCategory.blackmail) ||
        has(GuardianCategory.sexualSolicitation) ||
        has(GuardianCategory.groomingRisk);
    if (exploitation && !outgoing) {
      raise(
          high
              ? ProtectiveAction.requestReview
              : ProtectiveAction.privateSupport,
          'exploitation_risk');
      final youngProfile = config.profile == ProtectionProfile.child ||
          config.profile == ProtectionProfile.youngTeen;
      if (critical && corroborated && youngProfile) {
        if (inputs.adultPotentiallyImplicated) {
          reasons.add('adult_potentially_implicated');
        } else if (!inputs.trustedAdultAvailable) {
          reasons.add('no_trusted_adult');
        } else {
          raise(ProtectiveAction.trustedAdultAlert, 'corroborated_critical');
        }
      }
    }
    if (has(GuardianCategory.coercion) || has(GuardianCategory.manipulation)) {
      raise(
          outgoing
              ? ProtectiveAction.privateReformulation
              : ProtectiveAction.privateSupport,
          'pressure_or_manipulation');
    }
    if (has(GuardianCategory.harassment) ||
        has(GuardianCategory.bullying) ||
        has(GuardianCategory.humiliation)) {
      if (outgoing) {
        raise(ProtectiveAction.privateReformulation, 'outgoing_hostility');
      } else if (critical) {
        raise(ProtectiveAction.requestReview, 'group_or_severe_harassment');
      } else if (high || context.repeated) {
        raise(ProtectiveAction.offerHelp, 'repeated_harassment');
      } else {
        raise(ProtectiveAction.privateSupport, 'harassment');
      }
    }
    if (has(GuardianCategory.insult) && outgoing) {
      raise(ProtectiveAction.privateReformulation, 'outgoing_insult');
    }
    if (has(GuardianCategory.otherSeriousRisk)) {
      raise(
          outgoing
              ? ProtectiveAction.privateReformulation
              : ProtectiveAction.privateSupport,
          'other_risk');
    }

    // Garde-fous.
    if (llmOnly && action.index > ProtectiveAction.privateSupport.index) {
      action = ProtectiveAction.privateSupport;
      reasons.add('llm_only_capped');
    }
    if (config.profile == ProtectionProfile.adult &&
        action == ProtectiveAction.trustedAdultAlert) {
      action = ProtectiveAction.requestReview;
      reasons.add('adult_profile');
    }
    if (action == ProtectiveAction.trustedAdultAlert &&
        has(GuardianCategory.selfHarmRisk) &&
        !inputs.userConsented) {
      action = ProtectiveAction.urgentSupport;
      reasons.add('consent_required');
    }
    if (uncertainty > 0.6 &&
        action.isProtective &&
        action != ProtectiveAction.urgentSupport) {
      action = ProtectiveAction.abstain;
      reasons.add('too_uncertain');
      labels.add(GuardianCategory.uncertain);
    }
    uncertainty = uncertainty.clamp(0.0, 1.0);

    return GuardianDecision(
      action: action,
      categories: labels,
      severity: maxSev,
      uncertainty: uncertainty,
      reasons: reasons,
    );
  }
}
