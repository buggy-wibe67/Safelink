// SPDX-License-Identifier: Apache-2.0
// SPDX-FileCopyrightText: 2026 SafeLink contributors

/// Association familiale sécurisée.
///
/// * Invitation temporaire (15 min par défaut) créée par l'utilisateur
///   protégé ou un adulte, avec code à usage unique (stocké haché) et
///   charge utile de QR code.
/// * Confirmation explicite des DEUX parties ; identité vérifiée exigée
///   (signature croisée Matrix) contre l'usurpation.
/// * Vérification des rôles, limitation des tentatives (verrouillage),
///   limitation du nombre d'invitations.
/// * Plusieurs adultes de confiance possibles ; révocation par chacune des
///   parties ; association toujours visible par l'utilisateur protégé
///   (il n'existe pas d'association cachée).
/// * Historique technique : types d'événements et dates, sans contenu.
library;

import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';

import 'roles.dart';

enum AdultKind { legalGuardian, trustedAdult }

enum AssociationStatus { pending, active, revoked }

enum InvitationStatus { pending, used, expired, locked, revoked }

class FamilyError implements Exception {
  final String code;
  final String message;
  const FamilyError(this.code, this.message);
  @override
  String toString() => 'FamilyError($code): $message';
}

class AuditEntry {
  final DateTime at;
  final String event;
  final String subjectId;
  const AuditEntry(this.at, this.event, this.subjectId);
  Map<String, Object?> toJson() =>
      {'at': at.toUtc().toIso8601String(), 'event': event, 'id': subjectId};
}

class Invitation {
  final String id;
  final String minorId;
  final String createdBy;
  final AdultKind adultKind;
  final DateTime expiresAt;
  final String codeHash;
  InvitationStatus status;
  int failedAttempts;

  Invitation({
    required this.id,
    required this.minorId,
    required this.createdBy,
    required this.adultKind,
    required this.expiresAt,
    required this.codeHash,
    this.status = InvitationStatus.pending,
    this.failedAttempts = 0,
  });
}

class Association {
  final String id;
  final String minorId;
  final String adultId;
  final AdultKind kind;
  AssociationStatus status;
  bool minorConfirmed;
  bool adultConfirmed;
  final DateTime createdAt;
  DateTime? revokedAt;

  /// Ordre de priorité pour le routage (0 = premier destinataire).
  int priority;

  Association({
    required this.id,
    required this.minorId,
    required this.adultId,
    required this.kind,
    required this.createdAt,
    this.status = AssociationStatus.pending,
    this.minorConfirmed = false,
    this.adultConfirmed = false,
    this.priority = 0,
  });

  bool get isActive => status == AssociationStatus.active;

  Map<String, Object?> toJson() => {
        'id': id,
        'minorId': minorId,
        'adultId': adultId,
        'kind': kind.name,
        'status': status.name,
        'priority': priority,
        'createdAt': createdAt.toUtc().toIso8601String(),
      };
}

/// Charge utile du QR code : identifiant d'invitation, code, serveur,
/// expiration. Ne contient aucune donnée personnelle hors identifiants.
class InvitationQr {
  static String encode(
          {required String invitationId,
          required String code,
          required String server,
          required DateTime expiresAt}) =>
      'safelink://family/join?${Uri(queryParameters: {
            'v': '1',
            'i': invitationId,
            'c': code,
            's': server,
            'e': '${expiresAt.toUtc().millisecondsSinceEpoch}',
          }).query}';

  static ({String invitationId, String code, String server, DateTime expiresAt})
      decode(String payload) {
    final u = Uri.parse(payload);
    if (u.scheme != 'safelink' || u.host != 'family' || u.path != '/join') {
      throw const FamilyError('qr_invalid', 'QR code non reconnu');
    }
    final q = u.queryParameters;
    if (q['v'] != '1') {
      throw const FamilyError('qr_version', 'Version inconnue');
    }
    return (
      invitationId: q['i'] ?? (throw const FamilyError('qr_invalid', 'id')),
      code: q['c'] ?? (throw const FamilyError('qr_invalid', 'code')),
      server: q['s'] ?? '',
      expiresAt: DateTime.fromMillisecondsSinceEpoch(int.parse(q['e'] ?? '0'),
          isUtc: true),
    );
  }
}

class FamilyRegistry {
  final Random _random;
  final DateTime Function() _now;
  final Duration invitationLifetime;
  final int maxAttempts;
  final int maxInvitationsPerHour;

