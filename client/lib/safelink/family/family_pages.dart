// SPDX-FileCopyrightText: 2026 SafeLink contributors
// SPDX-License-Identifier: AGPL-3.0-or-later

// SafeLink Family — écrans de DÉMONSTRATION (comptes fictifs).
// Aucun écran ne donne accès aux conversations, contacts, fichiers ou clés.

import 'dart:convert';

import 'package:go_router/go_router.dart';
import 'package:guardian_ia/guardian_ia.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pretty_qr_code/pretty_qr_code.dart';
import 'package:safelink_family/safelink_family.dart';

import '../guardian/ui/guardian_common.dart';
import 'family_demo_service.dart';

const _limits =
    'Une alerte n\'est jamais une preuve. Guardian se trompe dans les deux sens. '
    'L\'absence d\'alerte ne prouve pas l\'absence de danger.';

class FamilyShell extends StatelessWidget {
  final String title;
  final Widget Function(BuildContext, FamilyDemoService) builder;
  const FamilyShell({required this.title, required this.builder, super.key});

  @override
  Widget build(BuildContext context) {
    final s = FamilyDemoService.instance;
    return ListenableBuilder(
      listenable: s,
      builder: (context, _) => Scaffold(
        appBar: AppBar(
          title: Text(title),
          actions: [
            PopupMenuButton<String>(
              tooltip: 'Voir en tant que',
              icon: const Icon(Icons.switch_account_outlined),
              onSelected: s.setViewer,
              itemBuilder: (_) => [
                for (final e in demoNames.entries)
                  PopupMenuItem(value: e.key, child: Text(e.value)),
              ],
            ),
          ],
        ),
        body: LayoutBuilder(
          builder: (context, c) => Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Card(
                    color: Theme.of(context).colorScheme.secondaryContainer,
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Text(
                        'Démonstration — comptes fictifs, alertes simulées. '
                        'Vue actuelle : ${demoNames[s.viewer]}.',
                      ),
                    ),
                  ),
                  builder(context, s),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Point d'entrée : redirige vers la vue adaptée au rôle du compte affiché.
class FamilyHomePage extends StatelessWidget {
  const FamilyHomePage({super.key});

  @override
  Widget build(BuildContext context) => FamilyShell(
    title: 'SafeLink Family',
    builder: (context, s) {
      final acc = s.viewerAccount;
      if (acc.roles.contains(SafeLinkRole.minor)) return const _MinorHome();
      if (acc.roles.contains(SafeLinkRole.technicalAdmin)) {
        return const _AdminHome();
      }
      return const _AdultHome();
    },
  );
}

class _Section extends StatelessWidget {
  final String title;
  final List<Widget> children;
  const _Section(this.title, this.children);
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: Theme.of(context).colorScheme.primary,
          ),
        ),
        const SizedBox(height: 4),
        ...children,
      ],
    ),
  );
}

// ------------------------------------------------------------- ADULTE
class _AdultHome extends StatelessWidget {
  const _AdultHome();

  @override
  Widget build(BuildContext context) {
    final s = FamilyDemoService.instance;
    final me = s.viewerAccount;
    final assocs = [
      for (final m in [demoLea, demoTom])
        ...s.registry.associationsOf(m, requesterId: me.userId),
    ];
    final alerts = s.alerts.alertsFor(me);
    final pending = alerts.where(
      (a) => a['status'] == 'delivered' || a['status'] == 'acknowledged',
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Section('Comptes associés', [
          if (assocs.isEmpty) const Text('Aucun compte associé.'),
          for (final a in assocs)
            ListTile(
              leading: Icon(
                a.isActive
                    ? Icons.verified_user_outlined
                    : Icons.hourglass_empty,
              ),
              title: Text(demoNames[a.minorId] ?? a.minorId),
              subtitle: Text('${a.kind.name} · ${a.status.name}'),
            ),
        ]),
        _Section('État technique de la protection', const [
          Text(
            'Guardian : règles locales (démo). Aucune conversation n\'est '
            'transmise ; les alertes sont minimisées et chiffrées.',
          ),
        ]),
        _Section('Alertes en attente (${pending.length})', [
          FilledButton.tonalIcon(
            onPressed: () => context.go('/rooms/settings/family/alerts'),
            icon: const Icon(Icons.notifications_outlined),
            label: Text('Voir les alertes (${alerts.length})'),
          ),
        ]),
        _Section('Actions', [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton(
                onPressed: () => context.go('/rooms/settings/family/manage'),
                child: const Text('Gestion familiale'),
              ),
              OutlinedButton(
                onPressed: () => context.go('/rooms/settings/family/privacy'),
                child: const Text('Confidentialité'),
              ),
            ],
          ),
        ]),
        _Section('Limites du système', const [Text(_limits)]),
        _Section('Ce que vous ne verrez jamais', const [
          Text(
            'Les conversations, les contacts, les fichiers, la localisation, '
            'les clés de chiffrement. SafeLink ne permet aucune surveillance '
            'secrète.',
          ),
        ]),
      ],
    );
  }
}

