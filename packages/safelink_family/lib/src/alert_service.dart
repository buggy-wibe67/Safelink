// SPDX-License-Identifier: Apache-2.0
// SPDX-FileCopyrightText: 2026 SafeLink contributors

/// Service d'alertes sécurisé, indépendant de Matrix.
///
/// Le transport est injectable : en démonstration, un transport en mémoire ;
/// dans le client, un salon Matrix chiffré dédié (réutilisation du
/// chiffrement et de l'authentification Matrix éprouvés, pas de nouveau
/// protocole). Le contenu transmis est EXCLUSIVEMENT une `MinimalAlert`
/// produite par `GuardianPrivacyFilter`.
///
/// Version expérimentale : `simulationOnly` est vrai ; aucune alerte ne
/// part vers un compte qui n'est pas un compte de démonstration.
library;

import 'package:guardian_ia/guardian_ia.dart';

import 'association.dart';
import 'notifications.dart';
import 'roles.dart';

enum AlertLifecycle {
  created,
  pendingReview,
  delivered,
  acknowledged,
  inProgress,
  resolved,
  disputed,
  expired,
  deleted,
}

/// Transitions autorisées du cycle de vie.
const Map<AlertLifecycle, Set<AlertLifecycle>> allowedTransitions = {
  AlertLifecycle.created: {
    AlertLifecycle.pendingReview,
    AlertLifecycle.delivered,
    AlertLifecycle.deleted,
    AlertLifecycle.expired,
  },
  AlertLifecycle.pendingReview: {
    AlertLifecycle.delivered,
    AlertLifecycle.deleted,
    AlertLifecycle.expired,
  },
  AlertLifecycle.delivered: {
    AlertLifecycle.acknowledged,
    AlertLifecycle.disputed,
    AlertLifecycle.expired,
    AlertLifecycle.deleted,
  },
  AlertLifecycle.acknowledged: {
    AlertLifecycle.inProgress,
    AlertLifecycle.resolved,
    AlertLifecycle.disputed,
    AlertLifecycle.expired,
    AlertLifecycle.deleted,
  },
  AlertLifecycle.inProgress: {
    AlertLifecycle.resolved,
    AlertLifecycle.disputed,
    AlertLifecycle.expired,
    AlertLifecycle.deleted,
  },
  AlertLifecycle.resolved: {AlertLifecycle.expired, AlertLifecycle.deleted},
  AlertLifecycle.disputed: {
    AlertLifecycle.resolved,
    AlertLifecycle.expired,
    AlertLifecycle.deleted,
  },
  AlertLifecycle.expired: {AlertLifecycle.deleted},
  AlertLifecycle.deleted: {},
};

class AlertRecord {
  final MinimalAlert alert;
  final String minorId;
  final String recipientAssociationId;
  final String recipientId;
  AlertLifecycle status;
  int occurrences;
  DateTime lastSeen;

  AlertRecord({
    required this.alert,
    required this.minorId,
    required this.recipientAssociationId,
    required this.recipientId,
    required this.status,
    required this.lastSeen,
    this.occurrences = 1,
  });

  /// Vue adulte : alerte minimisée + statut, sans identifiant du mineur
  /// au-delà de l'association.
  Map<String, Object?> toAdultView() => {
        ...alert.toJson(),
        'status': status.name,
        'occurrences': occurrences,
        'associationId': recipientAssociationId,
      };
}

/// Enveloppe transportée (chiffrée par le transport).
class AlertEnvelope {
  final String recipientId;
  final Map<String, Object?> payload;
  const AlertEnvelope(this.recipientId, this.payload);
}

abstract interface class AlertTransport {
  /// `true` si le transport chiffre de bout en bout.
  bool get endToEndEncrypted;
  Future<void> send(AlertEnvelope envelope);
}

class InMemoryAlertTransport implements AlertTransport {
  final List<AlertEnvelope> sent = [];
  @override
  bool get endToEndEncrypted => true;
  @override
  Future<void> send(AlertEnvelope envelope) async => sent.add(envelope);
}

