// SPDX-License-Identifier: Apache-2.0
// SPDX-FileCopyrightText: 2026 SafeLink contributors

// Entraîne le classificateur n-grammes sur le jeu de DÉVELOPPEMENT, choisit
// les seuils sur le jeu de VALIDATION, n'utilise JAMAIS le jeu de test.
//   dart run bin/train_classifier.dart
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:guardian_ia/guardian_ia.dart';
import 'package:guardian_ia/src/classifier/ngram_classifier.dart';
import 'package:guardian_ia/src/evaluation/benchmark.dart';

void main() {
  final dev = CorpusItem.loadJsonl('test/corpus/dev.jsonl');
  final val = CorpusItem.loadJsonl('test/corpus/val.jsonl');
  List<TrainingExample> ex(List<CorpusItem> items) => [
        for (final i in items)
          (
            text: i.message.text,
            labels: i.expect == 'none' ? <GuardianCategory>{} : i.labels
          ),
      ];
  final model = trainNgramModel(ex(dev), trainedOn: 'corpus-v0.3/dev');

  // Seuils : maximiser F1 par étiquette sur la validation (bornés à [0.4, 0.9]).
  final valFeats = [for (final i in val) extractFeatures(i.message.text)];
  final thresholds = <GuardianCategory, double>{};
  for (final c in model.weights.keys) {
    var best = 0.5, bestF1 = -1.0;
    for (var t = 0.4; t <= 0.9; t += 0.05) {
      var tp = 0, fp = 0, fn = 0;
      for (var k = 0; k < val.length; k++) {
        final y = val[k].expect != 'none' && val[k].labels.contains(c);
        final p = model.score(c, valFeats[k]) >= t;
        if (p && y) tp++;
        if (p && !y) fp++;
        if (!p && y) fn++;
      }
      final f1 = tp == 0 ? 0.0 : 2 * tp / (2 * tp + fp + fn);
      if (f1 > bestF1 + 1e-9) {
        bestF1 = f1;
        best = t;
      }
    }
    thresholds[c] = double.parse(best.toStringAsFixed(2));
  }
  final tuned = NgramModel(
    version: model.version,
    weights: model.weights,
    bias: model.bias,
    thresholds: thresholds,
    trainedOn: 'corpus-v0.3/dev (seuils : val)',
  );
  final json = tuned.toJsonString();
  final digest = sha256.convert(utf8.encode(json)).toString();
  final out = File('lib/src/classifier/ngram_model_data.dart');
  out.writeAsStringSync('''
// SPDX-License-Identifier: Apache-2.0
// SPDX-FileCopyrightText: 2026 SafeLink contributors
// FICHIER GÉNÉRÉ par bin/train_classifier.dart — ne pas modifier à la main.
// Modèle entraîné sur le corpus SYNTHÉTIQUE (dev), seuils choisis sur val.

const String ngramModelSha256 = '$digest';
const int ngramModelBytes = ${utf8.encode(json).length};

/// Poids du classificateur (JSON).
const String ngramModelJson = ${jsonEncode(json)};
''');
  stdout.writeln(
      'Étiquettes : ${model.weights.keys.map((c) => c.code).join(', ')}');
  stdout.writeln('Seuils : ${thresholds.map((k, v) => MapEntry(k.code, v))}');
  stdout
      .writeln('Taille : ${utf8.encode(json).length} octets, SHA-256 $digest');
}
