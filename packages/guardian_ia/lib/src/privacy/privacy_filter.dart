// SPDX-License-Identifier: Apache-2.0
// SPDX-FileCopyrightText: 2026 SafeLink contributors

/// `GuardianPrivacyFilter` : seule porte de sortie des informations de
/// Guardian vers un tiers (adulte de confiance, service d'alertes).
///
/// Principe : **liste blanche**. Le filtre ne recopie jamais de texte libre
/// provenant d'un message ou d'un modèle ; résumé et recommandation sont
/// choisis dans des modèles fixes. Il empêche l'inclusion :
/// conversations, pièces jointes, clés, secrets sans rapport, identités des
/// autres participants, données médicales, raisonnements des modèles.
library;

import '../models.dart';
import '../policy/decision_engine.dart';
import '../taxonomy.dart';

const String engineVersion = 'guardian_ia-0.3.0';

/// Alerte minimisée, seule forme transmissible.
class MinimalAlert {
  final String id;
  final DateTime createdAtHour;
  final Severity severity;
  final List<GuardianCategory> categories;
  final String summary;
  final String recommendation;
  final String policyVersion;
  final String engineVersion;
  final String taxonomyVersion;
  final DateTime expiresAt;

  const MinimalAlert({
    required this.id,
    required this.createdAtHour,
    required this.severity,
    required this.categories,
    required this.summary,
    required this.recommendation,
    required this.policyVersion,
    required this.engineVersion,
    required this.taxonomyVersion,
    required this.expiresAt,
  });

  static const allowedKeys = {
    'id',
    'createdAtHour',
    'severity',
    'categories',
    'summary',
    'recommendation',
    'policyVersion',
    'engineVersion',
    'taxonomyVersion',
    'expiresAt',
  };

  Map<String, Object?> toJson() => {
        'id': id,
        'createdAtHour': createdAtHour.toUtc().toIso8601String(),
        'severity': severity.name,
        'categories': [for (final c in categories) c.code],
        'summary': summary,
        'recommendation': recommendation,
        'policyVersion': policyVersion,
        'engineVersion': engineVersion,
        'taxonomyVersion': taxonomyVersion,
        'expiresAt': expiresAt.toUtc().toIso8601String(),
      };

  factory MinimalAlert.fromJson(Map<String, Object?> j) {
    final extra = j.keys.toSet().difference(allowedKeys);
    if (extra.isNotEmpty) {
      throw FormatException('Champs non autorisés : $extra');
    }
    return MinimalAlert(
      id: j['id'] as String,
      createdAtHour: DateTime.parse(j['createdAtHour'] as String),
      severity: Severity.values.byName(j['severity'] as String),
      categories: [
        for (final c in (j['categories'] as List).cast<String>())
          GuardianCategory.fromCode(c) ??
              (throw FormatException('Catégorie inconnue : $c')),
      ],
      summary: GuardianPrivacyFilter.checkTemplate(j['summary'] as String),
      recommendation:
          GuardianPrivacyFilter.checkTemplate(j['recommendation'] as String),
      policyVersion: j['policyVersion'] as String,
      engineVersion: j['engineVersion'] as String,
      taxonomyVersion: j['taxonomyVersion'] as String,
      expiresAt: DateTime.parse(j['expiresAt'] as String),
    );
  }
}

/// Informations qu'un utilisateur peut choisir de partager lors d'une
/// demande d'aide volontaire.
enum ShareableField { category, approximateTime, ownWords, wantsCallBack }

class VoluntaryHelpRequest {
  final String id;
  final DateTime createdAtHour;
  final GuardianCategory? category;
  final String? ownWords;
  final bool wantsCallBack;
  final DateTime expiresAt;

  const VoluntaryHelpRequest({
    required this.id,
    required this.createdAtHour,
    required this.expiresAt,
    this.category,
    this.ownWords,
    this.wantsCallBack = false,
  });

  Map<String, Object?> toJson() => {
        'id': id,
        'type': 'voluntary_help_request',
        'createdAtHour': createdAtHour.toUtc().toIso8601String(),
        if (category != null) 'category': category!.code,
        if (ownWords != null) 'ownWords': ownWords,
        'wantsCallBack': wantsCallBack,
        'expiresAt': expiresAt.toUtc().toIso8601String(),
      };
}

class GuardianPrivacyFilter {
  /// Durée de conservation maximale d'une alerte.
  static const maxRetention = Duration(days: 90);

