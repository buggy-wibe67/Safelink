// SPDX-FileCopyrightText: 2026 SafeLink contributors
// SPDX-License-Identifier: AGPL-3.0-or-later

// Pont « transport Matrix » -> Guardian.
//
// Seule couche qui connaît le SDK Matrix. Elle ne lit que des messages texte
// déjà déchiffrés légitimement sur l'appareil par le SDK, et ne transmet à
// Guardian que : le texte, le sens (entrant/sortant) et une clé opaque de
// l'expéditeur. Elle n'accède jamais aux clés, sessions ou sauvegardes.

import 'package:guardian_ia/guardian_ia.dart';
import 'package:matrix/matrix.dart';

class MatrixGuardianBridge {
  final String salt;
  const MatrixGuardianBridge(this.salt);

  static const _textTypes = {
    MessageTypes.Text,
    MessageTypes.Notice,
    MessageTypes.Emote,
  };

  /// Vrai si l'événement est un message texte lisible (déchiffré) : un
  /// événement encore chiffré (`m.room.encrypted`) n'est jamais analysé.
  static bool isAnalyzable(Event event) =>
      event.type == EventTypes.Message &&
      !event.redacted &&
      _textTypes.contains(event.messageType) &&
      event.body.trim().isNotEmpty;

  GuardianMessage toMessage(Event event) => GuardianMessage(
    text: event.body,
    direction: event.senderId == event.room.client.userID
        ? MessageDirection.outgoing
        : MessageDirection.incoming,
    senderKey: opaqueKey(salt, event.senderId),
    timestamp: event.originServerTs,
  );

  GuardianMessage outgoing(String text, Client client) => GuardianMessage(
    text: text,
    direction: MessageDirection.outgoing,
    senderKey: opaqueKey(salt, client.userID ?? ''),
  );

  /// Contexte : messages précédents déjà chargés en mémoire par la timeline.
  /// Rien n'est lu en plus, rien n'est conservé.
  ConversationContext contextBefore(
    Event event,
    Timeline? timeline, {
    int window = 20,
  }) {
    if (timeline == null) return ConversationContext.empty;
    final events = timeline.events; // du plus récent au plus ancien
    final i = events.indexWhere((e) => e.eventId == event.eventId);
    if (i < 0) return ConversationContext.empty;
    final older = events
        .skip(i + 1)
        .where(isAnalyzable)
        .take(window)
        .map(toMessage)
        .toList()
        .reversed
        .toList();
    return ConversationContext(recent: older, window: window);
  }

  ConversationContext contextForRoom(Timeline? timeline, {int window = 20}) {
    if (timeline == null) return ConversationContext.empty;
    final recent = timeline.events
        .where(isAnalyzable)
        .take(window)
        .map(toMessage)
        .toList()
        .reversed
        .toList();
    return ConversationContext(recent: recent, window: window);
  }

  /// Domaine du serveur d'un identifiant Matrix (@user:domaine).
  static String? serverName(String? userId) {
    if (userId == null) return null;
    final i = userId.indexOf(':');
    return i < 0 ? null : userId.substring(i + 1);
  }
}
