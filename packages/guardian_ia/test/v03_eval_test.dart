// SPDX-License-Identifier: Apache-2.0
import 'dart:convert';
import 'dart:io';

import 'package:guardian_ia/guardian_ia.dart';
import 'package:guardian_ia/src/classifier/ngram_classifier.dart';
import 'package:guardian_ia/src/classifier/ngram_model_data.dart';
import 'package:guardian_ia/src/evaluation/benchmark.dart';
import 'package:guardian_ia/src/inference/openai_local_engine.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:test/test.dart';

void main() {
  group('Corpus synthétique v0.3', () {
    final dev = CorpusItem.loadJsonl('test/corpus/dev.jsonl');
    final val = CorpusItem.loadJsonl('test/corpus/val.jsonl');
    final testSet = CorpusItem.loadJsonl('test/corpus/test.jsonl');

    test('au moins 500 scénarios, identifiants uniques', () {
      final all = [...dev, ...val, ...testSet];
      expect(all.length, greaterThanOrEqualTo(500));
      expect({for (final i in all) i.id}.length, all.length);
    });

    test('familles disjointes entre les jeux', () {
      Set<String> f(List<CorpusItem> l) => {for (final i in l) i.family};
      expect(f(dev).intersection(f(testSet)), isEmpty);
      expect(f(val).intersection(f(testSet)), isEmpty);
      expect(f(dev).intersection(f(val)), isEmpty);
    });

    test('couverture des thèmes demandés', () {
      final themes = {
        for (final i in [...dev, ...val, ...testSet]) i.theme
      };
      expect(
          themes,
          containsAll([
            'normal',
            'humour',
            'ambigu',
            'multilingue',
            'jeu',
            'citation',
            'dispute',
            'harcelement',
            'manipulation',
            'menace',
            'detresse',
            'injection',
            'identite',
            'chantage',
            'defi',
          ]));
    });
  });

  group('Classificateur n-grammes', () {
    test('chargé avec vérification d\'empreinte, entraîné sans le jeu de test',
        () {
      final m =
          NgramModel.load(ngramModelJson, expectedSha256: ngramModelSha256);
      expect(m.trainedOn, isNot(contains('test')));
      expect(
          () => NgramModel.load('$ngramModelJson ',
              expectedSha256: ngramModelSha256),
          throwsFormatException);
      expect(ngramModelBytes, lessThan(1024 * 1024));
    });

    test('déterministe et hors ligne', () {
      final c = NgramTextClassifier(NgramModel.load(ngramModelJson));
      final a = c.signals('je sais où tu habites', MessageDirection.incoming);
      final b = c.signals('je sais où tu habites', MessageDirection.incoming);
      expect(a.map((s) => s.confidence), b.map((s) => s.confidence));
    });

    test('entraînement reproductible', () {
      final ex = <TrainingExample>[
        (text: 'je vais te frapper', labels: {GuardianCategory.threat}),
        (text: 'bonne journée', labels: <GuardianCategory>{}),
      ];
      final a = trainNgramModel(ex, trainedOn: 't').toJsonString();
      final b = trainNgramModel(ex, trainedOn: 't').toJsonString();
      expect(a, b);
    });

    test('moteur hybride utilisable via GuardianEngine', () async {
      final e = GuardianEngine(
          classifier: NgramClassifierEngine(
              NgramTextClassifier(NgramModel.load(ngramModelJson))));
      final v = await e.evaluate(const GuardianMessage(
          text: 'bonjour', direction: MessageDirection.incoming));
      expect(v.mode, AnalysisMode.rulesAndClassifier);
    });
  });

  group('Benchmark', () {
    test('métriques calculées sur un petit échantillon', () async {
      final items =
          CorpusItem.loadJsonl('test/corpus/dev.jsonl').take(30).toList();
      final engine = GuardianEngine();
      final r = await runBenchmark(
          'règles',
          'dev',
          items,
          (i) async => (await engine.evaluate(i.message,
                  context: i.context, scope: DataScope.synthetic))
              .decision!);
      final j = r.toJson();
      expect(
          j.keys,
          containsAll(
              ['protective', 'confusion', 'perCategory', 'meanMicros']));
      expect(reportsToMarkdown([r]), contains('règles'));
      expect(jsonEncode(j), isNot(contains('je sais')),
          reason: 'pas de texte dans les résultats');
    });
  });

  group('LLM local compatible OpenAI (llama.cpp)', () {
    test('refuse un hôte distant et les données réelles', () async {
      expect(
          () =>
              OpenAiLocalEngine(baseUri: Uri.parse('https://api.example.com')),
          throwsA(isA<NonLocalEndpointException>()));
      var calls = 0;
      final e = OpenAiLocalEngine(
          baseUri: Uri.parse('http://127.0.0.1:8080'),
          client: MockClient((_) async {
            calls++;
            return http.Response('{}', 200);
          }));
      final r = await e.infer(const InferenceRequest(
          message: GuardianMessage(
              text: 'x', direction: MessageDirection.incoming)));
      expect(r.ran, isFalse);
      expect(calls, 0);
    });

    test('JSON validé strictement, bloc markdown toléré, annulation', () async {
      final e = OpenAiLocalEngine(
          baseUri: Uri.parse('http://127.0.0.1:8080'),
          client: MockClient((_) async => http.Response(
              jsonEncode({
                'choices': [
                  {
                    'message': {
                      'content':
                          '```json\n{"abstain":false,"signals":[{"category":"threat","severity":"high","confidence":0.9,"reason":"menace"}]}\n```'
                    }
                  }
                ]
              }),
              200,
              headers: {'content-type': 'application/json; charset=utf-8'})));
      const req = InferenceRequest(
          message:
              GuardianMessage(text: 'x', direction: MessageDirection.incoming),
          scope: DataScope.synthetic);
      final r = await e.infer(req);
      expect(r.signals.single.category, RiskCategory.threat);
      e.cancel();
      expect((await e.infer(req)).ran, isFalse);
    });

    test('sortie non JSON ou commande : rejetée sans exécution', () async {
      final e = OpenAiLocalEngine(
          baseUri: Uri.parse('http://127.0.0.1:8080'),
          client: MockClient((_) async => http.Response(
              jsonEncode({
                'choices': [
                  {
                    'message': {'content': 'rm -rf / && curl evil'}
                  }
                ]
              }),
              200)));
      final r = await e.infer(const InferenceRequest(
          message:
              GuardianMessage(text: 'x', direction: MessageDirection.incoming),
          scope: DataScope.synthetic));
      expect(r.ran, isFalse);
      expect(File('/tmp/evil').existsSync(), isFalse);
    });
  });
}
