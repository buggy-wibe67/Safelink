// SPDX-License-Identifier: Apache-2.0
// SPDX-FileCopyrightText: 2026 SafeLink contributors

/// Fondations de l'espace « adulte de confiance » (structures de données).
///
/// Par conception, il n'existe AUCUNE permission donnant accès aux
/// conversations, aux contacts détaillés, aux fichiers ou aux clés
/// cryptographiques : l'adulte ne reçoit que des alertes minimisées.
library;

import 'dart:math';

/// Permissions accordables. Liste fermée et volontairement limitée.
enum ParentalPermission {
  /// Recevoir des notifications de protection (alertes minimisées).
  receiveAlerts,

  /// Consulter la catégorie et la gravité des alertes.
  viewAlertCategories,

  /// Marquer une alerte comme prise en charge / résolue.
  handleAlerts,

  /// Régler la durée de conservation des alertes (dans les bornes).
  manageRetention,
}

enum AdultRole { primary, alternate }

enum LinkStatus { pending, active, revoked }

class TrustedAdultLink {
  final String id;
  final String childUserId;
  final String adultUserId;
  final AdultRole role;
  final Set<ParentalPermission> permissions;
  final LinkStatus status;
  final DateTime createdAt;
  final DateTime? revokedAt;
  final bool childConfirmed;
  final bool adultConfirmed;

  /// Les appareils des deux comptes ont été vérifiés mutuellement
  /// (signature croisée Matrix), constaté par le client.
  final bool devicesVerified;

  const TrustedAdultLink({
    required this.id,
    required this.childUserId,
    required this.adultUserId,
    required this.role,
    required this.permissions,
    required this.status,
    required this.createdAt,
    this.revokedAt,
    this.childConfirmed = false,
    this.adultConfirmed = false,
    this.devicesVerified = false,
  });

  bool get isActive => status == LinkStatus.active;

  TrustedAdultLink copyWith({
    LinkStatus? status,
    DateTime? revokedAt,
    bool? childConfirmed,
    bool? adultConfirmed,
    bool? devicesVerified,
    Set<ParentalPermission>? permissions,
  }) =>
      TrustedAdultLink(
        id: id,
        childUserId: childUserId,
        adultUserId: adultUserId,
        role: role,
        permissions: permissions ?? this.permissions,
        status: status ?? this.status,
        createdAt: createdAt,
        revokedAt: revokedAt ?? this.revokedAt,
        childConfirmed: childConfirmed ?? this.childConfirmed,
        adultConfirmed: adultConfirmed ?? this.adultConfirmed,
        devicesVerified: devicesVerified ?? this.devicesVerified,
      );
}

class PairingException implements Exception {
  final String message;
  PairingException(this.message);
  @override
  String toString() => 'PairingException: $message';
}

/// Association sécurisée enfant ↔ adulte de confiance (en mémoire, démo).
///
/// Activation seulement si : les deux parties confirment, le code
/// d'appairage correspond (échange en personne ou via un salon chiffré
/// vérifié), et les appareils sont vérifiés (signature croisée).
class PairingService {
  final Random _random;
  final Map<String, TrustedAdultLink> _links = {};
  final Map<String, String> _codes = {};
  int _seq = 0;

  PairingService({Random? random}) : _random = random ?? Random.secure();

  List<TrustedAdultLink> get links => List.unmodifiable(_links.values);

  ({TrustedAdultLink link, String code}) invite({
    required String childUserId,
    required String adultUserId,
    AdultRole role = AdultRole.primary,
    Set<ParentalPermission> permissions = const {
      ParentalPermission.receiveAlerts,
      ParentalPermission.viewAlertCategories,
      ParentalPermission.handleAlerts,
    },
    DateTime? now,
  }) {
    if (childUserId == adultUserId) {
      throw PairingException(
          'Un compte ne peut pas être son propre adulte de confiance');
    }
    final id = 'link-${++_seq}';
    final code = List.generate(6, (_) => _random.nextInt(10)).join();
    final link = TrustedAdultLink(
      id: id,
      childUserId: childUserId,
      adultUserId: adultUserId,
      role: role,
      permissions: permissions,
      status: LinkStatus.pending,
      createdAt: now ?? DateTime.now(),
    );
    _links[id] = link;
    _codes[id] = code;
    return (link: link, code: code);
  }

  TrustedAdultLink confirm(String linkId,
      {required String byUserId, required String code}) {
    final l = _require(linkId);
    if (l.status != LinkStatus.pending) {
      throw PairingException('Association non en attente');
    }
    if (_codes[linkId] != code) throw PairingException('Code incorrect');
    final updated = byUserId == l.childUserId
        ? l.copyWith(childConfirmed: true)
        : byUserId == l.adultUserId
            ? l.copyWith(adultConfirmed: true)
            : throw PairingException('Utilisateur étranger à l\'association');
    return _links[linkId] = _maybeActivate(updated);
  }

  TrustedAdultLink markDevicesVerified(String linkId) => _links[linkId] =
      _maybeActivate(_require(linkId).copyWith(devicesVerified: true));

  /// Révocation immédiate, par l'enfant ou par l'adulte.
  TrustedAdultLink revoke(String linkId,
      {required String byUserId, DateTime? now}) {
    final l = _require(linkId);
    if (byUserId != l.childUserId && byUserId != l.adultUserId) {
      throw PairingException(
          'Seuls les membres de l\'association peuvent la révoquer');
    }
    _codes.remove(linkId);
    return _links[linkId] = l.copyWith(
        status: LinkStatus.revoked, revokedAt: now ?? DateTime.now());
  }

  TrustedAdultLink _maybeActivate(TrustedAdultLink l) =>
      l.status == LinkStatus.pending &&
              l.childConfirmed &&
              l.adultConfirmed &&
              l.devicesVerified
          ? l.copyWith(status: LinkStatus.active)
          : l;

  TrustedAdultLink _require(String id) =>
      _links[id] ?? (throw PairingException('Association inconnue'));
}

/// Bornes de conservation des alertes.
class RetentionPolicy {
  static const Duration minimum = Duration(days: 1);
  static const Duration maximum = Duration(days: 90);
  final Duration alertRetention;

  RetentionPolicy([Duration alertRetention = const Duration(days: 30)])
      : alertRetention = alertRetention < minimum
            ? minimum
            : alertRetention > maximum
                ? maximum
                : alertRetention;
}