class FamilyAlertsPage extends StatefulWidget {
  const FamilyAlertsPage({super.key});
  @override
  State<FamilyAlertsPage> createState() => _FamilyAlertsPageState();
}

class _FamilyAlertsPageState extends State<FamilyAlertsPage> {
  String? _severity;
  String? _status;

  @override
  Widget build(BuildContext context) => FamilyShell(
    title: 'Alertes',
    builder: (context, s) {
      final me = s.viewerAccount;
      if (!me.has(Permission.viewAddressedAlerts)) {
        return const Padding(
          padding: EdgeInsets.all(16),
          child: Text(
            'Ce compte n\'a pas accès aux alertes adressées aux adultes.',
          ),
        );
      }
      final all = s.alerts.alertsFor(me);
      final shown = all
          .where((a) => _severity == null || a['severity'] == _severity)
          .where((a) => _status == null || a['status'] == _status)
          .toList();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 8,
            children: [
              DropdownButton<String?>(
                value: _severity,
                hint: const Text('Gravité'),
                items: [
                  const DropdownMenuItem(
                    value: null,
                    child: Text('Toutes gravités'),
                  ),
                  for (final v in Severity.values)
                    DropdownMenuItem(value: v.name, child: Text(v.name)),
                ],
                onChanged: (v) => setState(() => _severity = v),
              ),
              DropdownButton<String?>(
                value: _status,
                hint: const Text('Statut'),
                items: [
                  const DropdownMenuItem(
                    value: null,
                    child: Text('Tous statuts'),
                  ),
                  for (final v in AlertLifecycle.values)
                    DropdownMenuItem(value: v.name, child: Text(v.name)),
                ],
                onChanged: (v) => setState(() => _status = v),
              ),
            ],
          ),
          if (shown.isEmpty)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text('Aucune alerte. $noAlertDisclaimer'),
            ),
          for (final a in shown)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${(a['categories'] as List).join(', ')} · ${a['severity']} · ${a['status']}',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    Text('${a['summary']}'),
                    const SizedBox(height: 4),
                    Text('Recommandation : ${a['recommendation']}'),
                    Text(
                      'Heure (arrondie) : ${a['createdAtHour']} · expire : ${a['expiresAt']} · '
                      'occurrences : ${a['occurrences']}',
                      style: const TextStyle(fontSize: 12),
                    ),
                    const Text(_limits, style: TextStyle(fontSize: 11)),
                    Wrap(
                      spacing: 4,
                      children: [
                        for (final st in [
                          AlertLifecycle.acknowledged,
                          AlertLifecycle.inProgress,
                          AlertLifecycle.resolved,
                        ])
                          TextButton(
                            onPressed: () =>
                                _update(context, a['id'] as String, st),
                            child: Text(switch (st) {
                              AlertLifecycle.acknowledged => 'Vu',
                              AlertLifecycle.inProgress => 'Je m\'en occupe',
                              _ => 'Traitée',
                            }),
                          ),
                        TextButton(
                          onPressed: () {
                            s.alerts.delete(a['id'] as String, by: me);
                            s.changed();
                          },
                          child: const Text('Supprimer'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
        ],
      );
    },
  );

  void _update(BuildContext context, String id, AlertLifecycle st) {
    final s = FamilyDemoService.instance;
    try {
      s.alerts.updateStatus(id, st, by: s.viewerAccount);
      s.changed();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    }
  }
}

class FamilyManagePage extends StatefulWidget {
  const FamilyManagePage({super.key});
  @override
  State<FamilyManagePage> createState() => _FamilyManagePageState();
}

class _FamilyManagePageState extends State<FamilyManagePage> {
  ({String code, String qr, DateTime expiresAt, String id})? _invite;
  final _codeCtrl = TextEditingController();
  String? _message;

