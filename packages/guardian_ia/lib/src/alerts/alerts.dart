// SPDX-License-Identifier: Apache-2.0
// SPDX-FileCopyrightText: 2026 SafeLink contributors

/// Génération d'alertes minimisées.
///
/// Une alerte ne contient JAMAIS : le texte, l'expéditeur, le salon, un
/// extrait, une pièce jointe ou une clé. Seulement : catégorie, gravité,
/// heure arrondie, statut et un conseil d'aide générique.
///
/// v0.2 : aucune alerte réelle. Le générateur refuse hors mode démonstration
/// et seul un stockage en mémoire de démonstration existe.
library;

import '../models.dart';
import '../parental/trusted_adult.dart';
import '../privacy/privacy_settings.dart';

enum AlertStatus { pending, acknowledged, inProgress, resolved, contested }

class GuardianAlert {
  final String id;
  final RiskCategory category;
  final Severity severity;

  /// Heure arrondie à l'heure (limite la corrélation).
  final DateTime createdAtHour;
  final String recipientLinkId;
  final AlertStatus status;
  final String? contestReason;

  const GuardianAlert({
    required this.id,
    required this.category,
    required this.severity,
    required this.createdAtHour,
    required this.recipientLinkId,
    this.status = AlertStatus.pending,
    this.contestReason,
  });

  GuardianAlert copyWith({AlertStatus? status, String? contestReason}) =>
      GuardianAlert(
        id: id,
        category: category,
        severity: severity,
        createdAtHour: createdAtHour,
        recipientLinkId: recipientLinkId,
        status: status ?? this.status,
        contestReason: contestReason ?? this.contestReason,
      );

  /// Conseil générique pour l'adulte, sans aucune donnée du message.
  String get guidance => guidanceFor(category);

  static String guidanceFor(RiskCategory c) => switch (c) {
        RiskCategory.selfHarm =>
          'Prenez des nouvelles avec bienveillance. En cas d\'urgence : 3114 (prévention du suicide) ou 112.',
        RiskCategory.grooming =>
          'Un contact pourrait chercher à manipuler. Parlez-en sans reproche ; signalement possible sur internet-signalement.gouv.fr ou au 119.',
        RiskCategory.blackmail =>
          'Possible chantage. Ne pas payer, conserver les preuves, contacter le 3018.',
        RiskCategory.threat =>
          'Menace possible. Assurez-vous que la personne est en sécurité ; en cas de danger, 17 ou 112.',
        RiskCategory.harassment =>
          'Possible harcèlement répété. Écoute et soutien ; le 3018 accompagne les victimes.',
        _ => 'Proposez une discussion bienveillante.',
      };

  /// Sérialisation : la liste des clés est le contrat de minimisation.
  Map<String, Object?> toJson() => {
        'id': id,
        'category': category.name,
        'severity': severity.name,
        'createdAtHour': createdAtHour.toUtc().toIso8601String(),
        'recipientLinkId': recipientLinkId,
        'status': status.name,
        if (contestReason != null) 'contestReason': contestReason,
      };
}

class AlertDecision {
  final GuardianAlert? alert;
  final String reason;
  const AlertDecision(this.alert, this.reason);
  bool get created => alert != null;
}

class AlertGenerator {
  int _seq = 0;