class AlertServiceError implements Exception {
  final String code;
  const AlertServiceError(this.code);
  @override
  String toString() => 'AlertServiceError($code)';
}

class AlertService {
  final FamilyRegistry registry;
  final AlertTransport transport;
  final NotificationHub notifications;
  final DateTime Function() _now;
  final bool simulationOnly;
  final bool Function(String userId) isDemoAccount;

  /// Limitation du volume : alertes par mineur et par 24 h.
  final int maxAlertsPerDay;

  /// Fenêtre de déduplication.
  final Duration dedupWindow;

  final Map<String, AlertRecord> _records = {};
  final Set<String> _deleted = {};
  int _seq = 0;

  AlertService({
    required this.registry,
    required this.transport,
    required this.notifications,
    DateTime Function()? now,
    this.simulationOnly = true,
    bool Function(String userId)? isDemoAccount,
    this.maxAlertsPerDay = 5,
    this.dedupWindow = const Duration(hours: 6),
  })  : _now = now ?? DateTime.now,
        isDemoAccount = isDemoAccount ??
            ((id) =>
                id.endsWith(':safelink.localhost') ||
                id.endsWith(':localhost'));

  /// Propose une alerte à partir d'une décision Guardian. Retourne la liste
  /// des enregistrements créés (un par destinataire autorisé), ou une
  /// liste vide si aucune alerte n'est justifiée ou possible.
  Future<List<AlertRecord>> raise({
    required String minorId,
    required GuardianDecision decision,
    String? senderAdultId,
    Duration retention = const Duration(days: 30),
  }) async {
    if (decision.action != ProtectiveAction.trustedAdultAlert) return const [];
    if (simulationOnly && !isDemoAccount(minorId)) {
      throw const AlertServiceError('simulation_only');
    }
    final adults = registry
        .activeAdultsOf(minorId)
        // L'adulte potentiellement impliqué n'est jamais destinataire.
        .where((a) => a.adultId != senderAdultId)
        .toList();
    if (adults.isEmpty) return const [];
    final recipient = adults.first;
    final now = _now();

    // Déduplication.
    final mainCat =
        GuardianPrivacyFilter.buildAlert(decision, id: 'x').categories;
    for (final r in _records.values) {
      if (r.minorId == minorId &&
          r.recipientAssociationId == recipient.id &&
          r.status != AlertLifecycle.deleted &&
          r.alert.severity == decision.severity &&
          _sameList(r.alert.categories, mainCat) &&
          now.difference(r.lastSeen) < dedupWindow) {
        r.occurrences++;
        r.lastSeen = now;
        return [r];
      }
    }

    // Limitation du volume : au-delà, l'alerte attend une revue.
    final today = _records.values
        .where((r) =>
            r.minorId == minorId &&
            now.difference(r.alert.createdAtHour) < const Duration(hours: 24))
        .length;
    final alert = GuardianPrivacyFilter.buildAlert(decision,
        id: 'alert-${++_seq}', now: now, retention: retention);
    final record = AlertRecord(
      alert: alert,
      minorId: minorId,
      recipientAssociationId: recipient.id,
      recipientId: recipient.adultId,
      status: AlertLifecycle.created,
      lastSeen: now,
    );
    _records[alert.id] = record;
    if (today >= maxAlertsPerDay) {
      _transition(record, AlertLifecycle.pendingReview);
      return [record];
    }
    final payload = alert.toJson();
    if (GuardianPrivacyFilter.findLeaks(payload).isNotEmpty) {
      _transition(record, AlertLifecycle.deleted);
      throw const AlertServiceError('privacy_filter_rejected');
    }
    if (!transport.endToEndEncrypted) {
      throw const AlertServiceError('transport_not_encrypted');
    }
    try {
      await transport.send(AlertEnvelope(recipient.adultId, payload));
      _transition(record, AlertLifecycle.delivered);
      await notifications.notify(
          recipient.adultId, NotificationKind.protection);
    } catch (e) {
      // L'alerte reste CREATED et pourra être renvoyée.
    }
    return [record];
  }

