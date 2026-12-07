// SPDX-License-Identifier: Apache-2.0
// SPDX-FileCopyrightText: 2026 SafeLink contributors

/// Notifications : abstraction multi-canaux, contenu TOUJOURS générique.
///
/// Les canaux externes (Android, iOS, bureau, Matrix) ne reçoivent qu'un
/// texte fixe, sans catégorie ni détail : rien de sensible n'apparaît sur un
/// écran verrouillé. Le détail minimal n'est visible qu'une fois
/// l'application ouverte et le compte authentifié.
library;

enum NotificationKind { protection, helpRequest, associationRequest }

class GenericNotification {
  final String title;
  final String body;
  final NotificationKind kind;
  const GenericNotification._(this.title, this.body, this.kind);

  static const _title = 'SafeLink';

  factory GenericNotification.of(NotificationKind kind) => switch (kind) {
        NotificationKind.protection => const GenericNotification._(
            _title,
            'Une notification de protection nécessite votre attention.',
            NotificationKind.protection),
        NotificationKind.helpRequest => const GenericNotification._(_title,
            'Une demande d\'aide vous attend.', NotificationKind.helpRequest),
        NotificationKind.associationRequest => const GenericNotification._(
            _title,
            'Une demande d\'association vous attend.',
            NotificationKind.associationRequest),
      };

  static final Set<String> allowedBodies = {
    for (final k in NotificationKind.values) GenericNotification.of(k).body,
  };
}

abstract interface class NotificationChannel {
  String get name;
  Future<void> deliver(String recipientId, GenericNotification n);
}

/// Notifications internes à l'application (liste en mémoire).
class InAppNotificationChannel implements NotificationChannel {
  final List<(String, GenericNotification)> inbox = [];
  @override
  String get name => 'in_app';
  @override
  Future<void> deliver(String recipientId, GenericNotification n) async =>
      inbox.add((recipientId, n));
}

/// Canal générique délégant à une fonction (Android/iOS/bureau via
/// flutter_local_notifications, ou événement Matrix) : seul le texte
/// générique est transmis.
class CallbackNotificationChannel implements NotificationChannel {
  @override
  final String name;
  final Future<void> Function(String recipientId, String title, String body)
      callback;
  CallbackNotificationChannel(this.name, this.callback);
  @override
  Future<void> deliver(String recipientId, GenericNotification n) =>
      callback(recipientId, n.title, n.body);
}

class NotificationHub {
  final List<NotificationChannel> channels;
  final Map<String, String> lastErrors = {};
  int delivered = 0;

  NotificationHub(this.channels);

  Future<void> notify(String recipientId, NotificationKind kind) async {
    final n = GenericNotification.of(kind);
    for (final c in channels) {
      try {
        await c.deliver(recipientId, n);
        delivered++;
      } catch (e) {
        lastErrors[c.name] = e.runtimeType.toString();
      }
    }
  }
}
