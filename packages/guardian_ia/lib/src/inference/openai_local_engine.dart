// SPDX-License-Identifier: Apache-2.0
// SPDX-FileCopyrightText: 2026 SafeLink contributors

/// Guardian LLM : adaptateur pour un serveur local compatible OpenAI
/// (`llama-server` de llama.cpp, ou tout moteur GGUF local exposant
/// `/v1/chat/completions`).
///
/// Mêmes garanties que `OllamaEngine` : adresse de bouclage imposée,
/// données synthétiques uniquement (v0.3), délai, annulation, validation
/// stricte du JSON, aucune exécution de commande, mode dégradé.
library;

import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models.dart';
import 'inference_engine.dart';
import 'ollama_engine.dart';

class OpenAiLocalEngine implements GuardianInferenceEngine {
  final Uri baseUri;
  final String model;
  final Duration timeout;
  final Set<DataScope> allowedScopes;
  final int maxTokens;
  final http.Client _client;
  bool _cancelled = false;

  OpenAiLocalEngine({
    required this.baseUri,
    this.model = 'local',
    this.timeout = const Duration(seconds: 30),
    this.allowedScopes = const {DataScope.synthetic},
    this.maxTokens = 200,
    http.Client? client,
  }) : _client = client ?? http.Client() {
    if (!isLoopback(baseUri)) throw NonLocalEndpointException(baseUri);
  }

  @override
  String get id => 'llm-openai-local:$model';

  @override
  EngineKind get kind => EngineKind.contextual;

  /// Annule les requêtes futures (les requêtes en cours expirent au délai).
  void cancel() => _cancelled = true;

  @override
  Future<EngineStatus> status() async {
    try {
      final r = await _client
          .get(baseUri.resolve('/v1/models'))
          .timeout(const Duration(seconds: 3));
      return r.statusCode == 200
          ? const EngineStatus(EngineAvailability.ready, 'serveur local')
          : EngineStatus(EngineAvailability.error, 'HTTP ${r.statusCode}');
    } catch (_) {
      return const EngineStatus(
          EngineAvailability.notInstalled, 'serveur local non joignable');
    }
  }

  @override
  Future<InferenceOutcome> infer(InferenceRequest request) async {
    if (_cancelled) return const InferenceOutcome.unavailable('annulé');
    if (!allowedScopes.contains(request.scope)) {
      return const InferenceOutcome.unavailable(
          'LLM réservé aux données synthétiques');
    }
    try {
      final res = await _client
          .post(
            baseUri.resolve('/v1/chat/completions'),
            headers: {'content-type': 'application/json'},
            body: jsonEncode({
              'model': model,
              'temperature': 0,
              'max_tokens': maxTokens,
              'response_format': {'type': 'json_object'},
              // Modèles « à réflexion » (Qwen3) : réponse directe.
              'chat_template_kwargs': {'enable_thinking': false},
              'messages': [
                {'role': 'system', 'content': OllamaEngine.systemPrompt},
                {
                  'role': 'user',
                  'content':
                      'Sens: ${request.message.direction.name}\n<<<\n${request.message.text.replaceAll('>>>', '> > >')}\n>>>',
                },
              ],
            }),
          )
          .timeout(timeout);
      if (res.statusCode != 200) {
        return InferenceOutcome.unavailable('HTTP ${res.statusCode}');
      }
      final body = jsonDecode(utf8.decode(res.bodyBytes)) as Map;
      final content = ((body['choices'] as List?)?.firstOrNull
          as Map?)?['message']?['content'];
      if (content is! String) {
        return const InferenceOutcome.unavailable('réponse invalide');
      }
      // Tolère un bloc de code markdown autour du JSON, rien d'autre.
      final cleaned = content
          .replaceAll(RegExp(r'^```(json)?\s*', multiLine: true), '')
          .replaceAll(RegExp(r'```\s*$', multiLine: true), '')
          .trim();
      return OllamaEngine.parseOutcome(cleaned, source: 'llm:$model') ??
          const InferenceOutcome.unavailable('JSON invalide');
    } on TimeoutException {
      return const InferenceOutcome.unavailable('délai dépassé');
    } catch (e) {
      return InferenceOutcome.unavailable('erreur: ${e.runtimeType}');
    }
  }

  void close() => _client.close();
}
