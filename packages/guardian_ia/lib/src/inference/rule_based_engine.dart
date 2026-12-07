// SPDX-License-Identifier: Apache-2.0
// SPDX-FileCopyrightText: 2026 SafeLink contributors

import '../analysis/context.dart';
import '../analysis/default_rules.dart';
import '../analysis/normalizer.dart';
import '../analysis/rules.dart';
import '../models.dart';
import 'inference_engine.dart';

/// Moteur de règles : disponible partout, hors ligne, déterministe, peu
/// coûteux. Sert de moteur de secours quand les autres sont indisponibles.
class RuleBasedEngine implements GuardianInferenceEngine {
  final RuleSet ruleSet;
  final ContextAnalyzer _context;
  final TextNormalizer normalizer;

  RuleBasedEngine._(this.ruleSet, this.normalizer)
      : _context = ContextAnalyzer(ruleSet, normalizer: normalizer);

  factory RuleBasedEngine({
    List<Rule>? rules,
    TextNormalizer normalizer = const TextNormalizer(),
    RuleOverrides overrides = const RuleOverrides(),
  }) =>
      RuleBasedEngine._(
          RuleSet(rules ?? defaultRules(),
              normalizer: normalizer, overrides: overrides),
          normalizer);

  @override
  String get id => 'rules';

  @override
  EngineKind get kind => EngineKind.rules;

  @override
  Future<EngineStatus> status() async =>
      const EngineStatus(EngineAvailability.ready, 'hors ligne, déterministe');

  @override
  Future<InferenceOutcome> infer(InferenceRequest request) async =>
      evaluateSync(request.message, request.context);

  /// Variante synchrone (vérification pendant la saisie).
  InferenceOutcome evaluateSync(GuardianMessage message,
          [ConversationContext context = ConversationContext.empty]) =>
      InferenceOutcome(analyze(message, context).signals);

  /// Signaux et évaluation du contexte (éphémère).
  ({List<RiskSignal> signals, ContextAssessment context}) analyze(
      GuardianMessage message,
      [ConversationContext context = ConversationContext.empty]) {
    final t = normalizer.normalize(message.text);
    final raw = ruleSet.evaluate(t, message.direction);
    final modified = _context.applyMessageModifiers(raw, t, message.direction);
    final assessment = _context.assess(message, modified, context);
    return (signals: [...modified, ...assessment.signals], context: assessment);
  }

  bool isKeywordOnly(RiskSignal s) => ruleSet.isKeywordOnly(s.source);
}
