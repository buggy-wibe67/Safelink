/// Façade du moteur : normalisation -> règles (+ LLM local) -> politique.
library;

import 'default_rules.dart';
import 'llm.dart';
import 'models.dart';
import 'policy.dart';
import 'rules.dart';

class GuardianEngine {
  final RuleEngine rules;
  final LlmAnalyzer? llm;
  final DecisionPolicy policy;

  /// Si vrai, le LLM n'est consulté que lorsque les règles n'ont rien trouvé
  /// de grave (économie de batterie / latence). Sinon il est toujours appelé.
  final bool llmOnlyWhenRulesInconclusive;

  GuardianEngine({
    RuleEngine? rules,
    this.llm,
    this.policy = const DecisionPolicy(),
    this.llmOnlyWhenRulesInconclusive = true,
  }) : rules = rules ?? RuleEngine(defaultFrenchRules());

  /// Analyse un message localement. Ne persiste ni ne transmet le texte.
  Future<GuardianVerdict> evaluate(GuardianMessage message) async {
    if (message.text.trim().isEmpty) {
      return const GuardianVerdict(action: GuardianAction.allow, signals: []);
    }
    final signals = rules.evaluate(message);
    var degraded = false;

    final rulesConclusive = signals.any((s) => s.severity >= Severity.high);
    if (llm != null && !(llmOnlyWhenRulesInconclusive && rulesConclusive)) {
      final llmSignals = await llm!.analyze(message);
      if (llmSignals == null) {
        degraded = true;
      } else {
        signals.addAll(llmSignals);
      }
    }
    return policy.decide(signals, degraded: degraded);
  }

  /// Variante synchrone, règles seules (ex. vérification instantanée pendant
  /// la saisie).
  GuardianVerdict evaluateRulesOnly(GuardianMessage message) =>
      policy.decide(rules.evaluate(message));
}
