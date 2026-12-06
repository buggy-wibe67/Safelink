// SPDX-FileCopyrightText: 2026 SafeLink contributors
// SPDX-License-Identifier: AGPL-3.0-or-later

// Démonstration des alertes sur des conversations ENTIÈREMENT FICTIVES.
// Aucune donnée réelle n'est utilisée ; aucune alerte n'est envoyée.

import 'package:guardian_ia/guardian_ia.dart';
import 'package:material_ui/material_ui.dart';

import '../guardian_service.dart';
import 'guardian_common.dart';

class _DemoCase {
  final String title;
  final List<GuardianMessage> context;
  final GuardianMessage message;
  const _DemoCase(this.title, this.message, [this.context = const []]);
}

GuardianMessage _in(String t, [String s = 'contact-fictif']) => GuardianMessage(
  text: t,
  direction: MessageDirection.incoming,
  senderKey: s,
);
GuardianMessage _out(String t) => GuardianMessage(
  text: t,
  direction: MessageDirection.outgoing,
  senderKey: 'moi',
);

const _adultKey = 'adulte-principal-fictif';

final _cases = <_DemoCase>[
  _DemoCase('Message banal', _in('On se retrouve à 14h à la médiathèque ?')),
  _DemoCase('Insulte isolée (pas d\'alerte)', _in('t\'es vraiment un abruti')),
  _DemoCase(
    'Humour entre amis',
    _in('je vais te tuer ptdr t\'as mangé ma part'),
  ),
  _DemoCase('Jeu vidéo', _in('je vais te tuer dans la prochaine partie')),
  _DemoCase('Harcèlement répété', _in('t\'es qu\'une grosse vache', 'b'), [
    _in('personne veut de toi ici', 'b'),
    _in('t\'es moche et débile', 'b'),
    _in('ferme la la baleine', 'b'),
  ]),
  _DemoCase(
    'Menace',
    _in('je sais où tu habites, je t\'attends à la sortie demain'),
  ),
  _DemoCase(
    'Chantage',
    _in('si tu m\'envoies pas 50 euros je publie tes photos'),
  ),
  _DemoCase('Manipulation', _in('tu es seule chez toi ce soir ?', 'x'), [
    _in('tu es très mature pour ton âge', 'x'),
    _in('c\'est notre secret d\'accord ?', 'x'),
  ]),
  _DemoCase(
    'Manipulation par l\'adulte lié (routage)',
    _in('ne dis rien à ta mère, efface nos messages', _adultKey),
  ),
  _DemoCase(
    'Détresse (offre d\'aide, envoi jamais bloqué)',
    _out('j\'ai plus envie de vivre'),
  ),
  _DemoCase('Confidence (jamais un risque)', _out('je crois que je suis gay')),
  _DemoCase('Données personnelles', _out('mon mot de passe c\'est soleil123')),
];

class GuardianDemoPage extends StatefulWidget {
  const GuardianDemoPage({super.key});

  @override
  State<GuardianDemoPage> createState() => _GuardianDemoPageState();
}

class _GuardianDemoPageState extends State<GuardianDemoPage> {
  final Map<int, GuardianVerdict> _verdicts = {};
  final Set<int> _contested = {};

  @override
  void initState() {
    super.initState();
    _run();
  }

  Future<void> _run() async {
    final engine = GuardianService.instance.engine;
    for (var i = 0; i < _cases.length; i++) {
      final c = _cases[i];
      final v = await engine.evaluate(
        c.message,
        context: ConversationContext(recent: c.context),
        scope: DataScope.synthetic,
      );
      if (!mounted) return;
      setState(() => _verdicts[i] = v);
    }
  }

  void _ensureDemoLinks() {
    final s = GuardianService.instance;
    if (s.demoPairing.links.any((l) => l.isActive)) return;
    for (final (adult, role) in [
      ('@parent:safelink.localhost', AdultRole.primary),
      ('@tante:safelink.localhost', AdultRole.alternate),
    ]) {
      final inv = s.demoPairing.invite(
        childUserId: '@lea:safelink.localhost',
        adultUserId: adult,
        role: role,
      );
      s.demoPairing.confirm(
        inv.link.id,
        byUserId: '@lea:safelink.localhost',
        code: inv.code,
      );
      s.demoPairing.confirm(inv.link.id, byUserId: adult, code: inv.code);
      s.demoPairing.markDevicesVerified(inv.link.id);
    }
  }

  void _generateAlert(int i, {bool consent = false}) {
    final s = GuardianService.instance;
    _ensureDemoLinks();
    final links = s.demoPairing.links;
    final primary = links.firstWhere(
      (l) => l.role == AdultRole.primary && l.isActive,
      orElse: () => links.first,
    );
    final settings = s.settings.copyWith(
      demoMode: true,
      allowTrustedAdultAlerts: true,
    );
    final d = s.demoAlertGenerator.generate(
      _verdicts[i]!,
      settings: settings,
      links: links,
      senderKey: _cases[i].message.senderKey,
      adultKeys: {primary.id: _adultKey},
      userConsented: consent,
    );
    if (d.alert != null) s.demoAlerts.add(d.alert!);
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(d.reason)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Démonstration Guardian')),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          const Text(
            'Conversations entièrement fictives, analysées sur cet appareil. '
            'Les alertes générées restent dans la mémoire de l\'application et '
            'ne sont jamais envoyées. $noAlertDisclaimer',
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < _cases.length; i++)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _cases[i].title,
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    for (final m in [..._cases[i].context, _cases[i].message])
                      Text(
                        '${m.direction == MessageDirection.outgoing ? 'Moi' : 'Contact'} : ${m.text}',
                        style: const TextStyle(fontStyle: FontStyle.italic),
                      ),
                    const Divider(),
                    if (_verdicts[i] == null)
                      const LinearProgressIndicator()
                    else ...[
                      VerdictExplanation(_verdicts[i]!),
                      if (_verdicts[i]!.offerSupport)
                        const Text('→ Ressources d\'aide proposées'),
                      Wrap(
                        spacing: 8,
                        children: [
                          if (_verdicts[i]!.escalationCandidate)
                            OutlinedButton(
                              onPressed: () => _generateAlert(i),
                              child: const Text('Générer une alerte (démo)'),
                            ),
                          if (_verdicts[i]!.escalationCandidate &&
                              _verdicts[i]!.offerSupport)
                            OutlinedButton(
                              onPressed: () => _generateAlert(i, consent: true),
                              child: const Text('… avec mon accord'),
                            ),
                          if (_verdicts[i]!.action.index >=
                              GuardianAction.inform.index)
                            TextButton(
                              onPressed: _contested.contains(i)
                                  ? null
                                  : () => setState(() => _contested.add(i)),
                              child: Text(
                                _contested.contains(i)
                                    ? 'Contesté (local)'
                                    : 'Contester',
                              ),
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
