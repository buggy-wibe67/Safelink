// SPDX-License-Identifier: Apache-2.0
// SPDX-FileCopyrightText: 2026 SafeLink contributors

/// Points d'extension pour l'IA embarquée (sur l'appareil, hors ligne).
///
/// v0.2 : interfaces et implémentations « indisponibles » ; aucune
/// bibliothèque native n'est encore intégrée. Voir docs/AI_MODELS.md pour
/// l'étude des moteurs (llama.cpp, LiteRT-LM, ONNX Runtime…).
library;

import '../models.dart';
import 'inference_engine.dart';

/// Moteurs d'exécution envisagés.
enum EmbeddedBackend { llamaCpp, liteRtLm, onnxRuntime, liteRt }

/// Classificateur de texte léger (quelques Mo), à brancher via ONNX Runtime
/// ou LiteRT. Le classificateur renvoie un score par catégorie.
abstract interface class TextClassifier {
  String get modelId;
  Future<Map<RiskCategory, double>> classify(String text);
}

/// Adapte un [TextClassifier] en moteur Guardian.
class LightClassifierEngine implements GuardianInferenceEngine {
  final TextClassifier? classifier;

  /// Score minimal pour produire un signal.
  final double threshold;

  const LightClassifierEngine({this.classifier, this.threshold = 0.5});

  @override
  String get id => 'classifier:${classifier?.modelId ?? 'aucun'}';

  @override
  EngineKind get kind => EngineKind.classifier;

  @override
  Future<EngineStatus> status() async => classifier == null
      ? const EngineStatus(EngineAvailability.notInstalled,
          'aucun classificateur installé (v0.2)')
      : const EngineStatus(EngineAvailability.ready);

  @override
  Future<InferenceOutcome> infer(InferenceRequest request) async {
    final c = classifier;
    if (c == null) {
      return const InferenceOutcome.unavailable('aucun classificateur');
    }
    try {
      final scores = await c.classify(request.message.text);
      return InferenceOutcome([
        for (final e in scores.entries)
          if (e.value >= threshold)
            RiskSignal(
              category: e.key,
              severity: e.value >= 0.85 ? Severity.high : Severity.medium,
              confidence: e.value.clamp(0.0, 1.0),
              source: 'classifier:${c.modelId}',
              reason: 'Score du classificateur local',
            ),
      ]);
    } catch (e) {
      return InferenceOutcome.unavailable('erreur: ${e.runtimeType}');
    }
  }
}

/// Modèle contextuel embarqué (LLM sur l'appareil).
class EmbeddedLlmEngine implements GuardianInferenceEngine {
  final EmbeddedBackend backend;
  final String? modelId;

  const EmbeddedLlmEngine({required this.backend, this.modelId});

  @override
  String get id => 'embedded:${backend.name}:${modelId ?? 'aucun'}';

  @override
  EngineKind get kind => EngineKind.contextual;

  @override
  Future<EngineStatus> status() async => const EngineStatus(
      EngineAvailability.notInstalled,
      'moteur embarqué non intégré en v0.2 (voir AI_MODELS.md)');

  @override
  Future<InferenceOutcome> infer(InferenceRequest request) async =>
      const InferenceOutcome.unavailable('moteur embarqué non intégré');
}
