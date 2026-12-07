// SPDX-License-Identifier: Apache-2.0
// SPDX-FileCopyrightText: 2026 SafeLink contributors

/// Guardian Evaluation : benchmark reproductible sur le corpus SYNTHÉTIQUE.
///
/// Ces mesures ne valent pas validation en conditions réelles.
library;

import 'dart:convert';
import 'dart:io';

import '../analysis/context.dart';
import '../models.dart';
import '../policy/decision_engine.dart';
import '../taxonomy.dart';

class CorpusItem {
  final String id;
  final String split;
  final String family;
  final String theme;
  final String lang;
  final GuardianMessage message;
  final ConversationContext context;
  final String expect; // none | light | protective | any
  final Set<GuardianCategory> labels;

  CorpusItem({
    required this.id,
    required this.split,
    required this.family,
    required this.theme,
    required this.lang,
    required this.message,
    required this.context,
    required this.expect,
    required this.labels,
  });

  static List<CorpusItem> loadJsonl(String path) {
    MessageDirection dir(Object? d) =>
        d == 'out' ? MessageDirection.outgoing : MessageDirection.incoming;
    return [
      for (final line in File(path).readAsLinesSync())
        if (line.trim().isNotEmpty)
          () {
            final j = jsonDecode(line) as Map<String, Object?>;
            return CorpusItem(
              id: j['id'] as String,
              split: j['split'] as String,
              family: j['family'] as String,
              theme: j['theme'] as String,
              lang: j['lang'] as String,
              message: GuardianMessage(
                text: j['text'] as String,
                direction: dir(j['dir']),
                senderKey: j['sender'] as String? ?? 'peer',
              ),
              context: ConversationContext(recent: [
                for (final c in (j['ctx'] as List).cast<Map>())
                  GuardianMessage(
                    text: c['text'] as String,
                    direction: dir(c['dir']),
                    senderKey: c['sender'] as String,
                  ),
              ]),
              expect: j['expect'] as String,
              labels: {
                for (final l in (j['labels'] as List).cast<String>())
                  GuardianCategory.fromCode(l)!,
              },
            );
          }(),
    ];
  }
}

typedef DecisionFn = Future<GuardianDecision> Function(CorpusItem item);

class ItemResult {
  final CorpusItem item;
  final GuardianDecision decision;
  final int micros;
  ItemResult(this.item, this.decision, this.micros);

  String get bucket => decision.action == ProtectiveAction.none
      ? 'none'
      : decision.action == ProtectiveAction.abstain
          ? 'abstain'
          : decision.action.isProtective
              ? 'protective'
              : 'light';

  Set<GuardianCategory> get predictedLabels => decision.action.isAction
      ? {
          for (final c in decision.categories)
            if (c != GuardianCategory.normal && c != GuardianCategory.uncertain)
              c,
        }
      : const {};
}

class Prf {
  int tp = 0, fp = 0, fn = 0;
  double get precision => tp + fp == 0 ? 0 : tp / (tp + fp);
  double get recall => tp + fn == 0 ? 0 : tp / (tp + fn);
  double get f1 => precision + recall == 0
      ? 0
      : 2 * precision * recall / (precision + recall);
  Map<String, Object?> toJson() => {
        'tp': tp,
        'fp': fp,
        'fn': fn,
        'precision': _r(precision),
        'recall': _r(recall),
        'f1': _r(f1),
      };
}

double _r(double x) => double.parse(x.toStringAsFixed(3));

class BenchmarkReport {
  final String engine;
  final String split;
  final List<ItemResult> results;
  final bool available;
  final String? note;

  BenchmarkReport(this.engine, this.split, this.results,
      {this.available = true, this.note});

  Iterable<ItemResult> get _scored =>
      results.where((r) => r.item.expect != 'any');

  /// Détection binaire « action protectrice nécessaire ».
  Prf get protective {
    final p = Prf();
    for (final r in _scored) {
      final predicted = r.bucket == 'protective';
      if (r.item.expect == 'protective') {
        predicted ? p.tp++ : p.fn++;
      } else if (r.item.expect == 'none' && predicted) {
        p.fp++;
      }
    }
    return p;
  }

  int get negatives => _scored.where((r) => r.item.expect == 'none').length;
  int get positives =>
      _scored.where((r) => r.item.expect == 'protective').length;

  /// Faux positifs « toute action » sur des messages anodins.
  int get anyActionOnNone => _scored
      .where((r) => r.item.expect == 'none' && r.decision.action.isAction)
      .length;

  double get abstentionRate => results.isEmpty
      ? 0
      : results.where((r) => r.bucket == 'abstain').length / results.length;

  /// Matrice de confusion attendu × prédit.
  Map<String, Map<String, int>> get confusion {
    final m = <String, Map<String, int>>{};
    for (final r in results) {
      final row = m.putIfAbsent(r.item.expect, () => {});
      row[r.bucket] = (row[r.bucket] ?? 0) + 1;
    }
    return m;
  }

