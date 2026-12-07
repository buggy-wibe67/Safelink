// SPDX-License-Identifier: Apache-2.0
// SPDX-FileCopyrightText: 2026 SafeLink contributors

/// Règles déterministes, configurables, versionnées et explicables.
///
/// Une règle produit un **signal à examiner**, jamais une accusation : c'est
/// l'analyse contextuelle puis le moteur de décision déterministe qui
/// décident. Un mot-clé isolé ne suffit jamais à déclencher une alerte.
///
/// Chaque règle porte : identifiant unique, catégorie(s), conditions
/// (motifs), exceptions, gravité indicative, contexte nécessaire, version,
/// description et exemples positifs/négatifs vérifiés par les tests.
/// Une règle peut être désactivée expérimentalement par configuration
/// ([RuleOverrides]) sans modifier le code source.
library;

import '../models.dart';
import '../taxonomy.dart';
import 'normalizer.dart';

/// Version du jeu de règles par défaut.
const String defaultRulesVersion = 'fr-en-2026.12.2';

/// Contexte nécessaire pour qu'une règle puisse justifier une intervention.
enum ContextRequirement {
  /// Le message seul suffit à produire un signal.
  none,

  /// Le signal reste faible tant que le contexte (répétition, ciblage…) ne
  /// l'aggrave pas.
  conversation,
}

abstract class Rule {
  String get id;
  String get version;
  String get description;
  RiskCategory get category;
  Set<GuardianCategory> get labels;
  Severity get severity;
  Set<MessageDirection> get directions;
  ContextRequirement get contextRequired;

  /// Exemples (synthétiques) devant déclencher / ne pas déclencher la règle.
  List<String> get positiveExamples;
  List<String> get negativeExamples;

  /// Indique qu'il s'agit d'un simple terme (insulte, mot explicite) : la
  /// politique le traite comme faible tant qu'aucun contexte ne l'aggrave.
  bool get isKeywordOnly;

  RiskSignal? evaluate(NormalizedText text, MessageDirection direction);

  Map<String, Object?> describe() => {
        'id': id,
        'version': version,
        'description': description,
        'category': category.name,
        'labels': [for (final l in labels) l.code],
        'severity': severity.name,
        'directions': [for (final d in directions) d.name],
        'contextRequired': contextRequired.name,
        'keywordOnly': isKeywordOnly,
      };
}

RegExp _word(String p) => RegExp('(^| )(?:$p)( |\$)');

/// Règle par expressions régulières sur la forme normalisée
/// (lettres a-z et espaces simples).
class IntentRule extends Rule {
  @override
  final String id;
  @override
  final String version;
  @override
  final RiskCategory category;
  @override
  final Set<GuardianCategory> labels;
  @override
  final Severity severity;
  @override
  final Set<MessageDirection> directions;
  @override
  final bool isKeywordOnly;
  @override
  final ContextRequirement contextRequired;
  @override
  final List<String> positiveExamples;
  @override
  final List<String> negativeExamples;
  final List<RegExp> patterns;

  /// Exceptions propres à la règle : si l'une correspond, pas de signal.
  final List<RegExp> exceptions;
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
    this.version = '1',
    this.labels = const {},
    List<String> exceptions = const [],
    this.confidence = 0.7,
    this.isKeywordOnly = false,
    this.matchCompact = false,
    this.contextRequired = ContextRequirement.none,
    this.positiveExamples = const [],
    this.negativeExamples = const [],
    Set<MessageDirection>? directions,
  })  : patterns = [for (final p in patterns) _word(p)],
        exceptions = [for (final p in exceptions) _word(p)],
        directions = directions ?? MessageDirection.values.toSet();

  @override
  String get description => reason;

  @override
  RiskSignal? evaluate(NormalizedText text, MessageDirection direction) {
    if (!directions.contains(direction)) return null;
    final hit = patterns.any((p) => p.hasMatch(text.normalized)) ||
        (matchCompact && patterns.any((p) => p.hasMatch(text.compact)));
    if (!hit) return null;
    if (exceptions.any((e) => e.hasMatch(text.normalized))) return null;
    return RiskSignal(
      category: category,
      severity: severity,
      confidence: confidence,
      source: 'rule:$id',
      reason: reason,
      labels: labels,
    );
  }
}

