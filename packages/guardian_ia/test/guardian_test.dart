import 'dart:convert';

import 'package:guardian_ia/guardian_ia.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:test/test.dart';

GuardianMessage inMsg(String t) =>
    GuardianMessage(text: t, direction: MessageDirection.incoming);
GuardianMessage outMsg(String t) =>
    GuardianMessage(text: t, direction: MessageDirection.outgoing);

void main() {
  group('TextNormalizer', () {
    const n = TextNormalizer();

    test('minuscules, accents, espaces', () {
      expect(n.normalize('  Ça VA   Très Bien ').normalized, 'ca va tres bien');
    });

    test('leetspeak et répétitions', () {
      expect(n.normalize('c0nn4rd').normalized, 'connard');
      expect(n.normalize('nuuuuul').normalized, 'nul');
      // Les doubles lettres légitimes sont conservées.
      expect(n.normalize('connard').normalized, 'connard');
    });

    test('caractères invisibles et pleine chasse', () {
      expect(n.normalize('su​ici‍de').normalized, 'suicide');
      expect(n.normalize('ｓｕｉｃｉｄｅ').normalized, 'suicide');
    });

    test('forme compacte pour lettres espacées', () {
      expect(n.normalize('s.u.i.c.i.d.e').compact, 'suicide');
    });

    test('forData conserve les chiffres', () {
      expect(n.normalize('Appelle le 06 12 34 56 78').forData,
          'appelle le 06 12 34 56 78');
    });
  });

  group('Règles par défaut', () {
    final engine = RuleEngine(defaultFrenchRules());
    Set<RiskCategory> cats(GuardianMessage m) =>
        engine.evaluate(m).map((s) => s.category).toSet();

    test('message anodin', () {
      expect(cats(inMsg('Salut, on se voit demain au foot ?')), isEmpty);
    });

    test('pas de faux positif sur sous-chaîne', () {
      // « pute » ne doit pas matcher dans « disputé » / « réputation ».
      expect(cats(inMsg('Le match était très disputé, bonne réputation')),
          isEmpty);
    });

    test('détresse malgré contournement', () {
      expect(cats(outMsg("j'ai env1e de m0urir")),
          contains(RiskCategory.selfHarm));
      expect(cats(outMsg('s u i c i d e')), contains(RiskCategory.selfHarm));
    });

    test('manipulation (grooming) uniquement en entrée', () {
      const t = "C'est notre secret, ne le dis pas à tes parents";
      expect(cats(inMsg(t)), contains(RiskCategory.grooming));
      expect(cats(outMsg(t)), isNot(contains(RiskCategory.grooming)));
    });

    test('données personnelles sortantes', () {
      expect(cats(outMsg('mon num : 06 12 34 56 78')),
          contains(RiskCategory.personalData));
      expect(cats(outMsg('+33 6 12 34 56 78')),
          contains(RiskCategory.personalData));
      expect(cats(outMsg('écris à toto.dupont@example.fr')),
          contains(RiskCategory.personalData));
      expect(cats(outMsg("j'habite au 12 rue des Lilas")),
          contains(RiskCategory.personalData));
      expect(cats(outMsg('FR76 3000 6000 0112 3456 7890 189')),
          contains(RiskCategory.personalData));
    });

    test('menace', () {
      expect(
          cats(inMsg('Je sais où tu habites')), contains(RiskCategory.threat));
    });
  });

  group('Règles configurables', () {
    test('fromConfig construit termes et motifs', () {
      final rules = RuleEngine.fromConfig([
        {
          'id': 'custom.t',
          'type': 'terms',
          'category': 'scam',
          'severity': 'high',
          'terms': ['bitcoin gratuit'],
        },
        {
          'id': 'custom.p',
          'type': 'pattern',
          'category': 'personalData',
          'severity': 'low',
          'pattern': r'\bcode postal \d{5}\b',
          'directions': ['outgoing'],
        },
      ]);
      final e = RuleEngine(rules);
      expect(e.evaluate(inMsg('BITCOIN GRATUIT ici')).single.source,
          'rule:custom.t');
      expect(e.evaluate(inMsg('code postal 75001')), isEmpty);
      expect(e.evaluate(outMsg('code postal 75001')), hasLength(1));
    });

    test('fromConfig rejette une valeur inconnue', () {
      expect(
          () => RuleEngine.fromConfig([
                {
                  'id': 'x',
                  'type': 'terms',
                  'category': 'nope',
                  'severity': 'low',
                  'terms': ['a']
                },
              ]),
          throwsFormatException);
    });
  });

  group('DecisionPolicy', () {
    RiskSignal sig(RiskCategory c, Severity s, [double conf = 0.9]) =>
        RiskSignal(
            category: c,
            severity: s,
            confidence: conf,
            source: 't',
            reason: '');

    test('aucun signal => allow', () {
      expect(const DecisionPolicy().decide([]).action, GuardianAction.allow);
    });

    test('confiance insuffisante ignorée', () {
      final v = const DecisionPolicy()
          .decide([sig(RiskCategory.threat, Severity.critical, 0.1)]);
      expect(v.action, GuardianAction.allow);
    });

    test('paliers par défaut', () {
      const p = DecisionPolicy();
      expect(p.decide([sig(RiskCategory.scam, Severity.low)]).action,
          GuardianAction.warn);
      expect(p.decide([sig(RiskCategory.scam, Severity.medium)]).action,
          GuardianAction.confirmOrHide);
      expect(p.decide([sig(RiskCategory.selfHarm, Severity.critical)]).action,
          GuardianAction.block);
    });

    test('profil enfant plus strict que profil adulte', () {
      final s = [sig(RiskCategory.threat, Severity.high)];
      expect(const DecisionPolicy(PolicyThresholds.child).decide(s).action,
          GuardianAction.block);
      expect(const DecisionPolicy(PolicyThresholds.adult).decide(s).action,
          GuardianAction.confirmOrHide);
    });

    test('catégorie toujours escaladée', () {
      final v = const DecisionPolicy(PolicyThresholds.child)
          .decide([sig(RiskCategory.grooming, Severity.low)]);
      expect(v.action, GuardianAction.confirmOrHide);
    });
  });

  group('OllamaAnalyzer', () {
    test('refuse tout hôte non local', () {
      for (final u in [
        'http://192.168.1.10:11434',
        'https://ollama.example.com',
        'http://10.0.0.1:11434',
      ]) {
        expect(() => OllamaAnalyzer(baseUri: Uri.parse(u)),
            throwsA(isA<NonLocalEndpointException>()));
      }
      for (final u in [
        'http://127.0.0.1:11434',
        'http://localhost:11434',
        'http://[::1]:11434',
      ]) {
        expect(() => OllamaAnalyzer(baseUri: Uri.parse(u)), returnsNormally);
      }
    });

    test('analyse une réponse valide et borne la confiance', () async {
      late Map<String, dynamic> sent;
      final client = MockClient((req) async {
        expect(req.url.host, '127.0.0.1');
        expect(req.url.path, '/api/chat');
        sent = jsonDecode(req.body) as Map<String, dynamic>;
        return http.Response(
            jsonEncode({
              'message': {
                'content': jsonEncode({
                  'signals': [
                    {
                      'category': 'threat',
                      'severity': 'high',
                      'confidence': 3,
                      'reason': 'menace'
                    },
                    {
                      'category': 'inconnue',
                      'severity': 'high',
                      'confidence': 0.9
                    },
                  ]
                })
              }
            }),
            200);
      });
      final a = OllamaAnalyzer(client: client, model: 'm');
      final out = await a.analyze(inMsg('texte'));
      expect(sent['stream'], false);
      expect(sent['format'], 'json');
      expect(out, hasLength(1));
      expect(out!.single.confidence, 1.0);
      expect(out.single.source, 'llm:m');
    });

    test('renvoie null en cas d\'erreur ou de sortie invalide', () async {
      final bad = OllamaAnalyzer(
          client: MockClient((_) async => http.Response('oops', 500)));
      expect(await bad.analyze(inMsg('x')), isNull);
      final garbage = OllamaAnalyzer(
          client: MockClient((_) async => http.Response(
              jsonEncode({
                'message': {'content': 'pas du json'}
              }),
              200)));
      expect(await garbage.analyze(inMsg('x')), isNull);
      final down = OllamaAnalyzer(
          client: MockClient((_) async => throw http.ClientException('down')));
      expect(await down.analyze(inMsg('x')), isNull);
    });
  });

  group('GuardianEngine', () {
    test('règles seules', () async {
      final e =
          GuardianEngine(policy: const DecisionPolicy(PolicyThresholds.child));
      expect((await e.evaluate(inMsg('Bonne nuit !'))).action,
          GuardianAction.allow);
      final v =
          await e.evaluate(inMsg("c'est notre secret, efface nos messages"));
      expect(v.action, GuardianAction.block);
      expect(v.categories, {RiskCategory.grooming});
    });

    test('LLM indisponible => mode dégradé, pas d\'exception', () async {
      final e = GuardianEngine(
        llm: OllamaAnalyzer(
            client: MockClient((_) async => throw http.ClientException('x'))),
      );
      final v = await e.evaluate(inMsg('message ambigu'));
      expect(v.degraded, isTrue);
      expect(v.action, GuardianAction.allow);
    });

    test('LLM complète les règles', () async {
      var calls = 0;
      final e = GuardianEngine(
        llm: OllamaAnalyzer(
          client: MockClient((_) async {
            calls++;
            return http.Response(
                jsonEncode({
                  'message': {
                    'content': jsonEncode({
                      'signals': [
                        {
                          'category': 'harassment',
                          'severity': 'medium',
                          'confidence': 0.8,
                          'reason': 'moquerie répétée'
                        }
                      ]
                    })
                  }
                }),
                200,
                headers: {'content-type': 'application/json; charset=utf-8'});
          }),
        ),
      );
      final v = await e
          .evaluate(inMsg('t es vraiment bizarre, tout le collège rigole'));
      expect(v.action, GuardianAction.confirmOrHide);
      expect(calls, 1);

      // Règle déjà grave => LLM non consulté (économie).
      await e.evaluate(inMsg('je vais te tuer'));
      expect(calls, 1);
    });

    test('message vide', () async {
      expect((await GuardianEngine().evaluate(inMsg('   '))).action,
          GuardianAction.allow);
    });
  });
}
