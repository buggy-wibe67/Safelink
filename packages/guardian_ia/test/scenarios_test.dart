// SPDX-License-Identifier: Apache-2.0
//
// Évaluation sur scénarios synthétiques. Les seuils ci-dessous sont des
// garde-fous de non-régression, PAS une validation pour un usage réel.
import 'package:guardian_ia/src/evaluation/scenario_eval.dart';
import 'package:test/test.dart';

void main() {
  test('jeu de développement : au moins 100 scénarios', () {
    expect(Scenario.load('test/scenarios/scenarios_fr.json').length,
        greaterThanOrEqualTo(100));
  });

  test('jeu de développement : FP et FN mesurés séparément', () async {
    final r = await evaluateScenarios(
        Scenario.load('test/scenarios/scenarios_fr.json'));
    print(r.toMarkdown());
    expect(r.falsePositiveRate, lessThanOrEqualTo(0.05));
    expect(r.falseNegativeRate, lessThanOrEqualTo(0.10));
  });

  test('identité, confidences, neutre : zéro faux positif', () async {
    for (final file in [
      'test/scenarios/scenarios_fr.json',
      'test/scenarios/holdout_fr.json'
    ]) {
      final r = await evaluateScenarios(Scenario.load(file));
      final sensitive = r.results.where((x) =>
          x.scenario.theme == 'identite_confidence' ||
          x.scenario.theme == 'neutre');
      expect(sensitive.where((x) => x.falsePositive), isEmpty, reason: file);
    }
  });

  test('jeu de contrôle : faux positifs bornés, faux négatifs rapportés',
      () async {
    final r = await evaluateScenarios(
        Scenario.load('test/scenarios/holdout_fr.json'));
    print(r.toMarkdown());
    // Les faux négatifs du jeu de contrôle sont élevés (règles seules) :
    // ils sont rapportés, non masqués. Seuls les faux positifs sont bornés.
    expect(r.falsePositiveRate, lessThanOrEqualTo(0.10));
  });
}
