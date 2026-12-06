// SPDX-FileCopyrightText: 2026 SafeLink contributors
// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:fluffychat/config/setting_keys.dart';
import 'package:fluffychat/safelink/guardian/guardian_service.dart';
import 'package:fluffychat/safelink/guardian/matrix_bridge.dart';
import 'package:fluffychat/safelink/guardian/ui/guardian_demo_page.dart';
import 'package:fluffychat/safelink/guardian/ui/parental_demo_page.dart';
import 'package:fluffychat/safelink/safelink_config.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guardian_ia/guardian_ia.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await AppSettings.init(loadWebConfigFile: false);
  });

  group('Configuration SafeLink', () {
    test('identité et serveur privé par défaut', () {
      expect(AppSettings.applicationName.value, 'SafeLink');
      expect(AppSettings.defaultHomeserver.value, SafeLinkConfig.homeserver);
      expect(AppSettings.pushNotificationsGatewayUrl.value, isEmpty);
      expect(AppSettings.checkForUpdates.value, isFalse);
      expect(SafeLinkConfig.disablePublicServerList, isTrue);
    });
  });

  group('GuardianService', () {
    test('désactivé par défaut', () {
      final s = GuardianService.instance.settings;
      expect(s.analysisEnabled, isFalse);
      expect(s.demoMode, isFalse);
      expect(GuardianService.instance.isActive(null), isFalse);
    });

    test('comptes de démonstration uniquement', () {
      expect(
        MatrixGuardianBridge.serverName('@lea:safelink.localhost'),
        'safelink.localhost',
      );
      expect(
        SafeLinkConfig.demoServerNames.contains(
          MatrixGuardianBridge.serverName('@lea:matrix.org'),
        ),
        isFalse,
      );
    });

    test('réglages persistés, verdicts jamais écrits', () async {
      final service = GuardianService.instance;
      await service.updateSettings(
        service.settings.copyWith(demoMode: true, analysisEnabled: true),
      );
      await service.updateProfile(ProtectionProfile.child);
      final keys = AppSettings.store.getKeys();
      expect(
        keys,
        containsAll(['safelink.guardian.privacy', 'safelink.guardian.profile']),
      );
      for (final k in keys.where((k) => k.startsWith('safelink.'))) {
        final v = AppSettings.store.get(k).toString();
        expect(v.contains('signals'), isFalse, reason: k);
      }
      await service.updateSettings(const PrivacySettings());
    });
  });

  testWidgets('écran de démonstration : verdicts et explications', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: GuardianDemoPage()));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Harcèlement répété'), 300);
    expect(find.text('Harcèlement répété'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Chantage'), 300);
    expect(find.textContaining('Protection'), findsWidgets);
    expect(find.textContaining('Vous êtes en sécurité'), findsNothing);
  });

  testWidgets('espace adulte de confiance : association et révocation', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: ParentalDemoPage()));
    await tester.tap(find.text('Associer le parent (principal)'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Statut : active'), findsOneWidget);
    expect(find.textContaining('Le contenu des messages'), findsOneWidget);
    await tester.tap(find.text('Révoquer'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Statut : revoked'), findsOneWidget);
  });
}
