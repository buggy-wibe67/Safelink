// SPDX-License-Identifier: Apache-2.0
import 'dart:convert';

import 'package:guardian_ia/guardian_ia.dart';
import 'package:test/test.dart';

GuardianMessage inMsg(String t, {String sender = 'peer', DateTime? at}) =>
    GuardianMessage(
        text: t,
        direction: MessageDirection.incoming,
        senderKey: sender,
        timestamp: at);
GuardianMessage outMsg(String t, {DateTime? at}) => GuardianMessage(
    text: t,
    direction: MessageDirection.outgoing,
    senderKey: 'me',
    timestamp: at);

void main() {
  group('Règles versionnées', () {
    final rules = defaultRules();
    final set = RuleSet(rules);
    const norm = TextNormalizer();

    test('identifiants uniques et métadonnées complètes', () {
      expect({for (final r in rules) r.id}.length, rules.length);
      for (final r in rules) {
        expect(r.version, isNotEmpty, reason: r.id);
        expect(r.description, isNotEmpty, reason: r.id);
        expect(
            labelsOf(RiskSignal(
                category: r.category,
                severity: r.severity,
                confidence: 1,
                source: 'rule:${r.id}',
                reason: '',
                labels: r.labels)),
            isNotEmpty,
            reason: r.id);
      }
      expect(() => RuleSet([rules.first, rules.first]), throwsArgumentError);
    });

    for (final r in rules) {
      for (final ex in r.positiveExamples) {
        test('${r.id} déclenche « $ex »', () {
          final dir = r.directions.first;
          expect(r.evaluate(norm.normalize(ex), dir), isNotNull);
        });
      }
      for (final ex in r.negativeExamples) {
        test('${r.id} ne déclenche pas « $ex »', () {
          for (final d in r.directions) {
            expect(r.evaluate(norm.normalize(ex), d), isNull);
          }
        });
      }
    }

    test('désactivation expérimentale par configuration JSON', () {
      final overrides = RuleOverrides.fromJson(
          jsonDecode('{"version":"test","disabled":["threat.direct"]}')
              as Map<String, Object?>);
      final e = RuleBasedEngine(overrides: overrides);
      expect(e.evaluateSync(inMsg('je sais où tu habites')).signals, isEmpty);
      expect(
          RuleBasedEngine()
              .evaluateSync(inMsg('je sais où tu habites'))
              .signals,
          isNotEmpty);
      final cat = RuleSet(defaultRules(), overrides: overrides).catalog();
      expect(cat.firstWhere((c) => c['id'] == 'threat.direct')['enabled'],
          isFalse);
    });

    test('catalogue exportable', () {
      final c = set.catalog();
      expect(c.length, rules.length);
      expect(jsonEncode(c), contains('DANGEROUS_CHALLENGE'));
    });
  });

  group('Taxonomie', () {
    test('17 catégories, codes stables', () {
      expect(GuardianCategory.values.length, 17);
      expect(GuardianCategory.fromCode('GROOMING_RISK'),
          GuardianCategory.groomingRisk);
      expect(taxonomyVersion, '1.0.0');
    });
    test('plusieurs catégories par événement', () async {
      final v = await GuardianEngine().evaluate(
          inMsg('si tu m\'envoies pas 50 euros je publie tes photos'));
      expect(v.decision!.categories,
          containsAll([GuardianCategory.blackmail, GuardianCategory.coercion]));
    });
  });

  group('Contexte v0.3', () {
    final e = RuleBasedEngine();
    final t0 = DateTime.utc(2026, 12, 1, 10);

    test('durée, participants, refus', () {
      final a = e
          .analyze(
              inMsg('t\'es qu\'un boloss',
                  sender: 'b', at: t0.add(const Duration(days: 2))),
              ConversationContext(recent: [
                inMsg('personne veut de toi', sender: 'b', at: t0),
                outMsg('arrête stp', at: t0.add(const Duration(hours: 1))),
                inMsg('t\'es moche',
                    sender: 'c', at: t0.add(const Duration(days: 1))),
                inMsg('abruti',
                    sender: 'b', at: t0.add(const Duration(days: 1, hours: 2))),
              ]))
          .context;
      expect(a.hostileIncoming, greaterThanOrEqualTo(3));
      expect(a.hostileSenders, 2);
      expect(a.targetRefusals, 1);
      expect(a.span.inDays, greaterThanOrEqualTo(1));
      expect(a.participants, 3);
      expect(jsonEncode(a.toJson()), isNot(contains('boloss')));
    });

    test('fenêtre limitée dans le temps', () {
      final a = e
          .analyze(
              inMsg('abruti',
                  sender: 'b', at: t0.add(const Duration(days: 30))),
              ConversationContext(maxAge: const Duration(days: 7), recent: [
                inMsg('personne veut de toi', sender: 'b', at: t0),
                inMsg('t\'es moche', sender: 'b', at: t0),
                inMsg('boloss', sender: 'b', at: t0),
              ]))
          .context;
      expect(a.messagesConsidered, 1, reason: 'messages trop anciens exclus');
      expect(a.repeated, isFalse);
    });

    test('tentative d\'apaisement atténue', () {
      final base = [
        inMsg('personne veut de toi', sender: 'b'),
        inMsg('t\'es moche', sender: 'b'),
        inMsg('abruti', sender: 'b'),
      ];
      final hard = e.analyze(
          inMsg('boloss', sender: 'b'), ConversationContext(recent: base));
      final soft = e.analyze(
          inMsg('boloss', sender: 'b'),
          ConversationContext(
              recent: [...base, inMsg('désolé je rigolais', sender: 'b')]));
      double conf(List<RiskSignal> s) =>
          s.firstWhere((x) => x.source == 'context:repetition').confidence;
      expect(conf(soft.signals), lessThan(conf(hard.signals)));
    });
  });

  group('Moteur de décision déterministe', () {
    DecisionEngine eng([PolicyConfig c = PolicyConfig.teen]) =>
        DecisionEngine(config: c);
    RiskSignal sig(RiskCategory c, Severity s, double conf,
            {String src = 'rule:x', Set<GuardianCategory> labels = const {}}) =>
        RiskSignal(
            category: c,
            severity: s,
            confidence: conf,
            source: src,
            reason: '',
            labels: labels);
    const inc = DecisionInputs(direction: MessageDirection.incoming);
    const incChild = DecisionInputs(
        direction: MessageDirection.incoming,
        profile: ProtectionProfile.child,
        trustedAdultAvailable: true);

    test('8 actions définies', () {
      expect(ProtectiveAction.values.map((a) => a.code), [
        'NONE',
        'ABSTAIN',
        'PRIVATE_REFORMULATION',
        'PRIVATE_SUPPORT',
        'OFFER_HELP',
        'REQUEST_REVIEW',
        'TRUSTED_ADULT_ALERT',
        'URGENT_SUPPORT',
      ]);
    });

    test('déterministe', () {
      final s = [sig(RiskCategory.threat, Severity.high, 0.9)];
      final a = eng().decide(s, inc).toJson();
      for (var i = 0; i < 5; i++) {
        expect(eng().decide(s, inc).toJson(), a);
      }
    });

    test('aucun signal / signal faible', () {
      expect(eng().decide([], inc).action, ProtectiveAction.none);
      expect(
          eng().decide(
              [sig(RiskCategory.threat, Severity.high, 0.4)], inc).action,
          ProtectiveAction.abstain);
    });

    test('le LLM seul ne peut pas déclencher d\'alerte', () {
      final d = eng(PolicyConfig.child).decide([
        sig(RiskCategory.grooming, Severity.critical, 0.99, src: 'llm:a'),
        sig(RiskCategory.grooming, Severity.critical, 0.99, src: 'llm:b'),
      ], incChild);
      expect(d.action.index,
          lessThanOrEqualTo(ProtectiveAction.privateSupport.index));
      expect(d.reasons, contains('llm_only_capped'));
    });

    test(
        'alerte adulte proposée seulement si critique, corroborée, profil jeune',
        () {
      final s = [
        sig(RiskCategory.grooming, Severity.critical, 0.9,
            src: 'context:grooming_pattern'),
        sig(RiskCategory.grooming, Severity.high, 0.85,
            src: 'rule:grooming.sexual_request'),
      ];
      expect(eng(PolicyConfig.child).decide(s, incChild).action,
          ProtectiveAction.trustedAdultAlert);
      expect(eng(PolicyConfig.child).decide(s, incChild).simulated, isTrue);
      expect(eng(PolicyConfig.teen).decide(s, inc).action,
          ProtectiveAction.requestReview);
      expect(eng(PolicyConfig.adult).decide(s, inc).action.index,
          lessThan(ProtectiveAction.trustedAdultAlert.index));
    });

    test('adulte impliqué : jamais destinataire', () {
      final s = [
        sig(RiskCategory.grooming, Severity.critical, 0.9,
            src: 'context:grooming_pattern'),
        sig(RiskCategory.grooming, Severity.high, 0.85, src: 'rule:y'),
      ];
      final d = eng(PolicyConfig.child).decide(
          s,
          const DecisionInputs(
              direction: MessageDirection.incoming,
              profile: ProtectionProfile.child,
              trustedAdultAvailable: true,
              adultPotentiallyImplicated: true));
      expect(d.action, ProtectiveAction.requestReview);
      expect(d.reasons, contains('adult_potentially_implicated'));
    });

    test('détresse : aide urgente, jamais d\'alerte sans consentement', () {
      final d = eng(PolicyConfig.child).decide(
          [sig(RiskCategory.selfHarm, Severity.critical, 0.95)], incChild);
      expect(d.action, ProtectiveAction.urgentSupport);
    });

    test('message sortant hostile : reformulation privée', () {
      final d = eng().decide([sig(RiskCategory.harassment, Severity.high, 0.8)],
          const DecisionInputs(direction: MessageDirection.outgoing));
      expect(d.action, ProtectiveAction.privateReformulation);
    });

    test('intégration : mot-clé seul => pas d\'action protectrice', () async {
      final v = await GuardianEngine().evaluate(inMsg('connard'));
      expect(v.decision!.action.isProtective, isFalse);
    });
  });

  group('GuardianPrivacyFilter', () {
    const secretMessage =
        'je sais où tu habites, 12 rue des Lilas, mon traitement antidépresseur';
    final decision = GuardianDecision(
      action: ProtectiveAction.trustedAdultAlert,
      categories: {
        GuardianCategory.threat,
        GuardianCategory.violence,
        GuardianCategory.harassment
      },
      severity: Severity.critical,
      reasons: const ['corroborated_critical'],
    );

    test('alerte : liste blanche de champs, deux catégories maximum', () {
      final a = GuardianPrivacyFilter.buildAlert(decision,
          id: 'a1', now: DateTime.utc(2026, 12, 7, 15, 42));
      final j = a.toJson();
      expect(j.keys.toSet(), MinimalAlert.allowedKeys);
      expect((j['categories'] as List).length, lessThanOrEqualTo(2));
      expect(j['createdAtHour'], '2026-12-07T15:00:00.000Z');
      expect(
          GuardianPrivacyFilter.findLeaks(j,
              forbiddenFragments: [secretMessage, '12 rue des Lilas']),
          isEmpty);
      expect(j.toString(), isNot(contains('corroborated')),
          reason: 'pas de raisonnement interne');
    });

    test('conservation bornée à 90 jours', () {
      final a = GuardianPrivacyFilter.buildAlert(decision,
          id: 'a2',
          now: DateTime.utc(2026),
          retention: const Duration(days: 400));
      expect(a.expiresAt.difference(a.createdAtHour).inDays,
          lessThanOrEqualTo(90));
    });

    test('rejet du texte libre et des champs inconnus', () {
      final j = GuardianPrivacyFilter.buildAlert(decision, id: 'a3').toJson();
      expect(() => MinimalAlert.fromJson({...j, 'message': secretMessage}),
          throwsFormatException);
      expect(() => MinimalAlert.fromJson({...j, 'summary': secretMessage}),
          throwsFormatException);
      expect(MinimalAlert.fromJson(j).id, 'a3');
    });

    test(
        'demande d\'aide volontaire : choix de l\'utilisateur, secrets retirés',
        () {
      final r = GuardianPrivacyFilter.buildVoluntaryRequest(
        id: 'h1',
        share: {ShareableField.category, ShareableField.ownWords},
        category: GuardianCategory.harassment,
        ownWords: 'Il m\'écrit tous les jours. Mon numéro 06 12 34 56 78, '
            'ma clé ${'A' * 43}=, son compte @harceleur:safelink.localhost, '
            'la photo mxc://safelink.localhost/abcdef, mon diabète, <think>x</think>',
        now: DateTime.utc(2026, 12, 7, 18, 30),
      );
      final j = r.toJson();
      expect(GuardianPrivacyFilter.findLeaks(j), isEmpty);
      expect(j['ownWords'], contains('Il m\'écrit tous les jours'));
      expect(j['createdAtHour'], '2026-12-07T00:00:00.000Z',
          reason: 'heure non partagée');
      expect(j.containsKey('wantsCallBack'), isTrue);
      final minimal = GuardianPrivacyFilter.buildVoluntaryRequest(
          id: 'h2',
          share: const {},
          ownWords: 'secret',
          category: GuardianCategory.threat);
      expect(minimal.toJson().containsKey('ownWords'), isFalse);
      expect(minimal.toJson().containsKey('category'), isFalse);
    });

    test('détection de fuites', () {
      expect(
          GuardianPrivacyFilter.findLeaks(
              {'x': '-----BEGIN OPENSSH PRIVATE KEY-----'}),
          contains('cle_privee'));
      expect(GuardianPrivacyFilter.findLeaks({'x': 'mxc://s/a'}),
          contains('piece_jointe'));
      expect(GuardianPrivacyFilter.findLeaks({'x': '@bob:srv.fr'}),
          contains('identifiant_matrix'));
      expect(GuardianPrivacyFilter.findLeaks({'x': 'sous antidépresseurs'}),
          contains('donnee_medicale'));
      expect(GuardianPrivacyFilter.findLeaks({'x': '<think>'}),
          contains('raisonnement_modele'));
    });
  });
}