  final Map<String, Account> _accounts = {};
  final Map<String, Invitation> _invitations = {};
  final Map<String, Association> _associations = {};
  final List<AuditEntry> _audit = [];
  int _seq = 0;

  FamilyRegistry({
    Random? random,
    DateTime Function()? now,
    this.invitationLifetime = const Duration(minutes: 15),
    this.maxAttempts = 5,
    this.maxInvitationsPerHour = 5,
  })  : _random = random ?? Random.secure(),
        _now = now ?? DateTime.now;

  void register(Account a) => _accounts[a.userId] = a;
  Account account(String id) =>
      _accounts[id] ?? (throw FamilyError('unknown_account', id));

  List<AuditEntry> get audit => List.unmodifiable(_audit);
  void _log(String event, String id) =>
      _audit.add(AuditEntry(_now(), event, id));

  static String _hash(String code) =>
      sha256.convert(utf8.encode(code.toUpperCase())).toString();

  /// Crée une invitation. Retourne le code EN CLAIR une seule fois.
  ({Invitation invitation, String code, String qr}) createInvitation({
    required String byUserId,
    required String minorId,
    required AdultKind adultKind,
    String server = 'safelink.localhost',
  }) {
    final by = account(byUserId);
    require(by, Permission.manageOwnAssociations);
    final minor = account(minorId);
    if (!minor.roles.contains(SafeLinkRole.minor)) {
      throw const FamilyError(
          'role', 'Le compte protégé doit avoir le rôle mineur');
    }
    if (byUserId != minorId &&
        !by.roles.contains(SafeLinkRole.legalGuardian) &&
        !by.roles.contains(SafeLinkRole.trustedAdult)) {
      throw const FamilyError('role', 'Rôle insuffisant pour inviter');
    }
    final hourAgo = _now().subtract(const Duration(hours: 1));
    final recent = _audit
        .where((a) =>
            a.event == 'invitation_created' &&
            a.at.isAfter(hourAgo) &&
            (_invitations[a.subjectId]?.createdBy == byUserId))
        .length;
    if (recent >= maxInvitationsPerHour) {
      throw const FamilyError(
          'rate_limited', 'Trop d\'invitations, réessayez plus tard');
    }
    const alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final code =
        List.generate(8, (_) => alphabet[_random.nextInt(alphabet.length)])
            .join();
    final inv = Invitation(
      id: 'inv-${++_seq}',
      minorId: minorId,
      createdBy: byUserId,
      adultKind: adultKind,
      expiresAt: _now().add(invitationLifetime),
      codeHash: _hash(code),
    );
    _invitations[inv.id] = inv;
    _log('invitation_created', inv.id);
    return (
      invitation: inv,
      code: code,
      qr: InvitationQr.encode(
          invitationId: inv.id,
          code: code,
          server: server,
          expiresAt: inv.expiresAt),
    );
  }

