// Petit outil de démonstration : lit des lignes sur stdin et affiche le verdict.
//
//   dart run bin/guardian_cli.dart [--ollama] [--model llama3.2:3b] [--out]
import 'dart:convert';
import 'dart:io';

import 'package:guardian_ia/guardian_ia.dart';

Future<void> main(List<String> args) async {
  final useOllama = args.contains('--ollama');
  final mi = args.indexOf('--model');
  final model = mi >= 0 && mi + 1 < args.length ? args[mi + 1] : 'llama3.2:3b';
  final direction = args.contains('--out')
      ? MessageDirection.outgoing
      : MessageDirection.incoming;
  final ollama = useOllama ? OllamaAnalyzer(model: model) : null;
  final engine = GuardianEngine(
    llm: ollama,
    policy: const DecisionPolicy(PolicyThresholds.child),
  );
  stderr.writeln('Guardian IA — sens=${direction.name}, '
      'llm=${ollama?.name ?? "aucun"}. Une ligne par message, Ctrl+D pour finir.');
  await for (final line
      in stdin.transform(utf8.decoder).transform(const LineSplitter())) {
    final v = await engine
        .evaluate(GuardianMessage(text: line, direction: direction));
    stdout.writeln('${v.action.name}\t${v.maxSeverity?.name ?? "-"}\t'
        '${v.degraded ? "dégradé\t" : ""}'
        '${v.signals.map((s) => "${s.category.name}@${s.source}").join(", ")}');
  }
  ollama?.close();
}