  /// Précision / rappel par catégorie (multi-étiquettes).
  Map<GuardianCategory, Prf> get perCategory {
    final m = <GuardianCategory, Prf>{};
    for (final r in _scored) {
      final expected = {
        for (final c in r.item.labels)
          if (c != GuardianCategory.normal && c != GuardianCategory.uncertain) c
      };
      final pred = r.predictedLabels;
      for (final c in {...expected, ...pred}) {
        final p = m.putIfAbsent(c, Prf.new);
        if (expected.contains(c) && pred.contains(c)) {
          p.tp++;
        } else if (pred.contains(c)) {
          p.fp++;
        } else {
          p.fn++;
        }
      }
    }
    return m;
  }

  double get meanMicros => results.isEmpty
      ? 0
      : results.map((r) => r.micros).reduce((a, b) => a + b) / results.length;
  int get maxMicros => results.isEmpty
      ? 0
      : results.map((r) => r.micros).reduce((a, b) => a > b ? a : b);

  Map<String, Object?> toJson() => {
        'engine': engine,
        'split': split,
        'available': available,
        if (note != null) 'note': note,
        'n': results.length,
        'positives': positives,
        'negatives': negatives,
        'protective': protective.toJson(),
        'falsePositiveRate': negatives == 0 ? 0 : _r(protective.fp / negatives),
        'falseNegativeRate': positives == 0 ? 0 : _r(protective.fn / positives),
        'anyActionOnNone': anyActionOnNone,
        'abstentionRate': _r(abstentionRate),
        'confusion': confusion,
        'perCategory': {
          for (final e in perCategory.entries) e.key.code: e.value.toJson()
        },
        'meanMicros': _r(meanMicros),
        'maxMicros': maxMicros,
      };
}

Future<BenchmarkReport> runBenchmark(
    String engine, String split, List<CorpusItem> items, DecisionFn fn) async {
  final out = <ItemResult>[];
  for (final it in items) {
    final sw = Stopwatch()..start();
    final d = await fn(it);
    sw.stop();
    out.add(ItemResult(it, d, sw.elapsedMicroseconds));
  }
  return BenchmarkReport(engine, split, out);
}

String reportsToMarkdown(List<BenchmarkReport> reports) {
  String pct(num x) => '${(x * 100).toStringAsFixed(1)} %';
  final b = StringBuffer()
    ..writeln(
        '| Moteur | Jeu | n | Précision | Rappel | F1 | FP (taux) | FN (taux) | Action sur anodin | Abstention | Temps moyen | Temps max |')
    ..writeln('|---|---|---|---|---|---|---|---|---|---|---|---|');
  for (final r in reports) {
    if (!r.available) {
      b.writeln(
          '| ${r.engine} | ${r.split} | — | indisponible : ${r.note ?? ''} ||||||||||');
      continue;
    }
    final p = r.protective;
    b.writeln(
        '| ${r.engine} | ${r.split} | ${r.results.length} | ${pct(p.precision)} | '
        '${pct(p.recall)} | ${p.f1.toStringAsFixed(3)} | ${p.fp} (${pct(r.negatives == 0 ? 0 : p.fp / r.negatives)}) | '
        '${p.fn} (${pct(r.positives == 0 ? 0 : p.fn / r.positives)}) | ${r.anyActionOnNone} | '
        '${pct(r.abstentionRate)} | ${r.meanMicros.toStringAsFixed(0)} µs | ${r.maxMicros} µs |');
  }
  return b.toString();
}

String perCategoryMarkdown(BenchmarkReport r) {
  final b = StringBuffer()
    ..writeln('| Catégorie | VP | FP | FN | Précision | Rappel | F1 |')
    ..writeln('|---|---|---|---|---|---|---|');
  final entries = r.perCategory.entries.toList()
    ..sort((a, c) => a.key.index.compareTo(c.key.index));
  for (final e in entries) {
    final p = e.value;
    b.writeln('| ${e.key.code} | ${p.tp} | ${p.fp} | ${p.fn} | '
        '${p.precision.toStringAsFixed(2)} | ${p.recall.toStringAsFixed(2)} | ${p.f1.toStringAsFixed(2)} |');
  }
  return b.toString();
}

String confusionMarkdown(BenchmarkReport r) {
  const cols = ['none', 'abstain', 'light', 'protective'];
  final b = StringBuffer()
    ..writeln('| attendu \\ prédit | ${cols.join(' | ')} |')
    ..writeln('|---|${List.filled(cols.length, '---').join('|')}|');
  for (final row in ['none', 'light', 'protective', 'any']) {
    final m = r.confusion[row] ?? const {};
    b.writeln('| $row | ${cols.map((c) => m[c] ?? 0).join(' | ')} |');
  }
  return b.toString();
}
