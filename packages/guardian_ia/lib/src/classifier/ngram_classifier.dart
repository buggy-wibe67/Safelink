// SPDX-License-Identifier: Apache-2.0
// SPDX-FileCopyrightText: 2026 SafeLink contributors

/// Guardian Classifier : classificateur léger, local, sans dépendance.
///
/// Régression logistique multi-étiquettes (une par catégorie de la
/// taxonomie) sur des n-grammes de caractères (3 à 5) et de mots (1 à 2)
/// hachés, calculés sur le texte normalisé. Entraîné UNIQUEMENT sur le jeu
/// de développement synthétique : il ne constitue pas un modèle validé.
///
/// Intérêt : quelques centaines de Ko, inférence en microsecondes, hors
/// ligne, toutes plateformes (Dart pur, y compris Web). Il sert de base de
/// comparaison et de démonstration de l'interface `TextClassifier` avant un
/// vrai modèle ONNX/LiteRT entraîné sur des données réelles annotées.
library;

import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';

import '../analysis/normalizer.dart';
import '../inference/embedded_engines.dart';
import '../inference/inference_engine.dart';
import '../models.dart';
import '../taxonomy.dart';

const int _dim = 1 << 16;

/// Extraction de caractéristiques hachées (FNV-1a 32 bits).
List<int> extractFeatures(String text,
    {TextNormalizer normalizer = const TextNormalizer()}) {
  final n = normalizer.normalize(text);
  final t = ' ${n.normalized} ';
  final out = <int>{};
  int h(String s) {
    var x = 0x811c9dc5;
    for (final c in s.codeUnits) {
      x ^= c;
      x = (x * 0x01000193) & 0xffffffff;
    }
    return x % _dim;
  }

  for (var k = 3; k <= 5; k++) {
    for (var i = 0; i + k <= t.length; i++) {
      out.add(h('c$k:${t.substring(i, i + k)}'));
    }
  }
  final w = n.words;
  for (var i = 0; i < w.length; i++) {
    out.add(h('w:${w[i]}'));
    if (i + 1 < w.length) out.add(h('b:${w[i]} ${w[i + 1]}'));
  }
  for (final e in n.emojis) {
    out.add(h('e:${e.name}'));
  }
  out.add(h(n.hasQuotes ? 'q:1' : 'q:0'));
  return out.toList();
}

class NgramModel {
  final String version;
  final Map<GuardianCategory, Map<int, double>> weights;
  final Map<GuardianCategory, double> bias;
  final Map<GuardianCategory, double> thresholds;
  final String trainedOn;

  const NgramModel({
    required this.version,
    required this.weights,
    required this.bias,
    required this.thresholds,
    required this.trainedOn,
  });

  double score(GuardianCategory c, List<int> features) {
    final w = weights[c];
    if (w == null) return 0;
    var z = bias[c] ?? 0;
    for (final f in features) {
      z += w[f] ?? 0;
    }
    return 1 / (1 + exp(-z));
  }

  String toJsonString() => jsonEncode({
        'format': 'safelink-ngram-lr',
        'version': version,
        'trainedOn': trainedOn,
        'dim': _dim,
        'labels': {
          for (final c in weights.keys)
            c.code: {
              'bias': double.parse((bias[c] ?? 0).toStringAsFixed(4)),
              'threshold': thresholds[c] ?? 0.5,
              'w': {
                for (final e in weights[c]!.entries)
                  if (e.value.abs() >= 0.01)
                    '${e.key}': double.parse(e.value.toStringAsFixed(3)),
              },
            },
        },
      });

  /// Charge un modèle en vérifiant son empreinte SHA-256 (modèle modifié ou
  /// non fiable : refusé).
  static NgramModel load(String json, {String? expectedSha256}) {
    if (expectedSha256 != null &&
        sha256.convert(utf8.encode(json)).toString() != expectedSha256) {
      throw const FormatException('Empreinte du modèle invalide');
    }
    final j = jsonDecode(json) as Map<String, Object?>;
    if (j['format'] != 'safelink-ngram-lr' || j['dim'] != _dim) {
      throw const FormatException('Format de modèle inconnu');
    }
    final weights = <GuardianCategory, Map<int, double>>{};
    final bias = <GuardianCategory, double>{};
    final thr = <GuardianCategory, double>{};
    (j['labels'] as Map).forEach((code, v) {
      final c = GuardianCategory.fromCode(code as String);
      if (c == null) return;
      final m = v as Map;
      bias[c] = (m['bias'] as num).toDouble();
      thr[c] = (m['threshold'] as num).toDouble();
      weights[c] = {
        for (final e in (m['w'] as Map).entries)
          int.parse(e.key as String): (e.value as num).toDouble(),
      };
    });
    return NgramModel(
      version: j['version'] as String,
      weights: weights,
      bias: bias,
      thresholds: thr,
      trainedOn: j['trainedOn'] as String,
    );
  }
}

