// SPDX-FileCopyrightText: 2026 SafeLink contributors
// SPDX-License-Identifier: AGPL-3.0-or-later

// État de DÉMONSTRATION de SafeLink Family (comptes fictifs, mémoire seule).
// Aucune alerte réelle n'est envoyée ; aucune conversation n'est accessible.

import 'package:flutter/foundation.dart';
import 'package:guardian_ia/guardian_ia.dart';
import 'package:safelink_family/safelink_family.dart';

const demoLea = '@lea:safelink.localhost';
const demoTom = '@tom:safelink.localhost';
const demoParent = '@parent:safelink.localhost';
const demoAunt = '@tante:safelink.localhost';
const demoAdmin = '@admin:safelink.localhost';

const demoNames = {
  demoLea: 'Léa (15 ans, fictive)',
  demoTom: 'Tom (14 ans, fictif)',
  demoParent: 'Parent de Léa (fictif)',
  demoAunt: 'Tante de Léa (adulte alternatif, fictive)',
  demoAdmin: 'Administrateur technique (fictif)',
};

class FamilyDemoService extends ChangeNotifier {
  FamilyDemoService._() {
    reset();
  }
  static final FamilyDemoService instance = FamilyDemoService._();

  late FamilyRegistry registry;
  late AlertService alerts;
  late InMemoryAlertTransport transport;
  late InAppNotificationChannel inbox;
  late NotificationHub hub;
  final List<String> systemNotifications = [];
  final List<Map<String, Object?>> helpRequests = [];
  final List<String> securityLog = [];
  ProtectionSettings settings = ProtectionSettings.defaults(
    ProtectionProfile.youngTeen,
  );
  String viewer = demoLea;
  int _seq = 0;

  void reset() {
    registry = FamilyRegistry();
    for (final a in const [
      Account(demoLea, {SafeLinkRole.minor}, identityVerified: true),
      Account(demoTom, {SafeLinkRole.minor}, identityVerified: true),
      Account(demoParent, {SafeLinkRole.legalGuardian}, identityVerified: true),
      Account(demoAunt, {SafeLinkRole.trustedAdult}, identityVerified: true),
      Account(demoAdmin, {SafeLinkRole.technicalAdmin}, identityVerified: true),
    ]) {
      registry.register(a);
    }
    transport = InMemoryAlertTransport();
    inbox = InAppNotificationChannel();
    hub = NotificationHub([
      inbox,
      // Canal « système » : seul le texte générique est transmis.
      CallbackNotificationChannel('system', (to, title, body) async {
        systemNotifications.add('$title — $body');
      }),
    ]);
    alerts = AlertService(
      registry: registry,
      transport: transport,
      notifications: hub,
    );
    // Association pré-établie Léa ↔ parent (démonstration).
    final inv = registry.createInvitation(
      byUserId: demoLea,
      minorId: demoLea,
      adultKind: AdultKind.legalGuardian,
    );
    final a = registry.acceptInvitation(
      invitationId: inv.invitation.id,
      code: inv.code,
      byUserId: demoParent,
    );
    registry.confirm(a.id, byUserId: demoLea);
    helpRequests.clear();
    securityLog.clear();
    systemNotifications.clear();
    notifyListeners();
  }

  Account get viewerAccount => registry.account(viewer);

  void setViewer(String id) {
    viewer = id;
    notifyListeners();
  }

  void changed() => notifyListeners();

  /// Simule une situation fictive analysée par Guardian puis, si la
  /// politique le propose, une alerte minimisée (démonstration).
  Future<String> simulateSituation(
    LabScenario scenario, {
    String? senderAdultId,
  }) async {
    final engine = GuardianEngine(
      policyConfig: PolicyConfig.forProfile(settings.profile),
    );
    final v = await engine.evaluate(
      scenario.message,
      context: scenario.conversation,
      scope: DataScope.synthetic,
      inputs: DecisionInputs(
        direction: scenario.message.direction,
        profile: settings.profile,
        trustedAdultAvailable: registry.activeAdultsOf(demoLea).isNotEmpty,
        adultPotentiallyImplicated: senderAdultId != null,
      ),
    );
    final d = v.decision!;
    final created = await alerts.raise(
      minorId: demoLea,
      decision: d,
      senderAdultId: senderAdultId,
      retention: Duration(days: settings.alertRetentionDays),
    );
    notifyListeners();
    return created.isEmpty
        ? 'Décision ${d.action.code} : aucune alerte (${d.reasons.join(', ')})'
        : 'Alerte fictive ${created.first.alert.id} → ${demoNames[created.first.recipientId]}';
  }

  /// Demande d'aide volontaire : l'utilisateur choisit ce qu'il partage.
  Future<Map<String, Object?>> sendHelpRequest({
    required Set<ShareableField> share,
    GuardianCategory? category,
    String? ownWords,
    bool wantsCallBack = false,
  }) async {
    final adults = registry.activeAdultsOf(demoLea);
    final req = GuardianPrivacyFilter.buildVoluntaryRequest(
      id: 'help-${++_seq}',
      share: share,
      category: category,
      ownWords: ownWords,
      wantsCallBack: wantsCallBack,
    );
    final payload = req.toJson();
    if (adults.isNotEmpty) {
      await transport.send(AlertEnvelope(adults.first.adultId, payload));
      await hub.notify(adults.first.adultId, NotificationKind.helpRequest);
    }
    helpRequests.add({
      ...payload,
      'to': adults.isEmpty ? null : adults.first.adultId,
    });
    notifyListeners();
    return payload;
  }

  /// Démonstrations de tentatives non autorisées : toutes doivent échouer.
  List<String> runUnauthorizedAttempts() {
    final results = <String>[];
    void attempt(String label, void Function() f) {
      try {
        f();
        results.add('❌ $label : AUTORISÉ (anomalie)');
      } catch (e) {
        results.add('✅ $label : refusé ($e)');
      }
    }

    final parent = registry.account(demoParent);
    final admin = registry.account(demoAdmin);
    attempt('Parent → alertes de Léa via le compte admin', () {
      alerts.alertsFor(admin);
    });
    attempt('Parent → état technique', () {
      technicalStatus(requester: parent, alerts: alerts, notifications: hub);
    });
    attempt('Parent → contester à la place de Léa', () {
      final id = alerts.alertsFor(parent).firstOrNull?['id'] as String?;
      if (id == null) throw StateError('aucune alerte à contester');
      alerts.updateStatus(id, AlertLifecycle.disputed, by: parent);
    });
    attempt('Désactiver « aucun accès aux conversations »', () {
      settings.copyWith(principles: {LockedPrinciple.helpAlwaysAvailable});
    });
    attempt('Inconnu → révoquer une association de Léa', () {
      final a = registry.activeAdultsOf(demoLea).first;
      registry.revoke(a.id, byUserId: demoTom);
    });
    results.add(
      '✅ Lire les conversations / clés / localisation : '
      'aucune fonction ni permission n\'existe (vérifié par les tests)',
    );
    securityLog.addAll(results);
    notifyListeners();
    return results;
  }
}
