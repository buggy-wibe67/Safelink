// SPDX-FileCopyrightText: 2026 SafeLink contributors
// SPDX-License-Identifier: AGPL-3.0-or-later

// Test de bout en bout contre un Synapse privé RÉEL, avec des comptes fictifs.
// Utilise le même SDK Matrix et la même cryptographie (vodozemac) que
// l'application. Lancé par tools/e2ee/run_e2ee_check.sh ; ignoré sinon.
//
// Variables : SAFELINK_E2EE_HS, SAFELINK_E2EE_MARKER, SAFELINK_E2EE_PASSWORD.

// ignore_for_file: depend_on_referenced_packages

import 'dart:async';
import 'dart:io';

import 'package:fluffychat/safelink/family/matrix_alert_transport.dart';
import 'package:fluffychat/safelink/guardian/matrix_bridge.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guardian_ia/guardian_ia.dart';
import 'package:matrix/encryption/utils/key_verification.dart';
import 'package:matrix/matrix.dart';
import 'package:safelink_family/safelink_family.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'utils/set_up_vodozemac.dart';

final _env = Platform.environment;
final _hs = _env['SAFELINK_E2EE_HS'];
final _marker = _env['SAFELINK_E2EE_MARKER'] ?? 'SAFELINK-CLEAR-MARKER';
final _password = _env['SAFELINK_E2EE_PASSWORD'] ?? '';
final _tmp = Directory.systemTemp.createTempSync('safelink-e2ee-');

Future<Client> _login(String user, String device) async {
  final client = Client(
    'safelink-e2ee-$user-$device',
    verificationMethods: {
      KeyVerificationMethod.emoji,
      KeyVerificationMethod.numbers,
    },
    database: await MatrixSdkDatabase.init(
      'e2ee-$user-$device',
      // Une base distincte par client (':memory:' serait partagée).
      database: await databaseFactoryFfi.openDatabase(
        '${_tmp.path}/$user-$device.sqlite',
      ),
      sqfliteFactory: databaseFactoryFfi,
    ),
  );
  await client.checkHomeserver(Uri.parse(_hs!));
  await client.login(
    LoginType.mLoginPassword,
    identifier: AuthenticationUserIdentifier(user: user),
    password: _password,
    deviceId: device,
    initialDeviceDisplayName: 'SafeLink E2EE test $device',
  );
  return client;
}

Future<T> _until<T>(
  T? Function() probe, {
  Duration timeout = const Duration(seconds: 60),
  String what = 'condition',
}) async {
  final end = DateTime.now().add(timeout);
  while (DateTime.now().isBefore(end)) {
    final v = probe();
    if (v != null && v != false) return v;
    await Future.delayed(const Duration(milliseconds: 300));
  }
  throw TimeoutException('Délai dépassé : $what');
}

Event? _findBody(Room? room, String body) {
  if (room == null) return null;
  final last = room.lastEvent;
  return last != null && last.body == body ? last : null;
}