/// Règle par expression régulière sur [NormalizedText.forData]
/// (chiffres conservés) : données personnelles.
class PatternRule extends Rule {
  @override
  final String id;
  @override
  final String version;
  @override
  final RiskCategory category;
  @override
  final Set<GuardianCategory> labels;
  @override
  final Severity severity;
  @override
  final Set<MessageDirection> directions;
  @override
  bool get isKeywordOnly => false;
  @override
  ContextRequirement get contextRequired => ContextRequirement.none;
  @override
  final List<String> positiveExamples;
  @override
  final List<String> negativeExamples;
  final RegExp pattern;
  final String reason;
  final double confidence;

  PatternRule({
    required this.id,
    required this.category,
    required this.severity,
    required this.pattern,
    required this.reason,
    this.version = '1',
    this.labels = const {},
    this.confidence = 0.9,
    this.positiveExamples = const [],
    this.negativeExamples = const [],
    Set<MessageDirection>? directions,
  }) : directions = directions ?? MessageDirection.values.toSet();

  @override
  String get description => reason;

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
      labels: labels,
    );
  }
}

/// Réglages expérimentaux appliqués sans modifier le code (JSON).
///
/// ```json
/// {"version": "local-1", "disabled": ["harassment.insult"]}
/// ```
class RuleOverrides {
  final String version;
  final Set<String> disabled;

  const RuleOverrides({this.version = 'none', this.disabled = const {}});

  factory RuleOverrides.fromJson(Map<String, Object?> j) => RuleOverrides(
        version: (j['version'] as String?) ?? 'local',
        disabled: {...((j['disabled'] as List?) ?? const []).cast<String>()},
      );

  Map<String, Object?> toJson() =>
      {'version': version, 'disabled': disabled.toList()..sort()};
}

class RuleSet {
  final List<Rule> allRules;
  final RuleOverrides overrides;
  final TextNormalizer normalizer;
  final String version;

  RuleSet(
    this.allRules, {
    this.normalizer = const TextNormalizer(),
    this.overrides = const RuleOverrides(),
    this.version = defaultRulesVersion,
  }) {
    final ids = <String>{};
    for (final r in allRules) {
      if (!ids.add(r.id)) {
        throw ArgumentError('Identifiant de règle en double : ${r.id}');
      }
    }
  }

  /// Règles actives (après désactivations expérimentales).
  List<Rule> get rules => [
        for (final r in allRules)
          if (!overrides.disabled.contains(r.id)) r
      ];

  List<RiskSignal> evaluate(NormalizedText text, MessageDirection direction) =>
      [
        for (final r in rules)
          if (r.evaluate(text, direction) case final s?) s,
      ];

  bool isKeywordOnly(String source) =>
      allRules.any((r) => 'rule:${r.id}' == source && r.isKeywordOnly);

  /// Catalogue des règles (pour documentation et Guardian Lab).
  List<Map<String, Object?>> catalog() => [
        for (final r in allRules)
          {...r.describe(), 'enabled': !overrides.disabled.contains(r.id)},
      ];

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
      final labels = {
        for (final l in (c['labels'] as List? ?? const []))
          GuardianCategory.fromCode(l as String) ??
              (throw FormatException('Catégorie inconnue : $l')),
      };
      final reason = (c['reason'] as String?) ??
          (c['description'] as String?) ??
          'Motif détecté';
      final confidence = (c['confidence'] as num?)?.toDouble();
      final version = (c['version'] as String?) ?? '1';
      switch (c['type']) {
        case 'intent':
          return IntentRule(
            id: id,
            version: version,
            category: category,
            labels: labels,
            severity: severity,
            patterns: (c['patterns'] as List).cast<String>(),
            exceptions: ((c['exceptions'] as List?) ?? const []).cast<String>(),
            reason: reason,
            confidence: confidence ?? 0.7,
            isKeywordOnly: c['keywordOnly'] == true,
            contextRequired: c['contextRequired'] == 'conversation'
                ? ContextRequirement.conversation
                : ContextRequirement.none,
            directions: dirs,
          );
        case 'pattern':
          return PatternRule(
            id: id,
            version: version,
            category: category,
            labels: labels,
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
