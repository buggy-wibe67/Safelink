// SPDX-License-Identifier: Apache-2.0
// SPDX-FileCopyrightText: 2026 SafeLink contributors

/// Pipeline Guardian : règles → classificateur léger (optionnel) →
/// modèle contextuel local (optionnel, seulement en cas de doute) →
/// politique de décision.
library;

import 'analysis/context.dart';
import 'inference/inference_engine.dart';
import 'inference/rule_based_engine.dart';
import 'models.dart';
import 'policy/decision_engine.dart';
import 'policy/policy.dart';

enum ContextualTrigger { never, whenUncertain, always }

class EngineReport {
  final String id;
  final EngineKind kind;
  final EngineStatus status;
  const EngineReport(this.id, this.kind, this.status);
}

class GuardianStatus {
  final AnalysisMode bestMode;
  final List<EngineReport> engines;
  const GuardianStatus(this.bestMode, this.engines);
}

class GuardianEngine {
  final RuleBasedEngine rules;
  final GuardianInferenceEngine? classifier;
  final GuardianInferenceEngine? contextual;
  final PolicyConfig policyConfig;
  final ContextualTrigger contextualTrigger;

  GuardianEngine({
    RuleBasedEngine? rules,
    this.classifier,
    this.contextual,
    this.policyConfig = PolicyConfig.teen,
    this.contextualTrigger = ContextualTrigger.whenUncertain,
  }) : rules = rules ?? RuleBasedEngine();

  DecisionEngine get decisionEngine =>
      DecisionEngine(config: policyConfig, isKeywordOnly: rules.isKeywordOnly);

  DecisionPolicy get policy =>
      DecisionPolicy(config: policyConfig, isKeywordOnly: rules.isKeywordOnly);

  Future<GuardianStatus> status() async {
    final reports = <EngineReport>[
      EngineReport(rules.id, rules.kind, await rules.status()),
      if (classifier case final c?)
        EngineReport(c.id, c.kind, await c.status()),
      if (contextual case final c?)
        EngineReport(c.id, c.kind, await c.status()),
    ];
    final ready =
        reports.where((r) => r.status.isReady).map((r) => r.kind).toSet();
    final mode = ready.contains(EngineKind.contextual)
        ? AnalysisMode.rulesAndLocalAi
        : ready.contains(EngineKind.classifier)
            ? AnalysisMode.rulesAndClassifier
            : ready.contains(EngineKind.rules)
                ? AnalysisMode.rulesOnly
                : AnalysisMode.unavailable;
    return GuardianStatus(mode, reports);
  }

  /// Analyse locale d'un message. Ne persiste ni ne transmet le texte.
  Future<GuardianVerdict> evaluate(
    GuardianMessage message, {
    ConversationContext context = ConversationContext.empty,
    DataScope scope = DataScope.real,
    DecisionInputs? inputs,
  }) async {
    final decisionInputs = inputs ??
        DecisionInputs(
            direction: message.direction, profile: policyConfig.profile);
    if (message.text.trim().isEmpty) {
      return const GuardianVerdict(action: GuardianAction.none, signals: [])
          .withDecision(decisionEngine.decide(const [], decisionInputs),
              ContextAssessment.none);
    }
    final analysis = rules.analyze(message, context);
    final signals = <RiskSignal>[...analysis.signals];
    var degraded = false;
    var mode = AnalysisMode.rulesOnly;

    if (classifier case final c?) {
      final r = await c.infer(InferenceRequest(
          message: message,
          context: context,
          scope: scope,
          priorSignals: signals));
      if (r.ran) {
        signals.addAll(r.signals);
        mode = AnalysisMode.rulesAndClassifier;
      } else {
        degraded = true;
      }
    }

    var contextualAbstained = false;
    if (contextual case final c?) {
      final cfg = policyConfig;
      final uncertain = signals.any((s) =>
          s.confidence >= cfg.abstainFloor &&
          s.confidence < cfg.minConfidence + 0.15);
      final run = switch (contextualTrigger) {
        ContextualTrigger.never => false,
        ContextualTrigger.always => true,
        ContextualTrigger.whenUncertain => uncertain,
      };
      if (run) {
        final r = await c.infer(InferenceRequest(
            message: message,
            context: context,
            scope: scope,
            priorSignals: signals));
        if (r.ran) {
          signals.addAll(r.signals);
          contextualAbstained = r.abstained;
          mode = AnalysisMode.rulesAndLocalAi;
        } else {
          degraded = true;
        }
      }
    }

    final verdict = policy.decide(signals,
        direction: message.direction,
        mode: mode,
        degraded: degraded,
        contextualAbstained: contextualAbstained);
    final decision = decisionEngine.decide(signals, decisionInputs,
        context: analysis.context, contextualAbstained: contextualAbstained);
    return verdict.withDecision(decision, analysis.context);
  }

  /// Vérification synchrone par les règles seules (pendant la saisie).
  GuardianVerdict evaluateRulesOnly(GuardianMessage message,
          [ConversationContext context = ConversationContext.empty]) =>
      policy.decide(rules.evaluateSync(message, context).signals,
          direction: message.direction);
}
