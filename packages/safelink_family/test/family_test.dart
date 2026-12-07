// SPDX-License-Identifier: Apache-2.0
import 'dart:convert';

import 'package:guardian_ia/guardian_ia.dart';
import 'package:safelink_family/safelink_family.dart';
import 'package:test/test.dart';

const lea = '@lea:safelink.localhost';
const tom = '@tom:safelink.localhost';
const parent = '@parent:safelink.localhost';
const aunt = '@tante:safelink.localhost';
const admin = '@admin:safelink.localhost';
const stranger = '@inconnu:safelink.localhost';
const otherParent = '@parent2:safelink.localhost';

class Clock {
  DateTime t = DateTime.utc(2026, 12, 7, 10);
  DateTime now() => t;
}

({FamilyRegistry reg, Clock clock}) setup() {
  final clock = Clock();
  final reg = FamilyRegistry(now: clock.now);
  reg
    ..register(const Account(lea, {SafeLinkRole.minor}, identityVerified: true))
    ..register(const Account(tom, {SafeLinkRole.minor}, identityVerified: true))
    ..register(const Account(parent, {SafeLinkRole.legalGuardian},
        identityVerified: true))
    ..register(const Account(otherParent, {SafeLinkRole.legalGuardian},
        identityVerified: true))
    ..register(const Account(aunt, {SafeLinkRole.trustedAdult},
        identityVerified: true))
    ..register(const Account(admin, {SafeLinkRole.technicalAdmin},
        identityVerified: true))
    ..register(const Account(stranger, {SafeLinkRole.legalGuardian}));
  return (reg: reg, clock: clock);
}

Association link(
    FamilyRegistry reg, String minor, String adult, AdultKind kind) {
  final inv =
      reg.createInvitation(byUserId: minor, minorId: minor, adultKind: kind);
  final a = reg.acceptInvitation(
      invitationId: inv.invitation.id, code: inv.code, byUserId: adult);
  reg.confirm(a.id, byUserId: minor);
  return reg.association(a.id)!;
}

const critical = GuardianDecision(
  action: ProtectiveAction.trustedAdultAlert,
  categories: {GuardianCategory.groomingRisk, GuardianCategory.manipulation},
  severity: Severity.critical,
  reasons: ['corroborated_critical'],
);

