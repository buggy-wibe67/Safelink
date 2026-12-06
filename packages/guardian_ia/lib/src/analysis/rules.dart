// SPDX-License-Identifier: Apache-2.0
// SPDX-FileCopyrightText: 2026 SafeLink contributors

/// Règles déterministes (hors ligne, rapides, explicables).
///
/// Une règle produit un *candidat* de signal ; c'est l'analyse contextuelle
/// (`context.dart`) puis la politique (`policy/`) qui décident. Un mot-clé
/// isolé ne suffit jamais à déclencher une alerte.
library;

import '../models.dart';
import 'normalizer.dart';

abstract class Rule {
  String get id;
  RiskCategory get category;
  Severity get severity;
  Set<MessageDirection> get directions;

  /// Indique qu'il s'agit d'un simple terme (insulte, mot explicite) : la
  /// politique le traite comme faible tant qu'aucun contexte ne l'aggrave.
  bool get isKeywordOnly;

  RiskSignal? evaluate(NormalizedText text, MessageDirection direction);
}

/// Règle par expressions régulières sur la forme normalisée
/// (lettres a-z et espaces simples).
class IntentRule implements Rule {
  @override
  final String id;
  @override
  final RiskCategory category;
  @override
  final Severity severity;
  @override
  final Set<MessageDirection> directions;
  @override
  final bool isKeywordOnly;
  final List<RegExp> patterns;
  final double confidence;
  final String reason;

  /// Recherche aussi dans la forme compacte (lettres espacées).
  final bool matchCompact;

  IntentRule({
    required this.id,
    required this.category,
    required this.severity,
    required List<String> patterns,
    required this.reason,
    this.confidence = 0.7,
    this.isKeywordOnly = false,
    this.matchCompact = false,
    Set<MessageDirection>? directions,
  })  : patterns = [for (final p in patterns) RegExp('(^| )(?:$p)( |\$)')],
        directions = directions ?? MessageDirection.values.toSet();

  @override
  RiskSignal? evaluate(NormalizedText text, MessageDirection direction) {
    if (!directions.contains(direction)) return null;
    final hit = patterns.any((p) => p.hasMatch(text.normalized)) ||
        (matchCompact && patterns.any((p) => p.hasMatch(text.compact)));
    if (!hit) return null;
    return RiskSignal(
      category: category,
      severity: severity,
      confidence: confidence,
      source: 'rule:$id',
      reason: reason,
    );
  }
}

/// Règle par expression régulière sur [NormalizedText.forData]
/// (chiffres conservés) : données personnelles.
class PatternRule implements Rule {
  @override
  final String id;
  @override
  final RiskCategory category;
  @override
  final Severity severity;
  @override
  final Set<MessageDirection> directions;
  @override
  bool get isKeywordOnly => false;
  final RegExp pattern;
  final String reason;
  final double confidence;

  PatternRule({
    required this.id,
    required this.category,
    required this.severity,
    required this.pattern,
    required this.reason,
    this.confidence = 0.9,
    Set<MessageDirection>? directions,
  }) : directions = directions ?? MessageDirection.values.toSet();

  @override
  RiskSignal? evaluate(NormalizedText text, MessageDirection direction) {
    if (!directions.contains(direction)) return null;
    if (!pattern.hasMatch(text.forData)) return null;
    return RiskSignal(
      category: category,
      severity: severity,
      confidence: confidence,
      source: 'rule:$id',
      reason: reason,
    );
  }
}

class RuleSet {
  final List<Rule> rules;
  final TextNormalizer normalizer;

  const RuleSet(this.rules, {this.normalizer = const TextNormalizer()});

  List<RiskSignal> evaluate(NormalizedText text, MessageDirection direction) =>
      [
        for (final r in rules)
          if (r.evaluate(text, direction) case final s?) s,
      ];

  bool isKeywordOnly(String source) =>
      rules.any((r) => 'rule:${r.id}' == source && r.isKeywordOnly);

  /// Construit des règles depuis une configuration sérialisable (JSON
  /// versionné). Types : `intent` (motifs sur texte normalisé) et `pattern`
  /// (regex sur texte avec chiffres).
  static List<Rule> fromConfig(List<Map<String, Object?>> config) {
    T byName<T extends Enum>(List<T> values, Object? name) =>
        values.firstWhere((v) => v.name == name,
            orElse: () => throw FormatException('Valeur inconnue : $name'));
    Rule build(Map<String, Object?> c) {
      final id = c['id'] as String;
      final category = byName(RiskCategory.values, c['category']);
      final severity = byName(Severity.values, c['severity']);
      final dirs = (c['directions'] as List?)
          ?.map((d) => byName(MessageDirection.values, d))
          .toSet();
      final reason = (c['reason'] as String?) ?? 'Motif détecté';
      final confidence = (c['confidence'] as num?)?.toDouble();
      switch (c['type']) {
        case 'intent':
          return IntentRule(
            id: id,
            category: category,
            severity: severity,
            patterns: (c['patterns'] as List).cast<String>(),
            reason: reason,
            confidence: confidence ?? 0.7,
            isKeywordOnly: c['keywordOnly'] == true,
            directions: dirs,
          );
        case 'pattern':
          return PatternRule(
            id: id,
            category: category,
            severity: severity,
            pattern: RegExp(c['pattern'] as String),
            reason: reason,
            confidence: confidence ?? 0.9,
            directions: dirs,
          );
        default:
          throw FormatException('Type de règle inconnu : ${c['type']}');
      }
    }

    return [for (final c in config) build(c)];
  }
}
