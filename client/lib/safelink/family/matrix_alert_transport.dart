// SPDX-FileCopyrightText: 2026 SafeLink contributors
// SPDX-License-Identifier: AGPL-3.0-or-later

// Transport des alertes minimisées par un salon Matrix CHIFFRÉ dédié.
//
// Réutilise le chiffrement de bout en bout (Megolm) et l'authentification
// Matrix existants : aucun nouveau protocole. Le serveur ne voit qu'un
// événement chiffré. Le contenu est une MinimalAlert (liste blanche).

import 'package:guardian_ia/guardian_ia.dart';
import 'package:matrix/matrix.dart';
import 'package:safelink_family/safelink_family.dart';

const safeLinkAlertEventType = 'io.github.buggy_wibe67.safelink.alert';

class MatrixAlertTransport implements AlertTransport {
  final Client client;

  /// Salon dédié par destinataire (identifiant Matrix -> salon).
  final Map<String, String> roomForRecipient;

  MatrixAlertTransport(this.client, this.roomForRecipient);

  @override
  bool get endToEndEncrypted => roomForRecipient.values.every(
    (id) => client.getRoomById(id)?.encrypted ?? false,
  );

  @override
  Future<void> send(AlertEnvelope envelope) async {
    final roomId =
        roomForRecipient[envelope.recipientId] ??
        (throw const AlertServiceError('no_room_for_recipient'));
    final room =
        client.getRoomById(roomId) ??
        (throw const AlertServiceError('unknown_room'));
    if (!room.encrypted) {
      throw const AlertServiceError('transport_not_encrypted');
    }
    if (GuardianPrivacyFilter.findLeaks(envelope.payload).isNotEmpty) {
      throw const AlertServiceError('privacy_filter_rejected');
    }
    await room.sendEvent({
      'safelink_version': 1,
      'alert': envelope.payload,
    }, type: safeLinkAlertEventType);
  }
}
