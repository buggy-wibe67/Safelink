// SPDX-License-Identifier: Apache-2.0
// SPDX-FileCopyrightText: 2026 SafeLink contributors

/// Profils de protection EXPÉRIMENTAUX (non validés par des professionnels).
///
/// Les principes fondamentaux sont verrouillés : aucune configuration ne
/// peut activer la lecture des conversations, la localisation, une
/// surveillance secrète, ni retirer l'aide ou la contestation.
library;

import 'package:guardian_ia/guardian_ia.dart';

enum InterventionLevel { light, standard, high }

/// Principes non désactivables.
enum LockedPrinciple {
  noConversationAccess,
  noKeyAccess,
  noLocationTracking,
  noSecretMonitoring,
  helpAlwaysAvailable,
  associationsAlwaysVisible,
  minorCanDispute,
  minorCanRevoke,
}

class ProtectionSettings {
  final ProtectionProfile profile;
  final bool gentleReminders;
  final InterventionLevel intervention;
  final Set<String> allowedRecipients;
  final int alertRetentionDays;
  final bool minorManagesTrustedAdults;

  /// Toujours tous présents ; une tentative de retrait est refusée.
  final Set<LockedPrinciple> principles;

  const ProtectionSettings({
    required this.profile,
    this.gentleReminders = true,
    this.intervention = InterventionLevel.standard,
    this.allowedRecipients = const {},
    this.alertRetentionDays = 30,
    this.minorManagesTrustedAdults = true,
    this.principles = const {...LockedPrinciple.values},
  });

  static ProtectionSettings defaults(ProtectionProfile p) => switch (p) {
        ProtectionProfile.child => const ProtectionSettings(
            profile: ProtectionProfile.child,
            intervention: InterventionLevel.high,
            minorManagesTrustedAdults: false,
            alertRetentionDays: 30),
        ProtectionProfile.youngTeen => const ProtectionSettings(
            profile: ProtectionProfile.youngTeen,
            intervention: InterventionLevel.standard,
            alertRetentionDays: 30),
        ProtectionProfile.teen => const ProtectionSettings(
            profile: ProtectionProfile.teen,
            intervention: InterventionLevel.light,
            alertRetentionDays: 14),
        ProtectionProfile.adult => const ProtectionSettings(
            profile: ProtectionProfile.adult,
            gentleReminders: false,
            intervention: InterventionLevel.light,
            alertRetentionDays: 7),
        ProtectionProfile.custom =>
          const ProtectionSettings(profile: ProtectionProfile.custom),
      };

  /// Valide une configuration : bornes et principes verrouillés.
  void validate() {
    final missing = LockedPrinciple.values.toSet().difference(principles);
    if (missing.isNotEmpty) {
      throw ArgumentError('Principes fondamentaux non désactivables : '
          '${missing.map((p) => p.name).join(', ')}');
    }
    if (alertRetentionDays < 1 || alertRetentionDays > 90) {
      throw ArgumentError('Conservation des alertes : entre 1 et 90 jours');
    }
  }

  ProtectionSettings copyWith({
    ProtectionProfile? profile,
    bool? gentleReminders,
    InterventionLevel? intervention,
    Set<String>? allowedRecipients,
    int? alertRetentionDays,
    bool? minorManagesTrustedAdults,
    Set<LockedPrinciple>? principles,
  }) {
    final s = ProtectionSettings(
      profile: profile ?? this.profile,
      gentleReminders: gentleReminders ?? this.gentleReminders,
      intervention: intervention ?? this.intervention,
      allowedRecipients: allowedRecipients ?? this.allowedRecipients,
      alertRetentionDays: alertRetentionDays ?? this.alertRetentionDays,
      minorManagesTrustedAdults:
          minorManagesTrustedAdults ?? this.minorManagesTrustedAdults,
      principles: principles ?? this.principles,
    );
    s.validate();
    return s;
  }
}
