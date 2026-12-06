// SPDX-License-Identifier: Apache-2.0
// SPDX-FileCopyrightText: 2026 SafeLink contributors

// Évalue le moteur sur les scénarios synthétiques et affiche les métriques.
//   dart run bin/evaluate.dart [--holdout] [--verbose]
import 'package:guardian_ia/src/evaluation/scenario_eval.dart';

Future<void> main(List<String> args) async {
  final file = args.contains('--holdout')
      ? 'test/scenarios/holdout_fr.json'
      : 'test/scenarios/scenarios_fr.json';
  final report = await evaluateScenarios(Scenario.load(file));
  print(report.toMarkdown());
  if (args.contains('--verbose')) {
    for (final r in report.results) {
      print('${r.scenario.id.padRight(10)} ${r.scenario.expect.padRight(8)} '
          '${r.verdict.action.name.padRight(13)} support=${r.verdict.offerSupport} '
          '${r.verdict.signals.map((s) => '${s.category.name}:${s.confidence.toStringAsFixed(2)}').join(' ')}');
    }
  }
}
