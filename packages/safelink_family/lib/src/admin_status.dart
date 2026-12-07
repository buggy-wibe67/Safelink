// SPDX-License-Identifier: Apache-2.0
// SPDX-FileCopyrightText: 2026 SafeLink contributors

/// Administration technique : état AGRÉGÉ des services, sans aucun contenu,
/// identifiant ou alerte individuelle. Réservé au rôle `technicalAdmin`.
library;

import 'package:guardian_ia/guardian_ia.dart';

import 'alert_service.dart';
import 'notifications.dart';
import 'roles.dart';

class ServiceStatus {
  final Map<String, Object?> data;
  const ServiceStatus(this.data);
}

ServiceStatus technicalStatus({
  required Account requester,
  required AlertService alerts,
  required NotificationHub notifications,
  Map<String, Object?> server = const {},
  Map<String, Object?> models = const {},
}) {
  require(requester, Permission.viewServiceStatus);
  return ServiceStatus({
    'versions': {
      'guardian': engineVersion,
      'taxonomy': taxonomyVersion,
      'decisionPolicy': decisionPolicyVersion,
      'family': 'safelink_family-0.4.0',
    },
    'alerts': alerts.aggregateCounts(),
    'notifications': {
      'delivered': notifications.delivered,
      'channels': [for (final c in notifications.channels) c.name],
      'errors': notifications.lastErrors,
    },
    'server': server,
    'models': models,
  });
}