  /// Décide localement si une alerte minimisée peut être créée.
  ///
  /// [senderKey] : clé opaque de l'expéditeur du message analysé ;
  /// [adultKeys] : clé opaque de chaque adulte lié (par id d'association),
  /// pour exclure un adulte potentiellement impliqué.
  AlertDecision generate(
    GuardianVerdict verdict, {
    required PrivacySettings settings,
    required List<TrustedAdultLink> links,
    String? senderKey,
    Map<String, String> adultKeys = const {},
    bool userConsented = false,
    DateTime? now,
  }) {
    if (!settings.demoMode) {
      return const AlertDecision(null,
          'Phase expérimentale : aucune alerte réelle hors démonstration');
    }
    if (!settings.allowTrustedAdultAlerts) {
      return const AlertDecision(
          null, 'Alertes désactivées par l\'utilisateur');
    }
    if (!verdict.escalationCandidate || verdict.signals.isEmpty) {
      return const AlertDecision(null, 'Pas de motif d\'alerte');
    }
    final top = verdict.signals.reduce((a, b) =>
        b.severity.index > a.severity.index ||
                (b.severity == a.severity && b.confidence > a.confidence)
            ? b
            : a);
    if (settings.requireConsentFor.contains(top.category) && !userConsented) {
      return const AlertDecision(
          null, 'Consentement de l\'utilisateur requis pour cette catégorie');
    }

    final candidates = links
        .where((l) =>
            l.isActive &&
            l.permissions.contains(ParentalPermission.receiveAlerts))
        .where((l) => senderKey == null || adultKeys[l.id] != senderKey)
        .toList()
      ..sort((a, b) => a.role.index.compareTo(b.role.index));
    final implicated =
        senderKey != null && links.any((l) => adultKeys[l.id] == senderKey);

    if (candidates.isEmpty) {
      return AlertDecision(
          null,
          implicated
              ? 'Adulte lié potentiellement impliqué et aucun adulte alternatif : aide directe proposée'
              : 'Aucun adulte de confiance actif');
    }
    final t = now ?? DateTime.now();
    final alert = GuardianAlert(
      id: 'alert-${++_seq}',
      category: top.category,
      severity: top.severity,
      createdAtHour: DateTime.utc(t.year, t.month, t.day, t.hour),
      recipientLinkId: candidates.first.id,
    );
    return AlertDecision(
        alert,
        implicated
            ? 'Routée vers l\'adulte alternatif (adulte principal potentiellement impliqué)'
            : 'Alerte minimisée créée (démonstration)');
  }
}

/// Stockage des alertes de DÉMONSTRATION, en mémoire uniquement.
class DemoAlertStore {
  final Map<String, GuardianAlert> _alerts = {};

  void add(GuardianAlert a) => _alerts[a.id] = a;

  List<GuardianAlert> visibleTo(TrustedAdultLink link) => link.isActive &&
          link.permissions.contains(ParentalPermission.viewAlertCategories)
      ? _alerts.values.where((a) => a.recipientLinkId == link.id).toList()
      : const [];

  List<GuardianAlert> get all => List.unmodifiable(_alerts.values);

  GuardianAlert update(String id, AlertStatus status, {TrustedAdultLink? by}) {
    final a = _alerts[id] ?? (throw StateError('Alerte inconnue'));
    if (by != null &&
        (!by.isActive ||
            by.id != a.recipientLinkId ||
            !by.permissions.contains(ParentalPermission.handleAlerts))) {
      throw StateError('Non autorisé');
    }
    return _alerts[id] = a.copyWith(status: status);
  }

  /// L'utilisateur protégé peut contester une alerte.
  GuardianAlert contest(String id, String reason) {
    final a = _alerts[id] ?? (throw StateError('Alerte inconnue'));
    return _alerts[id] =
        a.copyWith(status: AlertStatus.contested, contestReason: reason);
  }

  /// Supprime les alertes au-delà de la durée de conservation.
  int purge(RetentionPolicy policy, {DateTime? now}) {
    final limit =
        (now ?? DateTime.now()).toUtc().subtract(policy.alertRetention);
    final before = _alerts.length;
    _alerts.removeWhere((_, a) => a.createdAtHour.isBefore(limit));
    return before - _alerts.length;
  }

  /// Révocation d'une association : ses alertes sont effacées.
  int removeForLink(String linkId) {
    final before = _alerts.length;
    _alerts.removeWhere((_, a) => a.recipientLinkId == linkId);
    return before - _alerts.length;
  }
}
