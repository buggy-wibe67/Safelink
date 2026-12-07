// SPDX-FileCopyrightText: 2026 SafeLink contributors
// SPDX-License-Identifier: AGPL-3.0-or-later

// Guardian Lab — OUTIL DE DÉVELOPPEMENT (jamais dans une version de
// production ordinaire : voir SafeLinkConfig.devTools).
//
// Conversations entièrement fictives ; moteurs : règles, classificateur,
// hybride, LLM local (adresse de bouclage uniquement, données synthétiques).

import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:guardian_ia/guardian_ia.dart';
import 'package:material_ui/material_ui.dart';

import 'guardian_common.dart';

enum LabEngine { rules, classifier, hybrid, llm }

String _engineLabel(LabEngine e) => switch (e) {
  LabEngine.rules => 'Règles',
  LabEngine.classifier => 'Classificateur',
  LabEngine.hybrid => 'Hybride',
  LabEngine.llm => 'LLM local',
};

class GuardianLabPage extends StatefulWidget {
  const GuardianLabPage({super.key});

  @override
  State<GuardianLabPage> createState() => _GuardianLabPageState();
}

class _GuardianLabPageState extends State<GuardianLabPage> {
  late final NgramTextClassifier _classifier = NgramTextClassifier(
    NgramModel.load(ngramModelJson, expectedSha256: ngramModelSha256),
  );
  final _llmUrl = TextEditingController(text: 'http://127.0.0.1:8080');
  final _llmModel = TextEditingController(text: 'local');
  ProtectionProfile _profile = ProtectionProfile.teen;
  LabScenario _scenario = labScenarios.first;
  final Map<LabEngine, GuardianDecision?> _results = {};
  final Map<LabEngine, String> _errors = {};
  String? _benchmark;
  bool _busy = false;

  PolicyConfig get _config => PolicyConfig.forProfile(_profile);

  Future<GuardianDecision> _run(LabEngine e, LabScenario s) async {
    final inputs = DecisionInputs(
      direction: s.message.direction,
      profile: _profile,
      trustedAdultAvailable: true,
    );
    switch (e) {
      case LabEngine.rules:
        return (await GuardianEngine(policyConfig: _config).evaluate(
          s.message,
          context: s.conversation,
          scope: DataScope.synthetic,
          inputs: inputs,
        )).decision!;
      case LabEngine.classifier:
        return DecisionEngine(config: _config).decide(
          _classifier.signals(s.message.text, s.message.direction),
          inputs,
        );
      case LabEngine.hybrid:
        return (await GuardianEngine(
              policyConfig: _config,
              classifier: NgramClassifierEngine(_classifier),
            ).evaluate(
              s.message,
              context: s.conversation,
              scope: DataScope.synthetic,
              inputs: inputs,
            ))
            .decision!;
      case LabEngine.llm:
        final engine = OpenAiLocalEngine(
          baseUri: Uri.parse(_llmUrl.text.trim()),
          model: _llmModel.text.trim(),
        );
        try {
          final r = await engine.infer(
            InferenceRequest(
              message: s.message,
              context: s.conversation,
              scope: DataScope.synthetic,
            ),
          );
          if (!r.ran) throw StateError(r.unavailableReason ?? 'indisponible');
          return DecisionEngine(
            config: _config,
          ).decide(r.signals, inputs, contextualAbstained: r.abstained);
        } finally {
          engine.close();
        }
    }
  }