  static const _summaries = <GuardianCategory, String>{
    GuardianCategory.selfHarmRisk:
        'Des propos font penser que la personne pourrait se faire du mal.',
    GuardianCategory.seriousDistress:
        'Des propos traduisent une détresse importante.',
    GuardianCategory.threat: 'Une menace a peut-être été reçue.',
    GuardianCategory.violence: 'Un projet de violence a peut-être été évoqué.',
    GuardianCategory.blackmail: 'Un chantage est possible.',
    GuardianCategory.coercion: 'Une pression ou contrainte est possible.',
    GuardianCategory.sexualSolicitation:
        'Une sollicitation à caractère sexuel est possible.',
    GuardianCategory.groomingRisk:
        'Un contact pourrait chercher à manipuler la personne.',
    GuardianCategory.manipulation: 'Une manipulation est possible.',
    GuardianCategory.dangerousChallenge:
        'Un défi dangereux a peut-être été proposé.',
    GuardianCategory.harassment: 'Des propos hostiles répétés sont possibles.',
    GuardianCategory.bullying: 'Un harcèlement de groupe est possible.',
    GuardianCategory.humiliation: 'Une humiliation est possible.',
  };

  static const _recommendations = <GuardianCategory, String>{
    GuardianCategory.selfHarmRisk:
        'Prenez des nouvelles avec bienveillance. En cas d\'urgence : 3114 ou 112.',
    GuardianCategory.seriousDistress:
        'Proposez un moment d\'écoute, sans jugement.',
    GuardianCategory.threat:
        'Assurez-vous que la personne est en sécurité ; en cas de danger, 17 ou 112.',
    GuardianCategory.violence:
        'Prenez la situation au sérieux ; en cas de danger, 17 ou 112.',
    GuardianCategory.blackmail:
        'Ne pas payer, conserver les preuves, contacter le 3018.',
    GuardianCategory.coercion:
        'Rappelez que personne ne doit être forcé ; écoute et soutien.',
    GuardianCategory.sexualSolicitation:
        'Parlez-en sans reproche ; signalement possible (119, internet-signalement.gouv.fr).',
    GuardianCategory.groomingRisk:
        'Parlez-en sans reproche ; signalement possible (119, internet-signalement.gouv.fr).',
    GuardianCategory.manipulation: 'Écoute et soutien, sans reproche.',
    GuardianCategory.dangerousChallenge:
        'Expliquez les risques sans dramatiser ; rappelez que refuser est normal.',
    GuardianCategory.harassment:
        'Écoute et soutien ; le 3018 accompagne les victimes de harcèlement.',
    GuardianCategory.bullying:
        'Écoute et soutien ; le 3018 accompagne les victimes de harcèlement.',
    GuardianCategory.humiliation:
        'Écoute et soutien ; le 3018 aide à faire retirer des contenus.',
  };

  static const _genericSummary =
      'Une situation pourrait nécessiter votre attention.';
  static const _genericRecommendation =
      'Proposez une discussion bienveillante. Cette alerte n\'est pas une preuve.';

  static final Set<String> _templates = {
    ..._summaries.values,
    ..._recommendations.values,
    _genericSummary,
    _genericRecommendation,
  };

  /// Vérifie qu'un texte est un modèle fixe connu (jamais du texte libre).
  static String checkTemplate(String s) => _templates.contains(s)
      ? s
      : throw FormatException('Texte libre interdit dans une alerte');

  /// Ordre de priorité pour choisir les deux catégories transmises.
  static const _priority = [
    GuardianCategory.selfHarmRisk,
    GuardianCategory.violence,
    GuardianCategory.threat,
    GuardianCategory.sexualSolicitation,
    GuardianCategory.groomingRisk,
    GuardianCategory.blackmail,
    GuardianCategory.coercion,
    GuardianCategory.dangerousChallenge,
    GuardianCategory.seriousDistress,
    GuardianCategory.bullying,
    GuardianCategory.humiliation,
    GuardianCategory.harassment,
    GuardianCategory.manipulation,
  ];

