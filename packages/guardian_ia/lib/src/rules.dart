/// Moteur de règles déterministes (hors ligne, rapide, explicable).
library;

import 'models.dart';
import 'normalizer.dart';

/// Une règle évalue un texte normalisé et renvoie zéro ou plusieurs signaux.
abstract class Rule {
  String get id;
  RiskCategory get category;
  Severity get severity;

  /// Directions auxquelles la règle s'applique (par défaut : les deux).
  Set<MessageDirection> get directions => MessageDirection.values.toSet();

  List<RiskSignal> evaluate(NormalizedText text, MessageDirection direction);
}

/// Règle par termes (mots ou expressions), appliquée sur la forme normalisée.
/// Les termes doivent eux-mêmes être fournis sous forme normalisée
/// (minuscules, sans accents). Les termes d'au moins [compactMinLength]
/// caractères sont aussi recherchés dans la forme compacte, ce qui détecte
/// « s.u.i.c.i.d.e » ; les termes courts ne le sont pas pour limiter les
/// faux positifs.
class TermRule extends Rule {
  @override
  final String id;
  @override
  final RiskCategory category;
  @override
  final Severity severity;
  @override
  final Set<MessageDirection> directions;
  final List<String> terms;
  final double confidence;
  final int compactMinLength;

  TermRule({
    required this.id,
    required this.category,
    required this.severity,
    required this.terms,
    this.confidence = 0.7,
    this.compactMinLength = 7,
    Set<MessageDirection>? directions,
  }) : directions = directions ?? MessageDirection.values.toSet();

  @override
  List<RiskSignal> evaluate(NormalizedText text, MessageDirection direction) {
    if (!directions.contains(direction)) return const [];
    final padded = ' ${text.normalized} ';
    for (final term in terms) {
      final hit = padded.contains(' $term ') ||
          (term.replaceAll(' ', '').length >= compactMinLength &&
              text.compact.contains(term.replaceAll(' ', '')));
      if (hit) {
        return [
          RiskSignal(
            category: category,
            severity: severity,
            confidence: confidence,
            source: 'rule:$id',
            reason: 'Terme sensible détecté (${category.name})',
          ),
        ];
      }
    }
    return const [];
  }
}

/// Règle par expression régulière sur la forme [NormalizedText.forData]
/// (chiffres conservés). Utilisée pour les données personnelles.
class PatternRule extends Rule {
  @override
  final String id;
  @override
  final RiskCategory category;
  @override
  final Severity severity;
  @override
  final Set<MessageDirection> directions;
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
  List<RiskSignal> evaluate(NormalizedText text, MessageDirection direction) {
    if (!directions.contains(direction)) return const [];
    if (!pattern.hasMatch(text.forData)) return const [];
    return [
      RiskSignal(
        category: category,
        severity: severity,
        confidence: confidence,
        source: 'rule:$id',
        reason: reason,
      ),
    ];
  }
}

class RuleEngine {
  final List<Rule> rules;
  final TextNormalizer normalizer;

  const RuleEngine(this.rules, {this.normalizer = const TextNormalizer()});

  List<RiskSignal> evaluate(GuardianMessage message) {
    final text = normalizer.normalize(message.text);
    return [
      for (final rule in rules) ...rule.evaluate(text, message.direction),
    ];
  }

  /// Construit des règles à partir d'une configuration sérialisable
  /// (ex. JSON fourni par l'organisation ou le parent, signé et versionné).
  ///
  /// Format :
  /// ```json
  /// [{"id":"x","type":"terms","category":"threat","severity":"high",
  ///   "terms":["..."],"directions":["incoming"]},
  ///  {"id":"y","type":"pattern","category":"personalData","severity":"medium",
  ///   "pattern":"...","reason":"..."}]
  /// ```
  static List<Rule> fromConfig(List<Map<String, Object?>> config) {
    T byName<T extends Enum>(List<T> values, Object? name) =>
        values.firstWhere((v) => v.name == name,
            orElse: () => throw FormatException('Valeur inconnue : $name'));
    return [
      for (final c in config)
        () {
          final id = c['id'] as String;
          final category = byName(RiskCategory.values, c['category']);
          final severity = byName(Severity.values, c['severity']);
          final dirs = (c['directions'] as List?)
              ?.map((d) => byName(MessageDirection.values, d))
              .toSet();
          switch (c['type']) {
            case 'terms':
              return TermRule(
                id: id,
                category: category,
                severity: severity,
                terms: (c['terms'] as List).cast<String>(),
                directions: dirs,
              );
            case 'pattern':
              return PatternRule(
                id: id,
                category: category,
                severity: severity,
                pattern: RegExp(c['pattern'] as String),
                reason: (c['reason'] as String?) ?? 'Motif détecté',
                directions: dirs,
              );
            default:
              throw FormatException('Type de règle inconnu : ${c['type']}');
          }
        }(),
    ];
  }
}