void main() {
  group('Rôles et moindre privilège', () {
    test(
        'aucune permission de lecture de conversation, de clés ou de localisation',
        () {
      final names = Permission.values.map((p) => p.name.toLowerCase());
      for (final f in [
        'conversation',
        'message',
        'key',
        'location',
        'contact',
        'file',
        'decrypt',
        'monitor'
      ]) {
        expect(names.any((n) => n.contains(f)), isFalse, reason: f);
      }
    });
    test('parent sans droits d\'administration, admin sans droits parentaux',
        () {
      const p = Account(parent, {SafeLinkRole.legalGuardian});
      const a = Account(admin, {SafeLinkRole.technicalAdmin});
      expect(p.has(Permission.viewServiceStatus), isFalse);
      expect(a.has(Permission.viewAddressedAlerts), isFalse);
      expect(a.has(Permission.handleAddressedAlerts), isFalse);
    });
  });

  group('Association familiale', () {
    test('invitation, code à usage unique, QR, double confirmation', () {
      final s = setup();
      final inv = s.reg.createInvitation(
          byUserId: lea, minorId: lea, adultKind: AdultKind.legalGuardian);
      expect(inv.code.length, 8);
      expect(inv.invitation.codeHash, isNot(contains(inv.code)));
      final qr = InvitationQr.decode(inv.qr);
      expect(qr.code, inv.code);
      expect(qr.invitationId, inv.invitation.id);
      final a = s.reg.acceptInvitation(
          invitationId: qr.invitationId, code: qr.code, byUserId: parent);
      expect(a.isActive, isFalse, reason: 'confirmation du mineur requise');
      s.reg.confirm(a.id, byUserId: lea);
      expect(s.reg.association(a.id)!.isActive, isTrue);
      expect(
          () => s.reg.acceptInvitation(
              invitationId: qr.invitationId, code: qr.code, byUserId: aunt),
          throwsA(isA<FamilyError>().having((e) => e.code, 'code', 'used')),
          reason: 'réutilisation');
    });

    test('expiration du code', () {
      final s = setup();
      final inv = s.reg.createInvitation(
          byUserId: lea, minorId: lea, adultKind: AdultKind.legalGuardian);
      s.clock.t = s.clock.t.add(const Duration(minutes: 16));
      expect(
          () => s.reg.acceptInvitation(
              invitationId: inv.invitation.id,
              code: inv.code,
              byUserId: parent),
          throwsA(isA<FamilyError>().having((e) => e.code, 'code', 'expired')));
      expect(s.reg.audit.map((a) => a.event), contains('invitation_expired'));
    });

    test('tentatives répétées : verrouillage', () {
      final s = setup();
      final inv = s.reg.createInvitation(
          byUserId: lea, minorId: lea, adultKind: AdultKind.legalGuardian);
      for (var i = 0; i < 5; i++) {
        expect(
            () => s.reg.acceptInvitation(
                invitationId: inv.invitation.id,
                code: 'AAAAAAAA',
                byUserId: parent),
            throwsA(isA<FamilyError>()));
      }
      expect(
          () => s.reg.acceptInvitation(
              invitationId: inv.invitation.id,
              code: inv.code,
              byUserId: parent),
          throwsA(isA<FamilyError>().having((e) => e.code, 'code', 'locked')));
    });

    test('limitation du nombre d\'invitations', () {
      final s = setup();
      for (var i = 0; i < 5; i++) {
        s.reg.createInvitation(
            byUserId: lea, minorId: lea, adultKind: AdultKind.trustedAdult);
      }
      expect(
          () => s.reg.createInvitation(
              byUserId: lea, minorId: lea, adultKind: AdultKind.trustedAdult),
          throwsA(isA<FamilyError>()
              .having((e) => e.code, 'code', 'rate_limited')));
    });

    test('usurpation : identité non vérifiée => activation refusée', () {
      final s = setup();
      final inv = s.reg.createInvitation(
          byUserId: lea, minorId: lea, adultKind: AdultKind.legalGuardian);
      final a = s.reg.acceptInvitation(
          invitationId: inv.invitation.id, code: inv.code, byUserId: stranger);
      expect(
          () => s.reg.confirm(a.id, byUserId: lea),
          throwsA(
              isA<FamilyError>().having((e) => e.code, 'code', 'identity')));
      expect(s.reg.association(a.id)!.isActive, isFalse);
    });

    test('vérification des rôles', () {
      final s = setup();
      final inv = s.reg.createInvitation(
          byUserId: lea, minorId: lea, adultKind: AdultKind.legalGuardian);
      expect(
          () => s.reg.acceptInvitation(
              invitationId: inv.invitation.id, code: inv.code, byUserId: aunt),
          throwsA(isA<FamilyError>().having((e) => e.code, 'code', 'role')));
      expect(
          () => s.reg.createInvitation(
              byUserId: admin,
              minorId: lea,
              adultKind: AdultKind.legalGuardian),
          throwsA(isA<AuthorizationError>()));
    });

    test('pas d\'association cachée : le mineur doit confirmer et voit tout',
        () {
      final s = setup();
      final inv = s.reg.createInvitation(
          byUserId: parent, minorId: lea, adultKind: AdultKind.legalGuardian);
      expect(
          () => s.reg.acceptInvitation(
              invitationId: inv.invitation.id,
              code: inv.code,
              byUserId: otherParent),
          throwsA(isA<FamilyError>()),
          reason: 'seul le mineur peut accepter');
      final a = s.reg.acceptInvitation(
          invitationId: inv.invitation.id, code: inv.code, byUserId: lea);
      expect(s.reg.associationsOf(lea, requesterId: lea).map((x) => x.id),
          contains(a.id));
      expect(s.reg.associationsOf(lea, requesterId: aunt), isEmpty);
    });

    test('plusieurs adultes, adulte alternatif, révocation par l\'enfant', () {
      final s = setup();
      final p = link(s.reg, lea, parent, AdultKind.legalGuardian);
      final t = link(s.reg, lea, aunt, AdultKind.trustedAdult);
      expect(s.reg.activeAdultsOf(lea).first.id, p.id);
      s.reg.setPreferredAdult(lea, t.id);
      expect(s.reg.activeAdultsOf(lea).first.id, t.id);
      s.reg.revoke(p.id, byUserId: lea);
      expect(s.reg.activeAdultsOf(lea).map((a) => a.id), [t.id]);
      expect(() => s.reg.revoke(t.id, byUserId: stranger),
          throwsA(isA<AuthorizationError>()));
      expect(jsonEncode([for (final e in s.reg.audit) e.toJson()]),
          isNot(contains('message')));
    });
  });

  group('Profils et principes verrouillés', () {
    test('principes fondamentaux non désactivables', () {
      final p = ProtectionSettings.defaults(ProtectionProfile.child);
      p.validate();
      expect(
          () => p.copyWith(principles: {LockedPrinciple.helpAlwaysAvailable}),
          throwsArgumentError);
      expect(() => p.copyWith(alertRetentionDays: 365), throwsArgumentError);
      for (final prof in ProtectionProfile.values) {
        ProtectionSettings.defaults(prof).validate();
      }
    });
  });

  group('Service d\'alertes', () {
    ({
      AlertService svc,
      InMemoryAlertTransport transport,
      InAppNotificationChannel inbox,
      FamilyRegistry reg,
      Clock clock
    }) svc() {
      final s = setup();
      final transport = InMemoryAlertTransport();
      final inbox = InAppNotificationChannel();
      final svc = AlertService(
          registry: s.reg,
          transport: transport,
          notifications: NotificationHub([inbox]),
          now: s.clock.now);
      return (
        svc: svc,
        transport: transport,
        inbox: inbox,
        reg: s.reg,
        clock: s.clock
      );
    }

    test('alerte minimisée, chiffrée, notification générique', () async {
      final x = svc();
      link(x.reg, lea, parent, AdultKind.legalGuardian);
      final r = await x.svc.raise(minorId: lea, decision: critical);
      expect(r.single.status, AlertLifecycle.delivered);
      final payload = x.transport.sent.single.payload;
      expect(payload.keys.toSet(), MinimalAlert.allowedKeys);
      expect(GuardianPrivacyFilter.findLeaks(payload), isEmpty);
      final n = x.inbox.inbox.single.$2;
      expect(GenericNotification.allowedBodies, contains(n.body));
      expect(n.body, isNot(contains('anipulation')));
    });

    test('pas d\'alerte hors démonstration (version expérimentale)', () async {
      final x = svc();
      expect(() => x.svc.raise(minorId: '@vrai:matrix.org', decision: critical),
          throwsA(isA<AlertServiceError>()));
    });

    test('pas d\'alerte sans décision TRUSTED_ADULT_ALERT', () async {
      final x = svc();
      link(x.reg, lea, parent, AdultKind.legalGuardian);
      final r = await x.svc.raise(
          minorId: lea,
          decision: const GuardianDecision(
              action: ProtectiveAction.offerHelp, categories: {}));
      expect(r, isEmpty);
      expect(x.transport.sent, isEmpty);
    });

    test(
        'responsable impliqué : jamais destinataire, routage vers l\'alternatif',
        () async {
      final x = svc();
      link(x.reg, lea, parent, AdultKind.legalGuardian);
      link(x.reg, lea, aunt, AdultKind.trustedAdult);
      final r = await x.svc
          .raise(minorId: lea, decision: critical, senderAdultId: parent);
      expect(r.single.recipientId, aunt);
      final x2 = svc();
      link(x2.reg, lea, parent, AdultKind.legalGuardian);
      expect(
          await x2.svc
              .raise(minorId: lea, decision: critical, senderAdultId: parent),
          isEmpty);
    });

    test('isolation : un parent ne voit pas l\'alerte d\'un autre enfant',
        () async {
      final x = svc();
      link(x.reg, lea, parent, AdultKind.legalGuardian);
      link(x.reg, tom, otherParent, AdultKind.legalGuardian);
      await x.svc.raise(minorId: tom, decision: critical);
      final p = x.reg.account(parent);
      expect(x.svc.alertsFor(p), isEmpty);
      final tomAlert =
          x.svc.alertsFor(x.reg.account(otherParent)).single['id'] as String;
      expect(
          () =>
              x.svc.updateStatus(tomAlert, AlertLifecycle.acknowledged, by: p),
          throwsA(isA<AuthorizationError>()));
      expect(() => x.svc.alertsFor(x.reg.account(admin)),
          throwsA(isA<AuthorizationError>()));
    });

    test('cycle de vie, contestation par l\'enfant, transitions interdites',
        () async {
      final x = svc();
      link(x.reg, lea, parent, AdultKind.legalGuardian);
      final id =
          (await x.svc.raise(minorId: lea, decision: critical)).single.alert.id;
      final p = x.reg.account(parent);
      final l = x.reg.account(lea);
      x.svc.updateStatus(id, AlertLifecycle.acknowledged, by: p);
      x.svc.updateStatus(id, AlertLifecycle.inProgress, by: p);
      expect(() => x.svc.updateStatus(id, AlertLifecycle.disputed, by: p),
          throwsA(isA<AuthorizationError>()));
      x.svc.updateStatus(id, AlertLifecycle.disputed, by: l);
      x.svc.updateStatus(id, AlertLifecycle.resolved, by: p);
      expect(() => x.svc.updateStatus(id, AlertLifecycle.delivered, by: p),
          throwsA(isA<AlertServiceError>()));
      expect(x.svc.alertsAbout(l).single['status'], 'resolved');
    });

    test('suppression définitive : alerte non récupérable', () async {
      final x = svc();
      link(x.reg, lea, parent, AdultKind.legalGuardian);
      final id =
          (await x.svc.raise(minorId: lea, decision: critical)).single.alert.id;
      x.svc.delete(id, by: x.reg.account(lea));
      expect(x.svc.alertsFor(x.reg.account(parent)), isEmpty);
      expect(
          () => x.svc.updateStatus(id, AlertLifecycle.acknowledged,
              by: x.reg.account(parent)),
          throwsA(isA<AlertServiceError>()
              .having((e) => e.code, 'code', 'deleted')));
    });

    test('révocation : l\'adulte perd l\'accès', () async {
      final x = svc();
      final a = link(x.reg, lea, parent, AdultKind.legalGuardian);
      await x.svc.raise(minorId: lea, decision: critical);
      x.reg.revoke(a.id, byUserId: lea);
      expect(x.svc.alertsFor(x.reg.account(parent)), isEmpty);
      expect(x.svc.purgeAssociation(a.id), 1);
    });

    test('expiration', () async {
      final x = svc();
      link(x.reg, lea, parent, AdultKind.legalGuardian);
      await x.svc.raise(
          minorId: lea, decision: critical, retention: const Duration(days: 1));
      x.clock.t = x.clock.t.add(const Duration(days: 2));
      expect(
          x.svc.alertsFor(x.reg.account(parent)).single['status'], 'expired');
      x.clock.t = x.clock.t.add(const Duration(days: 2));
      expect(x.svc.alertsFor(x.reg.account(parent)), isEmpty);
    });

    test('déduplication et limitation du volume', () async {
      final x = svc();
      link(x.reg, lea, parent, AdultKind.legalGuardian);
      await x.svc.raise(minorId: lea, decision: critical);
      final again = await x.svc.raise(minorId: lea, decision: critical);
      expect(again.single.occurrences, 2);
      expect(x.transport.sent.length, 1);
      const cats = [
        GuardianCategory.threat,
        GuardianCategory.violence,
        GuardianCategory.blackmail,
        GuardianCategory.sexualSolicitation,
        GuardianCategory.dangerousChallenge,
        GuardianCategory.selfHarmRisk,
      ];
      for (final c in cats) {
        await x.svc.raise(
            minorId: lea,
            decision: GuardianDecision(
                action: ProtectiveAction.trustedAdultAlert,
                categories: {c},
                severity: Severity.critical));
      }
      expect(x.svc.aggregateCounts()['pendingReview'] ?? 0, greaterThan(0));
    });

    test('administration technique : agrégats seulement', () async {
      final x = svc();
      link(x.reg, lea, parent, AdultKind.legalGuardian);
      await x.svc.raise(minorId: lea, decision: critical);
      final st = technicalStatus(
          requester: x.reg.account(admin),
          alerts: x.svc,
          notifications: NotificationHub([x.inbox]));
      final text = jsonEncode(st.data);
      expect(text, isNot(contains('safelink.localhost')));
      expect(text, isNot(contains('alert-')));
      expect(
          () => technicalStatus(
              requester: x.reg.account(parent),
              alerts: x.svc,
              notifications: NotificationHub([])),
          throwsA(isA<AuthorizationError>()));
    });
  });
}