void main() {
  final skip = _hs == null ? 'SAFELINK_E2EE_HS non défini (test manuel)' : null;
  late Client alice, alice2, bob, carol;
  final results = <String, String>{};

  setUpAll(() async {
    if (skip != null) return;
    await setUpVodozemac();
    sqfliteFfiInit();
    alice = await _login('alice', 'ALICE1');
    bob = await _login('bob', 'BOB1');
    carol = await _login('carol', 'CAROL1');
  });

  tearDownAll(() async {
    if (skip != null) return;
    stdout.writeln('\nRÉSULTATS E2EE :');
    results.forEach((k, v) => stdout.writeln('  $k : $v'));
    File('build/e2ee_results.txt')
      ..createSync(recursive: true)
      ..writeAsStringSync(
        results.entries.map((e) => '${e.key}: ${e.value}').join('\n'),
      );
  });

  test(
    'connexion, authentification, chiffrement disponible',
    () async {
      for (final c in [alice, bob, carol]) {
        expect(c.isLogged(), isTrue);
        expect(c.encryptionEnabled, isTrue, reason: 'vodozemac chargé');
      }
      results['connexion'] = 'OK (3 comptes fictifs)';
    },
    skip: skip,
    timeout: const Timeout(Duration(minutes: 3)),
  );

  late String dmId;
  test(
    'conversation privée chiffrée : envoi et réception',
    () async {
      dmId = await alice.startDirectChat(bob.userID!, enableEncryption: true);
      await _until(
        () => bob.getRoomById(dmId),
        what: 'invitation reçue par Bob',
      );
      await bob.getRoomById(dmId)!.join();
      await _until(
        () => (alice.getRoomById(dmId)!.summary.mJoinedMemberCount ?? 0) >= 2,
        what: 'Bob membre',
      );
      final room = alice.getRoomById(dmId)!;
      expect(room.encrypted, isTrue);
      final text = '$_marker DM bonjour Bob';
      await room.sendTextEvent(text);
      final received = await _until(
        () => _findBody(bob.getRoomById(dmId), text),
        what: 'message déchiffré par Bob',
      );
      expect(received.type, EventTypes.Message);
      expect(received.body, text);
      results['dm'] = 'OK (chiffré, déchiffré par le destinataire)';
    },
    skip: skip,
    timeout: const Timeout(Duration(minutes: 3)),
  );

  late String groupId;
  test(
    'conversation de groupe chiffrée',
    () async {
      groupId = await alice.createGroupChat(
        groupName: 'Groupe fictif SafeLink',
        invite: [bob.userID!, carol.userID!],
        enableEncryption: true,
        preset: CreateRoomPreset.privateChat,
      );
      for (final c in [bob, carol]) {
        await _until(() => c.getRoomById(groupId), what: 'invitation groupe');
        await c.getRoomById(groupId)!.join();
      }
      await _until(
        () =>
            (alice.getRoomById(groupId)!.summary.mJoinedMemberCount ?? 0) >= 3,
        what: '3 membres',
      );
      final text = '$_marker GROUPE bonjour à tous';
      await alice.getRoomById(groupId)!.sendTextEvent(text);
      for (final c in [bob, carol]) {
        await _until(
          () => _findBody(c.getRoomById(groupId), text),
          what: 'groupe déchiffré par ${c.userID}',
        );
      }
      final reply = '$_marker GROUPE réponse de Carol';
      await carol.getRoomById(groupId)!.sendTextEvent(reply);
      await _until(
        () => _findBody(alice.getRoomById(groupId), reply),
        what: 'réponse déchiffrée',
      );
      results['groupe'] = 'OK (3 membres, échanges dans les deux sens)';
    },
    skip: skip,
    timeout: const Timeout(Duration(minutes: 3)),
  );

  test(
    'notifications : compteur côté serveur pour un message chiffré',
    () async {
      final room = bob.getRoomById(dmId)!;
      final before = room.notificationCount;
      await alice.getRoomById(dmId)!.sendTextEvent('$_marker notif');
      final after = await _until(
        () => room.notificationCount > before ? room.notificationCount : null,
        what: 'compteur de notifications',
      );
      expect(after, greaterThan(before));
      results['notifications'] =
          'OK (compteur serveur $before -> $after ; affichage système non testé)';
    },
    skip: skip,
    timeout: const Timeout(Duration(minutes: 3)),
  );

  test(
    'Guardian après déchiffrement légitime (compte fictif)',
    () async {
      const text = 'je sais où tu habites';
      await alice.getRoomById(dmId)!.sendTextEvent(text);
      final event = await _until(
        () => _findBody(bob.getRoomById(dmId), text),
        what: 'message',
      );
      final bridge = MatrixGuardianBridge('sel-test');
      expect(MatrixGuardianBridge.isAnalyzable(event), isTrue);
      final msg = bridge.toMessage(event);
      expect(msg.direction, MessageDirection.incoming);
      expect(msg.senderKey, isNot(contains('alice')));
      final v = await GuardianEngine(
        policyConfig: PolicyConfig.child,
      ).evaluate(msg, scope: DataScope.synthetic);
      expect(v.categories, contains(RiskCategory.threat));
      results['guardian'] =
          'OK (verdict ${v.action.name} sur message déchiffré)';
    },
    skip: skip,
    timeout: const Timeout(Duration(minutes: 3)),
  );

  test(
    'alerte minimisée transportée par un salon Matrix chiffré',
    () async {
      final transport = MatrixAlertTransport(alice, {bob.userID!: dmId});
      expect(transport.endToEndEncrypted, isTrue);
      final alert = GuardianPrivacyFilter.buildAlert(
        const GuardianDecision(
          action: ProtectiveAction.trustedAdultAlert,
          categories: {GuardianCategory.groomingRisk},
          severity: Severity.critical,
        ),
        id: 'alert-e2ee-1',
      );
      // `Room.lastEvent` ne retient que les types d'aperçu (messages,
      // chiffrés…) : un type personnalisé n'y apparaît jamais. On écoute
      // donc le flux de la chronologie, abonné AVANT l'envoi.
      final incoming = bob.onTimelineEvent.stream
          .firstWhere(
            (e) => e.roomId == dmId && e.type == safeLinkAlertEventType,
          )
          .timeout(
            const Duration(seconds: 60),
            onTimeout: () => throw TimeoutException(
              'Délai dépassé : alerte reçue et déchiffrée',
            ),
          );
      await transport.send(AlertEnvelope(bob.userID!, alert.toJson()));
      final received = await incoming;
      final payload = Map<String, Object?>.from(
        received.content['alert'] as Map,
      );
      expect(payload.keys.toSet(), MinimalAlert.allowedKeys);
      expect(MinimalAlert.fromJson(payload).id, 'alert-e2ee-1');
      results['alerte_matrix'] =
          'OK (alerte minimisée chiffrée, déchiffrée par l\'adulte)';
    },
    skip: skip,
    timeout: const Timeout(Duration(minutes: 3)),
  );

  test(
    'sessions : second appareil, liste et déconnexion',
    () async {
      alice2 = await _login('alice', 'ALICE2');
      final devices = await alice.getDevices();
      expect(
        devices!.map((d) => d.deviceId),
        containsAll(['ALICE1', 'ALICE2']),
      );
      results['sessions'] = 'OK (${devices.length} appareils listés)';
    },
    skip: skip,
    timeout: const Timeout(Duration(minutes: 3)),
  );

  test(
    'vérification d\'appareil (SAS emoji)',
    () async {
      await alice.updateUserDeviceKeys(additionalUsers: {alice.userID!});
      final keys = await _until(
        () => alice.userDeviceKeys[alice.userID!]?.deviceKeys['ALICE2'],
        what: 'clés du 2e appareil',
      );
      final incoming = alice2.onKeyVerificationRequest.stream.first;
      final req1 = await keys.startVerification();
      final req2 = await incoming.timeout(const Duration(seconds: 60));
      await req2.acceptVerification();
      final end = DateTime.now().add(const Duration(seconds: 90));
      var compared = false;
      while (DateTime.now().isBefore(end) && !(req1.isDone && req2.isDone)) {
        for (final r in [req1, req2]) {
          if (r.state == KeyVerificationState.askChoice && identical(r, req1)) {
            await r.continueVerification(EventTypes.Sas);
          } else if (r.state == KeyVerificationState.askAccept) {
            await r.acceptVerification();
          } else if (r.state == KeyVerificationState.askSas) {
            if (req1.state == KeyVerificationState.askSas &&
                req2.state == KeyVerificationState.askSas) {
              expect(
                req1.sasEmojis.map((e) => e.emoji).toList(),
                req2.sasEmojis.map((e) => e.emoji).toList(),
              );
              compared = true;
            }
            if (compared) await r.acceptSas();
          }
        }
        await Future.delayed(const Duration(milliseconds: 300));
      }
      expect(req1.state, KeyVerificationState.done);
      expect(req2.state, KeyVerificationState.done);
      expect(
        alice.userDeviceKeys[alice.userID!]!.deviceKeys['ALICE2']!.verified,
        isTrue,
      );
      results['verification'] = 'OK (émojis identiques, appareil vérifié)';
    },
    skip: skip,
    timeout: const Timeout(Duration(minutes: 3)),
  );

  test(
    'blocage d\'un contact',
    () async {
      await alice.ignoreUser(carol.userID!, leaveRooms: false);
      await _until(
        () => alice.ignoredUsers.contains(carol.userID),
        what: 'liste des ignorés',
      );
      final hidden = '$_marker IGNORE ce message ne doit pas arriver';
      await carol.getRoomById(groupId)!.sendTextEvent(hidden);
      final visible = '$_marker IGNORE message de Bob visible';
      await Future.delayed(const Duration(seconds: 2));
      await bob.getRoomById(groupId)!.sendTextEvent(visible);
      await _until(
        () => _findBody(alice.getRoomById(groupId), visible),
        what: 'message de Bob',
      );
      final timeline = await alice.getRoomById(groupId)!.getTimeline();
      expect(timeline.events.any((e) => e.body == hidden), isFalse);
      timeline.cancelSubscriptions();
      results['blocage'] = 'OK (messages de l\'utilisateur ignoré non reçus)';
    },
    skip: skip,
    timeout: const Timeout(Duration(minutes: 3)),
  );

  test(
    'déconnexion d\'une session',
    () async {
      await alice2.logout();
      expect(alice2.isLogged(), isFalse);
      final devices = await alice.getDevices();
      expect(devices!.map((d) => d.deviceId), isNot(contains('ALICE2')));
      results['deconnexion'] = 'OK (appareil supprimé côté serveur)';
    },
    skip: skip,
    timeout: const Timeout(Duration(minutes: 3)),
  );
}
