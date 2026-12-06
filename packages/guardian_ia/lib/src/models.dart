/// Modèles de données du moteur Guardian IA.
///
/// Ces types ne dépendent d'aucun SDK Matrix : le client (fork FluffyChat)
/// convertit ses événements déchiffrés en [GuardianMessage] *sur l'appareil*.
library;

/// Sens du message par rapport à l'utilisateur protégé.
enum MessageDirection { incoming, outgoing }

/// Catégories de risque détectées.
enum RiskCategory {
  harassment, // harcèlement, insultes
  threat, // menaces de violence
  selfHarm, // détresse, automutilation
  sexualContent, // contenu sexuel
  grooming, // manipulation / mise en confiance d'un mineur
  personalData, // partage de données personnelles
  scam, // arnaque, hameçonnage
}

/// Gravité d'un signal, ordonnée.
enum Severity { low, medium, high, critical }

extension SeverityOrder on Severity {
  bool operator >=(Severity other) => index >= other.index;
  static Severity max(Severity a, Severity b) => a.index >= b.index ? a : b;
}

/// Message soumis à l'analyse. Le texte est déjà déchiffré localement ;
/// il n'est jamais persisté ni transmis par le moteur.
class GuardianMessage {
  final String text;
  final MessageDirection direction;

  /// Identifiant opaque de la conversation (ex. hachage du room id), utile
  /// pour une politique contextuelle. Optionnel.
  final String? conversationKey;

  const GuardianMessage({
    required this.text,
    required this.direction,
    this.conversationKey,
  });
}

/// Un signal de risque produit par une règle ou par le LLM local.
class RiskSignal {
  final RiskCategory category;
  final Severity severity;

  /// Confiance entre 0 et 1.
  final double confidence;

  /// Origine : identifiant de règle (`rule:…`) ou `llm:<modèle>`.
  final String source;

  /// Explication courte, sans recopier le message.
  final String reason;

  const RiskSignal({
    required this.category,
    required this.severity,
    required this.confidence,
    required this.source,
    required this.reason,
  });

  @override
  String toString() =>
      'RiskSignal($category, $severity, ${confidence.toStringAsFixed(2)}, $source)';
}

/// Action recommandée au client.
enum GuardianAction {
  /// Rien à signaler.
  allow,

  /// Afficher un avertissement discret.
  warn,

  /// Message sortant : demander confirmation avant envoi.
  /// Message entrant : masquer derrière un écran « afficher quand même ».
  confirmOrHide,

  /// Bloquer localement et proposer de l'aide / de signaler.
  block,
}

/// Verdict final du moteur.
class GuardianVerdict {
  final GuardianAction action;
  final Severity? maxSeverity;
  final List<RiskSignal> signals;

  /// Indique que l'analyse LLM a échoué ou était indisponible et que seul
  /// le moteur de règles a été utilisé.
  final bool degraded;

  const GuardianVerdict({
    required this.action,
    required this.signals,
    this.maxSeverity,
    this.degraded = false,
  });

  Set<RiskCategory> get categories => {for (final s in signals) s.category};

  @override
  String toString() =>
      'GuardianVerdict($action, max=$maxSeverity, degraded=$degraded, $signals)';
}
