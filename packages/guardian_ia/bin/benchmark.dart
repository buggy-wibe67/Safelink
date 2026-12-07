// SPDX-License-Identifier: Apache-2.0
// SPDX-FileCopyrightText: 2026 SafeLink contributors

// Mesure la latence du moteur de règles sur les scénarios synthétiques.
//   dart run bin/benchmark.dart   (ou compilé : dart compile exe)
import 'dart:io';

import 'package:guardian_ia/guardian_ia.dart';
import 'package:guardian_ia/src/evaluation/scenario_eval.dart';

Future<void> main() async {
  final scenarios = Scenario.load('test/scenarios/scenarios_fr.json');
  final engine = GuardianEngine();
  for (var i = 0; i < 3; i++) {
    for (final s in scenarios) {
      engine.evaluateRulesOnly(s.message, s.context);
    }
  }
  const rounds = 50;
  final sw = Stopwatch()..start();
  for (var i = 0; i < rounds; i++) {
    for (final s in scenarios) {
      engine.evaluateRulesOnly(s.message, s.context);
    }
  }
  sw.stop();
  final n = rounds * scenarios.length;
  final perMsgUs = sw.elapsedMicroseconds / n;
  print('Messages analysés : $n');
  print(
      'Latence moyenne (règles + contexte) : ${perMsgUs.toStringAsFixed(1)} µs/message');
  print(
      'RSS du processus : ${(ProcessInfo.currentRss / 1048576).toStringAsFixed(1)} Mo');
  print(
      'Plateforme : ${Platform.operatingSystem} ${Platform.numberOfProcessors} cœurs, Dart ${Platform.version.split(' ').first}');
}
