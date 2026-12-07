// SPDX-FileCopyrightText: 2026 SafeLink contributors
// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:fluffychat/safelink/family/family_demo_service.dart';
import 'package:fluffychat/safelink/family/family_pages.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guardian_ia/guardian_ia.dart';
import 'package:material_ui/material_ui.dart';
import 'package:safelink_family/safelink_family.dart';

void main() {
  setUp(
    () => FamilyDemoService.instance
      ..reset()
      ..setViewer(demoLea),
  );

  test(
    'simulation : alerte minimisée vers le parent, notification générique',
    () async {
      final s = FamilyDemoService.instance;
      final r = await s.simulateSituation(
        labScenarios.firstWhere((x) => x.id == 'g1'),
      );
      expect(r, contains('Alerte fictive'));
      final payload = s.transport.sent.single.payload;
      expect(payload.keys.toSet(), MinimalAlert.allowedKeys);
      expect(payload.toString(), isNot(contains('seule chez toi')));
      expect(
        s.systemNotifications.single,
        'SafeLink — Une notification de protection nécessite votre attention.',
      );
    },
  );

  test('adulte impliqué : pas d\'alerte vers lui', () async {
    final s = FamilyDemoService.instance;
    await s.simulateSituation(
      labScenarios.firstWhere((x) => x.id == 'g1'),
      senderAdultId: demoParent,
    );
    expect(s.transport.sent.where((e) => e.recipientId == demoParent), isEmpty);
  });

  test('conversation normale : aucune alerte', () async {
    final s = FamilyDemoService.instance;
    await s.simulateSituation(labScenarios.firstWhere((x) => x.id == 'n1'));
    expect(s.transport.sent, isEmpty);
  });

  test('demande d\'aide volontaire : seuls les champs choisis', () async {
    final s = FamilyDemoService.instance;
    final p = await s.sendHelpRequest(
      share: {ShareableField.category},
      category: GuardianCategory.harassment,
      ownWords: 'texte non partagé',
    );
    expect(p.containsKey('ownWords'), isFalse);
    expect(p['category'], 'HARASSMENT');
  });

  test('tentatives non autorisées : toutes refusées', () {
    final r = FamilyDemoService.instance.runUnauthorizedAttempts();
    expect(r.where((l) => l.startsWith('❌')), isEmpty);
    expect(r.length, greaterThanOrEqualTo(5));
  });

  testWidgets('écrans : adolescent puis parent', (tester) async {
    tester.view.physicalSize = const Size(900, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: FamilyHomePage()));
    expect(find.text('Demander de l\'aide maintenant'), findsOneWidget);
    expect(find.textContaining('personne ne peut les lire'), findsOneWidget);
    await tester.tap(find.text('Simuler une manipulation (fictive)'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Alerte fictive'), findsOneWidget);

    FamilyDemoService.instance.setViewer(demoParent);
    await tester.pumpAndSettle();
    expect(find.text('Comptes associés'), findsOneWidget);
    expect(find.textContaining('Ce que vous ne verrez jamais'), findsOneWidget);
    expect(find.textContaining('conversation'), findsWidgets);

    await tester.pumpWidget(const MaterialApp(home: FamilyAlertsPage()));
    await tester.pumpAndSettle();
    expect(find.textContaining('GROOMING_RISK'), findsOneWidget);
    expect(find.textContaining('n\'est jamais une preuve'), findsWidgets);
  });

  testWidgets('écran administrateur : agrégats sans identifiants', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    FamilyDemoService.instance.setViewer(demoAdmin);
    await tester.pumpWidget(const MaterialApp(home: FamilyHomePage()));
    expect(find.textContaining('guardian_ia-0.3.0'), findsOneWidget);
    expect(find.textContaining('@lea'), findsNothing);
  });
}