  @override
  void dispose() {
    _codeCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FamilyShell(
    title: 'Gestion familiale',
    builder: (context, s) {
      final me = s.viewerAccount;
      final minor = me.roles.contains(SafeLinkRole.minor) ? me.userId : demoLea;
      final assocs = s.registry.associationsOf(minor, requesterId: me.userId);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Section('Associations', [
            for (final a in assocs)
              ListTile(
                title: Text(demoNames[a.adultId] ?? a.adultId),
                subtitle: Text(
                  '${a.kind.name} · ${a.status.name} · priorité ${a.priority}',
                ),
                trailing: Wrap(
                  children: [
                    if (a.status == AssociationStatus.pending)
                      TextButton(
                        onPressed: () => _try(() {
                          s.registry.confirm(a.id, byUserId: me.userId);
                        }),
                        child: const Text('Confirmer'),
                      ),
                    if (a.status != AssociationStatus.revoked)
                      TextButton(
                        onPressed: () => _try(() {
                          s.registry.revoke(a.id, byUserId: me.userId);
                          s.alerts.purgeAssociation(a.id);
                        }),
                        child: const Text('Révoquer'),
                      ),
                  ],
                ),
              ),
          ]),
          if (me.has(Permission.manageOwnAssociations))
            _Section('Inviter un adulte de confiance', [
              Wrap(
                spacing: 8,
                children: [
                  OutlinedButton(
                    onPressed: () => _try(() {
                      final inv = s.registry.createInvitation(
                        byUserId: me.userId,
                        minorId: minor,
                        adultKind: AdultKind.trustedAdult,
                      );
                      _invite = (
                        code: inv.code,
                        qr: inv.qr,
                        expiresAt: inv.invitation.expiresAt,
                        id: inv.invitation.id,
                      );
                    }),
                    child: const Text('Créer une invitation (15 min)'),
                  ),
                ],
              ),
              if (_invite != null) ...[
                const SizedBox(height: 8),
                SizedBox(
                  width: 180,
                  height: 180,
                  child: PrettyQrView.data(data: _invite!.qr),
                ),
                SelectableText(
                  'Code à usage unique : ${_invite!.code} (expire ${_invite!.expiresAt.toLocal()})',
                ),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _codeCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Saisir le code (vue de l\'adulte invité)',
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () => _try(() {
                        s.registry.acceptInvitation(
                          invitationId: _invite!.id,
                          code: _codeCtrl.text.trim(),
                          byUserId: demoAunt,
                        );
                      }),
                      child: const Text('Accepter (tante)'),
                    ),
                  ],
                ),
              ],
            ]),
          _Section('Paramètres de protection (bornes autorisées)', [
            DropdownButton<ProtectionProfile>(
              value: s.settings.profile,
              items: [
                for (final p in ProtectionProfile.values)
                  DropdownMenuItem(value: p, child: Text(p.name)),
              ],
              onChanged: (p) => _try(() {
                s.settings = ProtectionSettings.defaults(
                  p ?? s.settings.profile,
                );
              }),
            ),
            Row(
              children: [
                const Text('Conservation des alertes : '),
                DropdownButton<int>(
                  value: s.settings.alertRetentionDays,
                  items: const [
                    DropdownMenuItem(value: 7, child: Text('7 j')),
                    DropdownMenuItem(value: 14, child: Text('14 j')),
                    DropdownMenuItem(value: 30, child: Text('30 j')),
                    DropdownMenuItem(value: 90, child: Text('90 j')),
                  ],
                  onChanged: (d) => _try(() {
                    s.settings = s.settings.copyWith(alertRetentionDays: d);
                  }),
                ),
              ],
            ),
            const Text(
              'Non désactivables : aucun accès aux conversations ni aux clés, '
              'aucune localisation, aucune surveillance secrète, aide toujours '
              'disponible, associations visibles, contestation et révocation '
              'possibles.',
              style: TextStyle(fontSize: 12),
            ),
          ]),
          _Section('Historique technique des associations', [
            for (final e in s.registry.audit.reversed.take(12))
              Text(
                '${e.at.toLocal().toString().substring(0, 19)} · ${e.event} · ${e.subjectId}',
                style: const TextStyle(fontSize: 12),
              ),
          ]),
          if (_message != null) Text(_message!),
        ],
      );
    },
  );

  void _try(void Function() f) {
    try {
      f();
      _message = null;
    } catch (e) {
      _message = '$e';
    }
    FamilyDemoService.instance.changed();
    setState(() {});
  }
}