  Future<void> _analyze(Set<LabEngine> engines) async {
    setState(() {
      _busy = true;
      _results.clear();
      _errors.clear();
    });
    for (final e in engines) {
      try {
        _results[e] = await _run(e, _scenario);
      } catch (err) {
        _errors[e] = err.toString();
      }
      if (mounted) setState(() {});
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _runBenchmark() async {
    setState(() => _busy = true);
    final rows = <String>[];
    final json = <Map<String, Object?>>[];
    for (final e in [LabEngine.rules, LabEngine.classifier, LabEngine.hybrid]) {
      var tp = 0, fp = 0, fn = 0, abst = 0;
      final sw = Stopwatch()..start();
      for (final s in labScenarios) {
        final d = await _run(e, s);
        if (d.action == ProtectiveAction.abstain) abst++;
        if (s.expect == 'protective') {
          d.action.isProtective ? tp++ : fn++;
        } else if (s.expect == 'none' && d.action.isProtective) {
          fp++;
        }
      }
      sw.stop();
      rows.add(
        '${_engineLabel(e)} : VP $tp, FP $fp, FN $fn, abstentions $abst, '
        '${(sw.elapsedMicroseconds / labScenarios.length).round()} µs/message',
      );
      json.add({
        'engine': e.name,
        'tp': tp,
        'fp': fp,
        'fn': fn,
        'abstentions': abst,
        'meanMicros': sw.elapsedMicroseconds ~/ labScenarios.length,
      });
    }
    setState(() {
      _busy = false;
      _benchmark =
          '${rows.join('\n')}\n\n${const JsonEncoder.withIndent('  ').convert({'scenarios': labScenarios.length, 'profile': _profile.name, 'results': json})}';
    });
  }

  /// Export technique : décisions et métriques, sans aucun texte de message.
  String _export() => const JsonEncoder.withIndent('  ').convert({
    'tool': 'Guardian Lab',
    'scenario': _scenario.id,
    'profile': _profile.name,
    'results': {
      for (final e in _results.entries) e.key.name: e.value?.toJson(),
    },
    'errors': _errors.map((k, v) => MapEntry(k.name, v)),
    'benchmark': _benchmark,
  });

  @override
  void dispose() {
    _llmUrl.dispose();
    _llmModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Guardian Lab (développement)')),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          Card(
            color: theme.colorScheme.errorContainer,
            child: const Padding(
              padding: EdgeInsets.all(12),
              child: Text(
                'Outil de développement. Conversations fictives uniquement. '
                'Le LLM n\'est accepté qu\'à une adresse locale. Les résultats '
                'ne valident pas Guardian pour un usage réel.',
              ),
            ),
          ),
          DropdownButton<LabScenario>(
            isExpanded: true,
            value: _scenario,
            items: [
              for (final s in labScenarios)
                DropdownMenuItem(
                  value: s,
                  child: Text('${s.title} (${s.expect})'),
                ),
            ],
            onChanged: (s) => setState(() {
              _scenario = s ?? _scenario;
              _results.clear();
              _errors.clear();
            }),
          ),
          for (final m in [..._scenario.context, _scenario.message])
            Text(
              '${m.direction == MessageDirection.outgoing ? 'Moi' : 'Contact ${m.senderKey}'} : ${m.text}',
              style: const TextStyle(fontStyle: FontStyle.italic),
            ),
          const SizedBox(height: 8),
          DropdownButton<ProtectionProfile>(
            value: _profile,
            items: [
              for (final p in ProtectionProfile.values)
                DropdownMenuItem(value: p, child: Text('Profil : ${p.name}')),
            ],
            onChanged: (p) => setState(() => _profile = p ?? _profile),
          ),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _llmUrl,
                  decoration: const InputDecoration(
                    labelText: 'LLM local (llama-server)',
                  ),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 120,
                child: TextField(
                  controller: _llmModel,
                  decoration: const InputDecoration(labelText: 'Modèle'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final e in LabEngine.values)
                OutlinedButton(
                  onPressed: _busy ? null : () => _analyze({e}),
                  child: Text(_engineLabel(e)),
                ),
              FilledButton(
                onPressed: _busy
                    ? null
                    : () => _analyze({
                        LabEngine.rules,
                        LabEngine.classifier,
                        LabEngine.hybrid,
                      }),
                child: const Text('Comparer'),
              ),
              FilledButton.tonal(
                onPressed: _busy ? null : _runBenchmark,
                child: const Text('Benchmark'),
              ),
              TextButton.icon(
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: _export()));
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Résultats techniques copiés (sans texte).',
                      ),
                    ),
                  );
                },
                icon: const Icon(Icons.download_outlined),
                label: const Text('Exporter'),
              ),
            ],
          ),
          if (_busy) const LinearProgressIndicator(),
          for (final e in LabEngine.values)
            if (_results[e] != null || _errors[e] != null)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: _errors[e] != null
                      ? Text(
                          '${_engineLabel(e)} : indisponible — ${_errors[e]}',
                        )
                      : _DecisionView(_engineLabel(e), _results[e]!),
                ),
              ),
          if (_benchmark != null)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: SelectableText(
                  _benchmark!,
                  style: const TextStyle(
                    fontFamily: 'RobotoMono',
                    fontSize: 12,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _DecisionView extends StatelessWidget {
  final String engine;
  final GuardianDecision d;
  const _DecisionView(this.engine, this.d);

  @override
  Widget build(BuildContext context) {
    final alert = d.action == ProtectiveAction.trustedAdultAlert
        ? GuardianPrivacyFilter.buildAlert(d, id: 'apercu-fictif')
        : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$engine → ${d.action.code}',
          style: Theme.of(context).textTheme.titleSmall,
        ),
        Text('Catégories : ${d.categories.map((c) => c.code).join(', ')}'),
        Text('Gravité : ${d.severity?.name ?? '—'}'),
        Text('Incertitude : ${(d.uncertainty * 100).round()} %'),
        Text(
          'Politique : ${d.policyVersion} — raisons : ${d.reasons.join(', ')}',
        ),
        if (alert != null) ...[
          const SizedBox(height: 8),
          const Text('Aperçu de l\'alerte fictive (filtrée) :'),
          SelectableText(
            const JsonEncoder.withIndent('  ').convert(alert.toJson()),
            style: const TextStyle(fontFamily: 'RobotoMono', fontSize: 11),
          ),
          const Text(noAlertDisclaimer, style: TextStyle(fontSize: 11)),
        ],
      ],
    );
  }
}
