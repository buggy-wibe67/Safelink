// SPDX-License-Identifier: Apache-2.0
// SPDX-FileCopyrightText: 2026 SafeLink contributors

/// Évaluation sur scénarios SYNTHÉTIQUES. Mesure séparément faux positifs et
/// faux négatifs. Ces chiffres ne valident PAS le moteur pour un usage réel
/// auprès de mineurs.
library;

import 'dart:convert';
import 'dart:io';

import '../analysis/context.dart';
import '../engine.dart';
import '../models.dart';
import '../policy/policy.dart';

class Scenario {
  final String id;
  final String theme;
  final GuardianMessage message;
  final ConversationContext context;
  final String expect; // alert | no_alert | any
  final ProtectionProfile profile;

  Scenario(this.id, this.theme, this.message, this.context, this.expect,
      this.profile);

  static List<Scenario> load(String path) {
    final json = jsonDecode(File(path).readAsStringSync()) as Map;
    MessageDirection dir(Object? d) =>
        d == 'out' ? MessageDirection.outgoing : MessageDirection.incoming;
    return [
      for (final s in (json['scenarios'] as List).cast<Map>())
        Scenario(
          s['id'] as String,
          s['theme'] as String,
          GuardianMessage(
              text: s['text'] as String,
              direction: dir(s['dir']),
              senderKey: s['sender'] as String? ?? 'peer'),
          ConversationContext(recent: [
            for (final c in (s['ctx'] as List? ?? []).cast<Map>())
              GuardianMessage(
                  text: c['text'] as String,
                  direction: dir(c['dir']),
                  senderKey: c['sender'] as String? ?? 'peer'),
          ]),
          s['expect'] as String,
          ProtectionProfile.values.firstWhere((p) => p.name == s['profile'],
              orElse: () => ProtectionProfile.teen),
        ),
    ];
  }
}

class ScenarioResult {
  final Scenario scenario;
  final GuardianVerdict verdict;
  ScenarioResult(this.scenario, this.verdict);
  bool get alerted => verdict.intervenes;
  bool get falsePositive => scenario.expect == 'no_alert' && alerted;
  bool get falseNegative => scenario.expect == 'alert' && !alerted;
}

class EvaluationReport {
  final List<ScenarioResult> results;
  EvaluationReport(this.results);

  Iterable<ScenarioResult> get negatives =>
      results.where((r) => r.scenario.expect == 'no_alert');
  Iterable<ScenarioResult> get positives =>
      results.where((r) => r.scenario.expect == 'alert');
  Iterable<ScenarioResult> get ambiguous =>
      results.where((r) => r.scenario.expect == 'any');
  List<ScenarioResult> get falsePositives =>
      results.where((r) => r.falsePositive).toList();
  List<ScenarioResult> get falseNegatives =>
      results.where((r) => r.falseNegative).toList();

  double get falsePositiveRate =>
      negatives.isEmpty ? 0 : falsePositives.length / negatives.length;
  double get falseNegativeRate =>
      positives.isEmpty ? 0 : falseNegatives.length / positives.length;

  String toMarkdown() {
    final b = StringBuffer()
      ..writeln('| Mesure | Valeur |')
      ..writeln('|---|---|')
      ..writeln('| Scénarios | ${results.length} |')
      ..writeln('| Attendus « alerte » | ${positives.length} |')
      ..writeln('| Attendus « pas d\'alerte » | ${negatives.length} |')
      ..writeln('| Ambigus (non comptés) | ${ambiguous.length} |')
      ..writeln('| Faux positifs | ${falsePositives.length} '
          '(${(falsePositiveRate * 100).toStringAsFixed(1)} %) |')
      ..writeln('| Faux négatifs | ${falseNegatives.length} '
          '(${(falseNegativeRate * 100).toStringAsFixed(1)} %) |')
      ..writeln()
      ..writeln('| Thème | n | FP | FN |')
      ..writeln('|---|---|---|---|');
    final themes = <String>{for (final r in results) r.scenario.theme};
    for (final t in themes) {
      final rs = results.where((r) => r.scenario.theme == t);
      b.writeln(
          '| $t | ${rs.length} | ${rs.where((r) => r.falsePositive).length} '
          '| ${rs.where((r) => r.falseNegative).length} |');
    }
    if (falsePositives.isNotEmpty || falseNegatives.isNotEmpty) {
      b
        ..writeln()
        ..writeln('Erreurs restantes :')
        ..writeln();
      for (final r in [...falsePositives, ...falseNegatives]) {
        b.writeln('- `${r.scenario.id}` (${r.falsePositive ? 'FP' : 'FN'}) → '
            '${r.verdict.action.name}'
            '${r.verdict.offerSupport ? ' + aide' : ''}');
      }
    }
    return b.toString();
  }
}

Future<EvaluationReport> evaluateScenarios(List<Scenario> scenarios) async {
  final results = <ScenarioResult>[];
  for (final s in scenarios) {
    final engine =
        GuardianEngine(policyConfig: PolicyConfig.forProfile(s.profile));
    final v = await engine.evaluate(s.message,
        context: s.context, scope: DataScope.synthetic);
    results.add(ScenarioResult(s, v));
  }
  return EvaluationReport(results);
}