  /// Accepte une invitation (l'autre partie). Crée une association EN
  /// ATTENTE : elle ne devient active qu'après confirmation explicite des
  /// deux parties et avec des identités vérifiées.
  Association acceptInvitation({
    required String invitationId,
    required String code,
    required String byUserId,
  }) {
    final inv = _invitations[invitationId] ??
        (throw const FamilyError('unknown_invitation', 'Invitation inconnue'));
    if (inv.status == InvitationStatus.locked) {
      throw const FamilyError('locked', 'Invitation verrouillée');
    }
    if (inv.status != InvitationStatus.pending) {
      throw const FamilyError('used', 'Invitation déjà utilisée ou révoquée');
    }
    if (_now().isAfter(inv.expiresAt)) {
      inv.status = InvitationStatus.expired;
      _log('invitation_expired', inv.id);
      throw const FamilyError('expired', 'Invitation expirée');
    }
    if (_hash(code) != inv.codeHash) {
      inv.failedAttempts++;
      if (inv.failedAttempts >= maxAttempts) {
        inv.status = InvitationStatus.locked;
        _log('invitation_locked', inv.id);
      }
      throw const FamilyError('bad_code', 'Code incorrect');
    }
    final acceptor = account(byUserId);
    final inviterIsMinor = inv.createdBy == inv.minorId;
    final adultId = inviterIsMinor ? byUserId : inv.createdBy;
    if (byUserId == inv.createdBy) {
      throw const FamilyError(
          'self', 'Impossible d\'accepter sa propre invitation');
    }
    if (!inviterIsMinor && byUserId != inv.minorId) {
      throw const FamilyError(
          'role', 'Seul l\'utilisateur protégé peut accepter');
    }
    final adult = account(adultId);
    final needed = inv.adultKind == AdultKind.legalGuardian
        ? SafeLinkRole.legalGuardian
        : SafeLinkRole.trustedAdult;
    if (!adult.roles.contains(needed)) {
      throw FamilyError(
          'role', 'Le compte adulte n\'a pas le rôle ${needed.name}');
    }
    if (adult.userId == inv.minorId) {
      throw const FamilyError('self', 'Association avec soi-même impossible');
    }
    if (_associations.values.any((a) =>
        a.minorId == inv.minorId &&
        a.adultId == adultId &&
        a.status != AssociationStatus.revoked)) {
      throw const FamilyError('duplicate', 'Association déjà existante');
    }
    inv.status = InvitationStatus.used;
    final assoc = Association(
      id: 'assoc-${++_seq}',
      minorId: inv.minorId,
      adultId: adultId,
      kind: inv.adultKind,
      createdAt: _now(),
      priority: _associations.values
          .where((a) => a.minorId == inv.minorId && a.isActive)
          .length,
    );
    if (acceptor.userId == inv.minorId) assoc.minorConfirmed = true;
    if (acceptor.userId == adultId) assoc.adultConfirmed = true;
    _associations[assoc.id] = assoc;
    _log('invitation_used', inv.id);
    _log('association_pending', assoc.id);
    return assoc;
  }

  /// Confirmation explicite d'une partie ; activation quand les deux ont
  /// confirmé et que les identités sont vérifiées.
  Association confirm(String associationId, {required String byUserId}) {
    final a = _associations[associationId] ??
        (throw const FamilyError(
            'unknown_association', 'Association inconnue'));
    if (a.status != AssociationStatus.pending) {
      throw const FamilyError('state', 'Association non en attente');
    }
    if (byUserId == a.minorId) {
      a.minorConfirmed = true;
    } else if (byUserId == a.adultId) {
      a.adultConfirmed = true;
    } else {
      throw const AuthorizationError('Utilisateur étranger à l\'association');
    }
    if (a.minorConfirmed && a.adultConfirmed) {
      if (!account(a.minorId).identityVerified ||
          !account(a.adultId).identityVerified) {
        _log('association_identity_unverified', a.id);
        throw const FamilyError(
            'identity', 'Identités non vérifiées (signature croisée requise)');
      }
      a.status = AssociationStatus.active;
      _log('association_active', a.id);
    }
    return a;
  }

  Association revoke(String associationId, {required String byUserId}) {
    final a = _associations[associationId] ??
        (throw const FamilyError(
            'unknown_association', 'Association inconnue'));
    if (byUserId != a.minorId && byUserId != a.adultId) {
      throw const AuthorizationError('Seuls les membres peuvent révoquer');
    }
    a.status = AssociationStatus.revoked;
    a.revokedAt = _now();
    _log('association_revoked', a.id);
    return a;
  }

  /// Toutes les associations d'un utilisateur protégé (aucune n'est cachée).
  List<Association> associationsOf(String minorId,
      {required String requesterId}) {
    if (requesterId != minorId) {
      final req = account(requesterId);
      // Un adulte ne voit que SES associations avec ce mineur.
      return [
        for (final a in _associations.values)
          if (a.minorId == minorId && a.adultId == req.userId) a,
      ];
    }
    return [
      for (final a in _associations.values)
        if (a.minorId == minorId) a,
    ];
  }

  List<Association> activeAdultsOf(String minorId) => [
        for (final a in _associations.values)
          if (a.minorId == minorId && a.isActive) a,
      ]..sort((x, y) => x.priority.compareTo(y.priority));

  /// L'utilisateur protégé choisit un adulte alternatif comme destinataire
  /// prioritaire.
  void setPreferredAdult(String minorId, String associationId) {
    final list = activeAdultsOf(minorId);
    final chosen = list.firstWhere((a) => a.id == associationId,
        orElse: () =>
            throw const FamilyError('unknown_association', 'Inconnue'));
    var p = 1;
    for (final a in list) {
      a.priority = identical(a, chosen) ? 0 : p++;
    }
    _log('preferred_adult_changed', associationId);
  }

  Association? association(String id) => _associations[id];
}