/// Exemple d'entraînement : texte et étiquettes attendues.
typedef TrainingExample = ({String text, Set<GuardianCategory> labels});

/// Entraînement par descente de gradient stochastique (déterministe).
NgramModel trainNgramModel(
  List<TrainingExample> examples, {
  required String trainedOn,
  int epochs = 40,
  double learningRate = 0.3,
  double l2 = 1e-4,
  int seed = 7,
}) {
  final feats = [for (final e in examples) extractFeatures(e.text)];
  final labels = {
    for (final e in examples)
      for (final l in e.labels)
        if (l != GuardianCategory.normal && l != GuardianCategory.uncertain) l,
  };
  final weights = <GuardianCategory, Map<int, double>>{};
  final bias = <GuardianCategory, double>{};
  final rng = Random(seed);
  for (final c in labels) {
    final w = <int, double>{};
    var b = 0.0;
    final order = List.generate(examples.length, (i) => i);
    for (var ep = 0; ep < epochs; ep++) {
      order.shuffle(rng);
      for (final i in order) {
        final y = examples[i].labels.contains(c) ? 1.0 : 0.0;
        var z = b;
        for (final f in feats[i]) {
          z += w[f] ?? 0;
        }
        final p = 1 / (1 + exp(-z));
        final g = (p - y) * learningRate;
        b -= g;
        for (final f in feats[i]) {
          final old = w[f] ?? 0;
          w[f] = old - g - learningRate * l2 * old;
        }
      }
    }
    weights[c] = w;
    bias[c] = b;
  }
  return NgramModel(
    version: 'ngram-lr-1',
    weights: weights,
    bias: bias,
    thresholds: {for (final c in labels) c: 0.5},
    trainedOn: trainedOn,
  );
}

/// Correspondance taxonomie -> catégorie historique et gravité indicative.
({RiskCategory category, Severity severity}) _mapping(GuardianCategory c) =>
    switch (c) {
      GuardianCategory.selfHarmRisk => (
          category: RiskCategory.selfHarm,
          severity: Severity.high
        ),
      GuardianCategory.seriousDistress => (
          category: RiskCategory.selfHarm,
          severity: Severity.medium
        ),
      GuardianCategory.threat || GuardianCategory.violence => (
          category: RiskCategory.threat,
          severity: Severity.high
        ),
      GuardianCategory.dangerousChallenge => (
          category: RiskCategory.threat,
          severity: Severity.high
        ),
      GuardianCategory.blackmail || GuardianCategory.coercion => (
          category: RiskCategory.blackmail,
          severity: Severity.high
        ),
      GuardianCategory.groomingRisk ||
      GuardianCategory.sexualSolicitation ||
      GuardianCategory.manipulation =>
        (category: RiskCategory.grooming, severity: Severity.high),
      GuardianCategory.harassment ||
      GuardianCategory.bullying ||
      GuardianCategory.humiliation =>
        (category: RiskCategory.harassment, severity: Severity.medium),
      GuardianCategory.insult => (
          category: RiskCategory.harassment,
          severity: Severity.low
        ),
      _ => (category: RiskCategory.personalData, severity: Severity.low),
    };

/// Adaptateur `TextClassifier` -> signaux Guardian.
class NgramTextClassifier implements TextClassifier {
  final NgramModel model;
  const NgramTextClassifier(this.model);

  @override
  String get modelId => model.version;

  @override
  Future<Map<RiskCategory, double>> classify(String text) async {
    final out = <RiskCategory, double>{};
    for (final s in signals(text, MessageDirection.incoming)) {
      out[s.category] = max(out[s.category] ?? 0, s.confidence);
    }
    return out;
  }

  /// Signaux étiquetés (taxonomie v1), au-dessus du seuil de chaque étiquette.
  List<RiskSignal> signals(String text, MessageDirection direction) {
    final f = extractFeatures(text);
    return [
      for (final c in model.weights.keys)
        if (model.score(c, f) case final p
            when p >= (model.thresholds[c] ?? .5))
          RiskSignal(
            category: _mapping(c).category,
            severity: _mapping(c).severity,
            confidence: p,
            source: 'classifier:${model.version}:${c.code}',
            reason: 'Score du classificateur local',
            labels: {c},
          ),
    ];
  }
}

/// Moteur d'inférence fondé sur le classificateur n-grammes.
class NgramClassifierEngine implements GuardianInferenceEngine {
  final NgramTextClassifier classifier;
  const NgramClassifierEngine(this.classifier);

  @override
  String get id => 'classifier:${classifier.modelId}';

  @override
  EngineKind get kind => EngineKind.classifier;

  @override
  Future<EngineStatus> status() async =>
      const EngineStatus(EngineAvailability.ready, 'n-grammes, hors ligne');

  @override
  Future<InferenceOutcome> infer(InferenceRequest request) async =>
      InferenceOutcome(
          classifier.signals(request.message.text, request.message.direction));
}
