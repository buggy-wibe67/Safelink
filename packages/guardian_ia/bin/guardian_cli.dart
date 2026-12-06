// SPDX-License-Identifier: Apache-2.0
// SPDX-FileCopyrightText: 2026 SafeLink contributors

// Démonstration : lit des lignes SYNTHÉTIQUES sur stdin et affiche le verdict.
//
//   dart run bin/guardian_cli.dart [--out] [--profile child|teen|adult]
//                                  [--ollama] [--model llama3.2:3b]
//
// Avec --ollama, le texte n'est envoyé qu'à une instance Ollama locale
// (127.0.0.1) et uniquement parce que les données sont déclarées synthétiques.
import 'dart:convert';
import 'dart:io';

import 'package:guardian_ia/guardian_ia.dart';

Future<void> main(List<String> args) async {
  String? opt(String name) {
    final i = args.indexOf(name);
    return i >= 0 && i + 1 < args.length ? args[i + 1] : null;
  }

  final direction = args.contains('--out')
      ? MessageDirection.outgoing
      : MessageDirection.incoming;
  final profile = ProtectionProfile.values.firstWhere(
      (p) => p.name == opt('--profile'),
      orElse: () => ProtectionProfile.teen);
  final ollama = args.contains('--ollama')
      ? OllamaEngine(model: opt('--model') ?? 'llama3.2:3b')
      : null;
  final engine = GuardianEngine(
    contextual: ollama,
    policyConfig: PolicyConfig.forProfile(profile),
  );
  final status = await engine.status();
  stderr.writeln('Guardian — sens=${direction.name}, profil=${profile.name}, '
      'mode=${status.bestMode.name}. Données synthétiques uniquement.');
  await for (final line
      in stdin.transform(utf8.decoder).transform(const LineSplitter())) {
    final v = await engine.evaluate(
        GuardianMessage(text: line, direction: direction),
        scope: DataScope.synthetic);
    stdout.writeln([
      v.action.name,
      v.maxSeverity?.name ?? '-',
      if (v.offerSupport) 'aide',
      if (v.escalationCandidate) 'escalade?',
      if (v.degraded) 'dégradé',
      v.signals.map((s) => '${s.category.name}@${s.source}').join(','),
    ].join('\t'));
  }
  ollama?.close();
}
