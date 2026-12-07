// SPDX-License-Identifier: Apache-2.0
// SPDX-FileCopyrightText: 2026 SafeLink contributors

/// Rôles et autorisations (moindre privilège).
///
/// Il n'existe AUCUNE permission de lecture des conversations, d'accès aux
/// clés, de localisation ou de surveillance : ces capacités ne peuvent pas
/// être accordées car elles n'existent pas dans le modèle.
/// Un responsable légal n'obtient pas de droits d'administration Matrix ;
/// un administrateur technique n'obtient pas de droits parentaux.
library;

enum SafeLinkRole {
  standardUser,
  minor,
  legalGuardian,
  trustedAdult,
  technicalAdmin,
}

enum Permission {
  /// Voir et contester ses propres alertes (utilisateur protégé).
  viewOwnAlerts,
  disputeOwnAlert,

  /// Demander de l'aide volontairement.
  requestHelp,

  /// Voir les associations qui le concernent.
  viewOwnAssociations,

  /// Créer / révoquer une association le concernant.
  manageOwnAssociations,

  /// Adulte associé : alertes minimisées adressées à lui.
  viewAddressedAlerts,
  handleAddressedAlerts,

  /// Proposer des paramètres de protection dans les bornes autorisées.
  proposeProtectionSettings,

  /// Administration technique : état agrégé des services, sans contenu.
  viewServiceStatus,
}

const Map<SafeLinkRole, Set<Permission>> rolePermissions = {
  SafeLinkRole.standardUser: {
    Permission.requestHelp,
    Permission.viewOwnAssociations,
    Permission.manageOwnAssociations,
  },
  SafeLinkRole.minor: {
    Permission.viewOwnAlerts,
    Permission.disputeOwnAlert,
    Permission.requestHelp,
    Permission.viewOwnAssociations,
    Permission.manageOwnAssociations,
  },
  SafeLinkRole.legalGuardian: {
    Permission.viewAddressedAlerts,
    Permission.handleAddressedAlerts,
    Permission.viewOwnAssociations,
    Permission.manageOwnAssociations,
    Permission.proposeProtectionSettings,
  },
  SafeLinkRole.trustedAdult: {
    Permission.viewAddressedAlerts,
    Permission.handleAddressedAlerts,
    Permission.viewOwnAssociations,
    Permission.manageOwnAssociations,
  },
  SafeLinkRole.technicalAdmin: {Permission.viewServiceStatus},
};

class Account {
  final String userId;
  final Set<SafeLinkRole> roles;

  /// Identité vérifiée par signature croisée Matrix (constatée par le client).
  final bool identityVerified;

  const Account(this.userId, this.roles, {this.identityVerified = false});

  bool has(Permission p) =>
      roles.any((r) => rolePermissions[r]?.contains(p) ?? false);
}

class AuthorizationError implements Exception {
  final String message;
  const AuthorizationError(this.message);
  @override
  String toString() => 'AuthorizationError: $message';
}

void require(Account a, Permission p) {
  if (!a.has(p)) {
    throw AuthorizationError('${a.userId} n\'a pas la permission ${p.name}');
  }
}