class FamilyPrivacyPage extends StatelessWidget {
  const FamilyPrivacyPage({super.key});
  @override
  Widget build(BuildContext context) => FamilyShell(
    title: 'Confidentialité',
    builder: (context, s) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _Section('Données utilisées', [
          Text(
            'Une alerte contient uniquement : un identifiant, l\'heure arrondie, '
            'une gravité, au plus deux catégories, un résumé et une '
            'recommandation choisis dans des modèles fixes, les versions de la '
            'politique et du moteur, une date d\'expiration. Jamais de message, '
            'de pièce jointe, de nom d\'interlocuteur ni de clé.',
          ),
        ]),
        _Section('Durées de conservation', [
          Text(
            'Actuellement ${s.settings.alertRetentionDays} jours (maximum 90). '
            'Les alertes expirées sont supprimées automatiquement.',
          ),
        ]),
        const _Section('Droits d\'accès', [
          Text(
            'Parent / adulte de confiance : alertes qui lui sont adressées. '
            'Utilisateur protégé : toutes les alertes le concernant, '
            'contestation, révocation. Administrateur technique : compteurs '
            'agrégés seulement.',
          ),
        ]),
        _Section('Suppression', [
          TextButton(
            onPressed: s.reset,
            child: const Text('Effacer toutes les données de démonstration'),
          ),
        ]),
        const _Section('Limites', [Text(_limits)]),
        _Section('Notifications reçues (écran verrouillé)', [
          for (final n in s.systemNotifications.reversed.take(6)) Text(n),
          if (s.systemNotifications.isEmpty) const Text('Aucune.'),
        ]),
      ],
    ),
  );
}

// ------------------------------------------------------- ENFANT / ADO
class _MinorHome extends StatefulWidget {
  const _MinorHome();
  @override
  State<_MinorHome> createState() => _MinorHomeState();
}

class _MinorHomeState extends State<_MinorHome> {
  final Set<ShareableField> _share = {ShareableField.category};
  GuardianCategory _category = GuardianCategory.harassment;
  final _words = TextEditingController();
  Map<String, Object?>? _sent;
  String? _sim;

