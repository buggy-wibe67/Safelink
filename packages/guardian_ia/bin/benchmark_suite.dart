// SPDX-License-Identifier: Apache-2.0
// SPDX-FileCopyrightText: 2026 SafeLink contributors

// Benchmark comparatif reproductible : règles seules, classificateur seul,
// LLM seul (si un serveur local est disponible), approche hybride.
//
//   dart run bin/benchmark_suite.dart [--split test|val|dev|all]
//        [--ollama http://127.0.0.1:11434 --model qwen2.5:0.5b]
//        [--openai http://127.0.0.1:8080 --model nom]   (llama.cpp server)
//        [--llm-limit 120] [--out ../../docs/reports]
//
// Données SYNTHÉTIQUES uniquement ; le LLM n'est appelé qu'en local.
import 'dart:convert';
import 'dart:io';

import 'package:guardian_ia/guardian_ia.dart';
import 'package:guardian_ia/src/evaluation/benchmark.dart';

/// Les signaux LLM sont plafonnés en production ; pour mesurer la capacité
/// brute du LLM seul, on les ré-étiquette en source « bench ».
List<RiskSignal> _uncapped(List<RiskSignal> s) => [
      for (final x in s)
        RiskSignal(
            category: x.category,
            severity: x.severity,
            confidence: x.confidence,
            source: 'bench:${x.source}',
            reason: x.reason,
            labels: x.labels),
    ];

Future<void> main(List<String> args) async {
  String? opt(String n) {
    final i = args.indexOf(n);
    return i >= 0 && i + 1 < args.length ? args[i + 1] : null;
  }

  final split = opt('--split') ?? 'test';
  final outDir = opt('--out') ?? '../../docs/reports';
  final llmLimit = int.tryParse(opt('--llm-limit') ?? '') ?? 1 << 30;
  final splits = split == 'all' ? ['dev', 'val', 'test'] : [split];

  final model =
      NgramModel.load(ngramModelJson, expectedSha256: ngramModelSha256);
  final clf = NgramTextClassifier(model);
  const config = PolicyConfig.teen;
  final decision = DecisionEngine(config: config);

  GuardianInferenceEngine? llm;
  String llmName = 'aucun';
  if (opt('--ollama') case final u?) {
    llm = OllamaEngine(
        baseUri: Uri.parse(u),
        model: opt('--model') ?? 'qwen2.5:0.5b',
        timeout: const Duration(seconds: 60));
    llmName = llm.id;
  } else if (opt('--openai') case final u?) {
    llm = OpenAiLocalEngine(
        baseUri: Uri.parse(u),
        model: opt('--model') ?? 'local',
        timeout: const Duration(seconds: 90));
    llmName = llm.id;
  }

  final reports = <BenchmarkReport>[];
  for (final s in splits) {
    final items = CorpusItem.loadJsonl('test/corpus/$s.jsonl');
    DecisionInputs inputs(CorpusItem i) =>
        DecisionInputs(direction: i.message.direction, profile: config.profile);

    final rulesEngine = GuardianEngine(policyConfig: config);
    final ruleItems = items;
    reports.add(await runBenchmark('règles', s, ruleItems, (i) async {
      final v = await rulesEngine.evaluate(i.message,
          context: i.context, scope: DataScope.synthetic, inputs: inputs(i));
      return v.decision!;
    }));

    reports.add(await runBenchmark(
        'classificateur',
        s,
        items,
        (i) async => decision.decide(
            clf.signals(i.message.text, i.message.direction), inputs(i))));

    final hybrid = GuardianEngine(
        policyConfig: config, classifier: NgramClassifierEngine(clf));
    reports.add(await runBenchmark(
        'hybride (règles + classificateur)', s, items, (i) async {
      final v = await hybrid.evaluate(i.message,
          context: i.context, scope: DataScope.synthetic, inputs: inputs(i));
      return v.decision!;
    }));

    if (llm != null) {
      final st = await llm.status();
      if (!st.isReady) {
        reports.add(BenchmarkReport('LLM $llmName', s, const [],
            available: false, note: st.toString()));
      } else {
        // Échantillon réparti sur tout le jeu (un scénario sur n), déterministe.
        final stride = (items.length / llmLimit).ceil().clamp(1, items.length);
        final subset = [
          for (var k = 0; k < items.length; k += stride) items[k],
        ];
        var failures = 0;
        reports.add(
            await runBenchmark('LLM seul ($llmName)', s, subset, (i) async {
          final r = await llm!.infer(InferenceRequest(
              message: i.message,
              context: i.context,
              scope: DataScope.synthetic));
          if (!r.ran) failures++;
          return decision.decide(_uncapped(r.signals), inputs(i),
              contextualAbstained: r.abstained);
        }));
        stderr.writeln('LLM : $failures échecs / ${subset.length}');
        final full = GuardianEngine(
            policyConfig: config,
            classifier: NgramClassifierEngine(clf),
            contextual: llm,
            contextualTrigger: ContextualTrigger.whenUncertain);
        reports.add(await runBenchmark(
            'hybride + LLM si doute ($llmName)', s, subset, (i) async {
          final v = await full.evaluate(i.message,
              context: i.context,
              scope: DataScope.synthetic,
              inputs: inputs(i));
          return v.decision!;
        }));
      }
    }
  }

  final md = StringBuffer()
    ..writeln(
        '# Benchmark Guardian — ${DateTime.now().toUtc().toIso8601String()}')
    ..writeln()
    ..writeln(
        'Corpus SYNTHÉTIQUE v0.3 (familles disjointes entre dev/val/test). '
        'Profil : ${config.profile.name}. Positif = action protectrice attendue.')
    ..writeln(
        'Machine : ${Platform.operatingSystem}, ${Platform.numberOfProcessors} cœurs, '
        'Dart ${Platform.version.split(' ').first}. RSS final : '
        '${(ProcessInfo.currentRss / 1048576).toStringAsFixed(0)} Mo. '
        'Classificateur : ${model.version}, ${ngramModelBytes ~/ 1024} Ko.')
    ..writeln()
    ..writeln(reportsToMarkdown(reports));
  for (final r in reports.where((r) => r.available && r.results.isNotEmpty)) {
    md
      ..writeln('## ${r.engine} — ${r.split}')
      ..writeln()
      ..writeln(confusionMarkdown(r))
      ..writeln(perCategoryMarkdown(r));
  }
  stdout.writeln(md);
  Directory(outDir).createSync(recursive: true);
  final tag = splits.join('-') + (llm == null ? '' : '-llm');
  File('$outDir/benchmark-$tag.md').writeAsStringSync(md.toString());
  File('$outDir/benchmark-$tag.json').writeAsStringSync(
      const JsonEncoder.withIndent('  ')
          .convert([for (final r in reports) r.toJson()]));
  (llm as dynamic)?.close();
}