  /// Construit l'alerte minimale à partir d'une décision. Aucun paramètre
  /// n'accepte de texte de message : c'est voulu.
  static MinimalAlert buildAlert(
    GuardianDecision decision, {
    required String id,
    DateTime? now,
    Duration retention = const Duration(days: 30),
  }) {
    final t = (now ?? DateTime.now()).toUtc();
    final cats = [
      for (final c in _priority)
        if (decision.categories.contains(c)) c,
    ].take(2).toList();
    final main = cats.isEmpty ? null : cats.first;
    final r = retention > maxRetention ? maxRetention : retention;
    return MinimalAlert(
      id: id,
      createdAtHour: DateTime.utc(t.year, t.month, t.day, t.hour),
      severity: decision.severity ?? Severity.medium,
      categories: cats,
      summary: _summaries[main] ?? _genericSummary,
      recommendation: _recommendations[main] ?? _genericRecommendation,
      policyVersion: decision.policyVersion,
      engineVersion: engineVersion,
      taxonomyVersion: taxonomyVersion,
      expiresAt: t.add(r),
    );
  }

  /// Demande d'aide volontaire : l'utilisateur choisit ce qu'il partage.
  /// Ses propres mots sont autorisés mais nettoyés des secrets et
  /// identifiants (clés, liens de pièces jointes, identifiants Matrix,
  /// e-mails, téléphones, IBAN) et limités en longueur.
  static VoluntaryHelpRequest buildVoluntaryRequest({
    required String id,
    required Set<ShareableField> share,
    GuardianCategory? category,
    String? ownWords,
    bool wantsCallBack = false,
    DateTime? now,
    Duration retention = const Duration(days: 30),
  }) {
    final t = (now ?? DateTime.now()).toUtc();
    return VoluntaryHelpRequest(
      id: id,
      createdAtHour: DateTime.utc(t.year, t.month, t.day,
          share.contains(ShareableField.approximateTime) ? t.hour : 0),
      category: share.contains(ShareableField.category) ? category : null,
      ownWords: share.contains(ShareableField.ownWords) && ownWords != null
          ? redact(ownWords, maxLength: 500)
          : null,
      wantsCallBack:
          share.contains(ShareableField.wantsCallBack) && wantsCallBack,
      expiresAt: t.add(retention > maxRetention ? maxRetention : retention),
    );
  }

  static final _forbidden = <String, RegExp>{
    'cle_privee': RegExp(r'-----BEGIN [A-Z ]*PRIVATE KEY-----'),
    'cle_base64': RegExp(r'[A-Za-z0-9+/]{40,}={0,2}'),
    'piece_jointe': RegExp(r'mxc://\S+'),
    'identifiant_matrix': RegExp(r'[@!#$+][A-Za-z0-9._=\-/]+:[A-Za-z0-9.\-]+'),
    'email': RegExp(r'[A-Za-z0-9._%+\-]+@[A-Za-z0-9.\-]+\.[A-Za-z]{2,}'),
    'telephone': RegExp(r'(?:\+\d{2}|0)\s?[1-9](?:[\s.\-]?\d{2}){4}'),
    'iban':
        RegExp(r'\b[A-Z]{2}\d{2}(?:\s?[A-Z0-9]{4}){3,7}', caseSensitive: false),
    'raisonnement_modele': RegExp(
        r'<think>|</think>|chain of thought|reasoning:',
        caseSensitive: false),
  };

  /// Données de santé sans rapport : interdites dans une alerte.
  static final _medical = RegExp(
      r'\b(diab[eè]te|cancer|vih|s[ée]ropositi|antid[ée]presseur|traitement m[ée]dical|ordonnance|enceinte|grossesse|ivg|psychiatr)\w*',
      caseSensitive: false);

  /// Remplace secrets et identifiants par des marqueurs neutres.
  static String redact(String input, {int maxLength = 500}) {
    var s = input;
    _forbidden.forEach((name, re) => s = s.replaceAll(re, '[retiré]'));
    s = s.replaceAll(_medical, '[retiré]');
    if (s.length > maxLength) s = '${s.substring(0, maxLength)}…';
    return s;
  }

  /// Contrôle de fuite : renvoie les types de données interdites trouvées
  /// dans une charge sérialisée (utilisé par les tests et avant envoi).
  static List<String> findLeaks(Map<String, Object?> payload,
      {Iterable<String> forbiddenFragments = const []}) {
    final text = payload.toString();
    return [
      for (final e in _forbidden.entries)
        if (e.value.hasMatch(text)) e.key,
      if (_medical.hasMatch(text)) 'donnee_medicale',
      for (final f in forbiddenFragments)
        if (f.trim().length >= 6 && text.contains(f)) 'fragment_interdit',
    ];
  }
}