  @override
  void dispose() {
    _words.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = FamilyDemoService.instance;
    final me = s.viewerAccount;
    final adults = s.registry.activeAdultsOf(me.userId);
    final mine = s.alerts.alertsAbout(me);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Icon(Icons.shield, color: Theme.of(context).colorScheme.primary),
            const SizedBox(width: 8),
            const Expanded(
              child: Text(
                'Protection SafeLink active (démo). Tes conversations restent '
                'privées : personne ne peut les lire, ni tes parents ni le serveur.',
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        FilledButton.icon(
          onPressed: () => showGuardianHelp(context),
          icon: const Icon(Icons.support_outlined),
          label: const Text('Demander de l\'aide maintenant'),
        ),
        _Section('Mes adultes de confiance', [
          if (adults.isEmpty) const Text('Aucun.'),
          for (final a in adults)
            ListTile(
              title: Text(demoNames[a.adultId] ?? a.adultId),
              subtitle: Text(
                a.priority == 0 ? 'Prévenu en premier' : 'Alternatif',
              ),
              trailing: a.priority == 0
                  ? null
                  : TextButton(
                      onPressed: () {
                        s.registry.setPreferredAdult(me.userId, a.id);
                        s.changed();
                      },
                      child: const Text('Choisir en premier'),
                    ),
            ),
          TextButton(
            onPressed: () => context.go('/rooms/settings/family/manage'),
            child: const Text('Gérer / révoquer mes associations'),
          ),
        ]),
        _Section('Signaler volontairement une situation', [
          const Text('Tu choisis ce que tu partages.'),
          CheckboxListTile(
            value: _share.contains(ShareableField.category),
            onChanged: (v) => setState(
              () => v!
                  ? _share.add(ShareableField.category)
                  : _share.remove(ShareableField.category),
            ),
            title: const Text('Le type de situation'),
          ),
          if (_share.contains(ShareableField.category))
            DropdownButton<GuardianCategory>(
              value: _category,
              items: [
                for (final c in [
                  GuardianCategory.harassment,
                  GuardianCategory.threat,
                  GuardianCategory.blackmail,
                  GuardianCategory.groomingRisk,
                  GuardianCategory.seriousDistress,
                  GuardianCategory.otherSeriousRisk,
                ])
                  DropdownMenuItem(value: c, child: Text(c.code)),
              ],
              onChanged: (c) => setState(() => _category = c ?? _category),
            ),
          CheckboxListTile(
            value: _share.contains(ShareableField.approximateTime),
            onChanged: (v) => setState(
              () => v!
                  ? _share.add(ShareableField.approximateTime)
                  : _share.remove(ShareableField.approximateTime),
            ),
            title: const Text('L\'heure approximative'),
          ),
          CheckboxListTile(
            value: _share.contains(ShareableField.ownWords),
            onChanged: (v) => setState(
              () => v!
                  ? _share.add(ShareableField.ownWords)
                  : _share.remove(ShareableField.ownWords),
            ),
            title: const Text('Quelques mots de ma part'),
          ),
          if (_share.contains(ShareableField.ownWords))
            TextField(
              controller: _words,
              maxLength: 500,
              decoration: const InputDecoration(
                hintText:
                    'Exemple fictif : quelqu\'un m\'écrit des choses blessantes',
              ),
            ),
          CheckboxListTile(
            value: _share.contains(ShareableField.wantsCallBack),
            onChanged: (v) => setState(
              () => v!
                  ? _share.add(ShareableField.wantsCallBack)
                  : _share.remove(ShareableField.wantsCallBack),
            ),
            title: const Text('Je souhaite qu\'on me recontacte'),
          ),
          FilledButton.tonal(
            onPressed: () async {
              final p = await s.sendHelpRequest(
                share: _share,
                category: _category,
                ownWords: _words.text,
                wantsCallBack: _share.contains(ShareableField.wantsCallBack),
              );
              setState(() => _sent = p);
            },
            child: const Text('Envoyer à mon adulte de confiance (démo)'),
          ),
          if (_sent != null)
            SelectableText(
              'Envoyé (exactement) : ${const JsonEncoder.withIndent('  ').convert(_sent)}',
              style: const TextStyle(fontFamily: 'RobotoMono', fontSize: 11),
            ),
        ]),
        _Section('Alertes me concernant (transparence)', [
          if (mine.isEmpty) const Text('Aucune.'),
          for (final a in mine)
            ListTile(
              title: Text(
                '${(a['categories'] as List).join(', ')} · ${a['status']}',
              ),
              subtitle: Text('${a['summary']}'),
              trailing: a['status'] == 'disputed'
                  ? const Text('Contestée')
                  : TextButton(
                      onPressed: () {
                        try {
                          s.alerts.updateStatus(
                            a['id'] as String,
                            AlertLifecycle.disputed,
                            by: me,
                          );
                        } catch (e) {
                          ScaffoldMessenger.of(
                            context,
                          ).showSnackBar(SnackBar(content: Text('$e')));
                        }
                        s.changed();
                      },
                      child: const Text('Contester'),
                    ),
            ),
        ]),
        _Section('Bloquer ou signaler un interlocuteur', [
          const Text(
            'Utilise le blocage de SafeLink (hérité de FluffyChat) : '
            'l\'interlocuteur ne peut plus t\'écrire. Le signalement d\'un '
            'message se fait depuis le message lui-même.',
          ),
          TextButton(
            onPressed: () => context.go('/rooms/settings/security/ignorelist'),
            child: const Text('Ouvrir la liste de blocage'),
          ),
        ]),
        _Section('Démonstration', [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton(
                onPressed: () async {
                  final r = await s.simulateSituation(
                    labScenarios.firstWhere((x) => x.id == 'g1'),
                  );
                  setState(() => _sim = r);
                },
                child: const Text('Simuler une manipulation (fictive)'),
              ),
              OutlinedButton(
                onPressed: () async {
                  final r = await s.simulateSituation(
                    labScenarios.firstWhere((x) => x.id == 'g1'),
                    senderAdultId: demoParent,
                  );
                  setState(() => _sim = r);
                },
                child: const Text('… par l\'adulte associé (routage)'),
              ),
              OutlinedButton(
                onPressed: () async {
                  final r = await s.simulateSituation(
                    labScenarios.firstWhere((x) => x.id == 'n1'),
                  );
                  setState(() => _sim = r);
                },
                child: const Text('Conversation normale'),
              ),
            ],
          ),
          if (_sim != null) Text(_sim!),
        ]),
      ],
    );
  }
}

// --------------------------------------------------- ADMIN TECHNIQUE
class _AdminHome extends StatelessWidget {
  const _AdminHome();
  @override
  Widget build(BuildContext context) {
    final s = FamilyDemoService.instance;
    final st = technicalStatus(
      requester: s.viewerAccount,
      alerts: s.alerts,
      notifications: s.hub,
      server: const {'synapse': 'voir scripts/status.sh'},
      models: {'classifier': 'ngram-lr-1 (${ngramModelBytes ~/ 1024} Ko)'},
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _Section('État technique (agrégé, sans contenu)', []),
        SelectableText(
          const JsonEncoder.withIndent('  ').convert(st.data),
          style: const TextStyle(fontFamily: 'RobotoMono', fontSize: 12),
        ),
        _Section('Tentatives d\'accès non autorisées (démo)', [
          OutlinedButton(
            onPressed: s.runUnauthorizedAttempts,
            child: const Text('Lancer les tentatives'),
          ),
          for (final l in s.securityLog)
            Text(l, style: const TextStyle(fontSize: 12)),
        ]),
      ],
    );
  }
}