  bool _sameList(List a, List b) =>
      a.length == b.length &&
      [for (var i = 0; i < a.length; i++) a[i] == b[i]].every((x) => x);

  void _transition(AlertRecord r, AlertLifecycle to) {
    if (!(allowedTransitions[r.status]?.contains(to) ?? false)) {
      throw AlertServiceError('transition_${r.status.name}_${to.name}');
    }
    r.status = to;
  }

  AlertRecord _get(String id) {
    if (_deleted.contains(id)) throw const AlertServiceError('deleted');
    return _records[id] ?? (throw const AlertServiceError('unknown'));
  }

  /// Alertes visibles par un adulte : seulement celles qui lui sont
  /// adressées, via une association active.
  List<Map<String, Object?>> alertsFor(Account adult) {
    require(adult, Permission.viewAddressedAlerts);
    _expire();
    return [
      for (final r in _records.values)
        if (r.recipientId == adult.userId &&
            r.status != AlertLifecycle.deleted &&
            (registry.association(r.recipientAssociationId)?.isActive ?? false))
          r.toAdultView(),
    ];
  }

  /// Alertes concernant l'utilisateur protégé (transparence).
  List<Map<String, Object?>> alertsAbout(Account minor) {
    require(minor, Permission.viewOwnAlerts);
    _expire();
    return [
      for (final r in _records.values)
        if (r.minorId == minor.userId && r.status != AlertLifecycle.deleted)
          {...r.alert.toJson(), 'status': r.status.name},
    ];
  }

  void updateStatus(String alertId, AlertLifecycle to, {required Account by}) {
    final r = _get(alertId);
    if (to == AlertLifecycle.disputed) {
      require(by, Permission.disputeOwnAlert);
      if (by.userId != r.minorId) {
        throw const AuthorizationError('Pas votre alerte');
      }
    } else {
      require(by, Permission.handleAddressedAlerts);
      if (by.userId != r.recipientId ||
          !(registry.association(r.recipientAssociationId)?.isActive ??
              false)) {
        throw const AuthorizationError('Alerte non adressée à ce compte');
      }
    }
    _transition(r, to);
  }

  /// Suppression définitive : l'alerte n'est plus récupérable.
  void delete(String alertId, {required Account by}) {
    final r = _get(alertId);
    if (by.userId != r.minorId && by.userId != r.recipientId) {
      throw const AuthorizationError('Suppression non autorisée');
    }
    _transition(r, AlertLifecycle.deleted);
    _records.remove(alertId);
    _deleted.add(alertId);
  }

  /// Révocation d'une association : ses alertes sont supprimées.
  int purgeAssociation(String associationId) {
    final ids = [
      for (final r in _records.values)
        if (r.recipientAssociationId == associationId) r.alert.id,
    ];
    for (final id in ids) {
      _records.remove(id);
      _deleted.add(id);
    }
    return ids.length;
  }

  void _expire() {
    final now = _now();
    for (final r in _records.values) {
      if (now.isAfter(r.alert.expiresAt) &&
          r.status != AlertLifecycle.expired &&
          r.status != AlertLifecycle.deleted) {
        r.status = AlertLifecycle.expired;
      }
    }
    _records.removeWhere((id, r) {
      final gone = r.status == AlertLifecycle.expired &&
          now.isAfter(r.alert.expiresAt.add(const Duration(days: 1)));
      if (gone) _deleted.add(id);
      return gone;
    });
  }

  /// Compteurs agrégés pour l'administration technique (aucun identifiant).
  Map<String, int> aggregateCounts() {
    _expire();
    final m = <String, int>{};
    for (final r in _records.values) {
      m[r.status.name] = (m[r.status.name] ?? 0) + 1;
    }
    return m;
  }
}
