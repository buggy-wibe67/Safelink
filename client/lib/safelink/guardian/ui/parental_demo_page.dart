// SPDX-FileCopyrightText: 2026 SafeLink contributors
// SPDX-License-Identifier: AGPL-3.0-or-later

// Espace « adulte de confiance » — DÉMONSTRATION avec comptes fictifs.
// Aucun accès aux conversations, contacts, fichiers ou clés : seules des
// alertes minimisées (catégorie, gravité, heure arrondie) sont visibles.

import 'package:guardian_ia/guardian_ia.dart';
import 'package:material_ui/material_ui.dart';

import '../guardian_service.dart';
import 'guardian_common.dart';

const _child = '@lea:safelink.localhost';
const _parent = '@parent:safelink.localhost';
const _aunt = '@tante:safelink.localhost';

class ParentalDemoPage extends StatefulWidget {
  const ParentalDemoPage({super.key});

  @override
  State<ParentalDemoPage> createState() => _ParentalDemoPageState();
}

class _ParentalDemoPageState extends State<ParentalDemoPage> {
  final service = GuardianService.instance;
  String? _lastCode;

  void _invite(String adult, AdultRole role) {
    final inv = service.demoPairing.invite(
      childUserId: _child,
      adultUserId: adult,
      role: role,
    );
    setState(() => _lastCode = inv.code);
    // Démo : les deux parties confirment avec le code, puis les appareils
    // sont considérés comme vérifiés (en vrai : signature croisée Matrix).
    service.demoPairing.confirm(inv.link.id, byUserId: _child, code: inv.code);
    service.demoPairing.confirm(inv.link.id, byUserId: adult, code: inv.code);
    service.demoPairing.markDevicesVerified(inv.link.id);
  }

  @override
  Widget build(BuildContext context) {
    final links = service.demoPairing.links;
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Adulte de confiance (démo)')),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          Card(
            color: theme.colorScheme.secondaryContainer,
            child: const Padding(
              padding: EdgeInsets.all(12),
              child: Text(
                'Démonstration avec des comptes fictifs (Léa, son parent, sa tante). '
                'L\'adulte de confiance ne peut JAMAIS lire les conversations, voir '
                'les contacts, les fichiers ou les clés de chiffrement. Il ne reçoit '
                'que des alertes minimisées, et uniquement si l\'utilisateur protégé '
                'l\'a autorisé. Aucune alerte réelle n\'est envoyée en v0.2.',
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text('Associations', style: theme.textTheme.titleMedium),
          if (links.isEmpty) const Text('Aucune association.'),
          for (final l in links)
            ListTile(
              leading: Icon(
                l.isActive ? Icons.verified_user_outlined : Icons.link_off,
              ),
              title: Text(
                '${l.adultUserId} — ${l.role == AdultRole.primary ? 'principal' : 'alternatif'}',
              ),
              subtitle: Text(
                'Statut : ${l.status.name} · permissions : '
                '${l.permissions.map((p) => p.name).join(', ')}',
              ),
              trailing: l.isActive
                  ? TextButton(
                      onPressed: () => setState(() {
                        service.demoPairing.revoke(l.id, byUserId: _child);
                        service.demoAlerts.removeForLink(l.id);
                      }),
                      child: const Text('Révoquer'),
                    )
                  : null,
            ),
          Wrap(
            spacing: 8,
            children: [
              OutlinedButton(
                onPressed:
                    links.any((l) => l.isActive && l.role == AdultRole.primary)
                    ? null
                    : () => _invite(_parent, AdultRole.primary),
                child: const Text('Associer le parent (principal)'),
              ),
              OutlinedButton(
                onPressed:
                    links.any(
                      (l) => l.isActive && l.role == AdultRole.alternate,
                    )
                    ? null
                    : () => _invite(_aunt, AdultRole.alternate),
                child: const Text('Associer la tante (alternatif)'),
              ),
            ],
          ),
          if (_lastCode != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                'Code d\'appairage de démonstration : $_lastCode '
                '(à comparer en personne ; les appareils doivent être vérifiés).',
                style: const TextStyle(fontSize: 12),
              ),
            ),
          const Divider(height: 32),
          Text(
            'Ce que l\'adulte ne verra jamais',
            style: theme.textTheme.titleMedium,
          ),
          const Text(
            '• Le contenu des messages\n• Les noms des contacts ou des salons\n'
            '• Les fichiers, photos, vidéos\n• Les clés de chiffrement\n'
            '• Un historique de surveillance',
          ),
          const Divider(height: 32),
          Text('Alertes minimisées reçues', style: theme.textTheme.titleMedium),
          const Text(
            'Générez-en depuis l\'écran « Démonstration des alertes ».',
            style: TextStyle(fontSize: 12),
          ),
          for (final l in links.where((l) => l.isActive))
            for (final a in service.demoAlerts.visibleTo(l))
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${categoryLabel(a.category)} · gravité ${a.severity.name} · '
                        '${a.createdAtHour.toLocal().toString().substring(0, 13)}h · '
                        'pour ${l.role == AdultRole.primary ? 'parent' : 'tante'}',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      Text(
                        'Statut : ${a.status.name}'
                        '${a.contestReason == null ? '' : ' — contestée : ${a.contestReason}'}',
                      ),
                      const SizedBox(height: 4),
                      Text(a.guidance, style: const TextStyle(fontSize: 12)),
                      Wrap(
                        spacing: 4,
                        children: [
                          for (final st in [
                            AlertStatus.acknowledged,
                            AlertStatus.inProgress,
                            AlertStatus.resolved,
                          ])
                            TextButton(
                              onPressed: () => setState(
                                () =>
                                    service.demoAlerts.update(a.id, st, by: l),
                              ),
                              child: Text(switch (st) {
                                AlertStatus.acknowledged => 'Vu',
                                AlertStatus.inProgress => 'Je m\'en occupe',
                                _ => 'Résolu',
                              }),
                            ),
                          TextButton(
                            onPressed: () => setState(
                              () => service.demoAlerts.contest(
                                a.id,
                                'Contestée par l\'utilisateur protégé (démo)',
                              ),
                            ),
                            child: const Text('Contester (côté enfant)'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
          const Divider(height: 32),
          Text('Conservation des alertes', style: theme.textTheme.titleMedium),
          Row(
            children: [
              const Text('Durée : '),
              DropdownButton<int>(
                value: service.demoRetention.alertRetention.inDays,
                items: const [
                  DropdownMenuItem(value: 7, child: Text('7 jours')),
                  DropdownMenuItem(value: 30, child: Text('30 jours')),
                  DropdownMenuItem(value: 90, child: Text('90 jours (max)')),
                ],
                onChanged: (d) => setState(
                  () => service.demoRetention = RetentionPolicy(
                    Duration(days: d ?? 30),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              TextButton(
                onPressed: () {
                  final n = service.demoAlerts.purge(service.demoRetention);
                  setState(() {});
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('$n alerte(s) expirée(s) supprimée(s)'),
                    ),
                  );
                },
                child: const Text('Purger'),
              ),
            ],
          ),
          const Divider(height: 32),
          Text(
            'Adulte potentiellement impliqué',
            style: theme.textTheme.titleMedium,
          ),
          const Text(
            'Si le message à l\'origine d\'une alerte vient d\'un adulte associé, '
            'l\'alerte ne lui est jamais adressée : elle est routée vers l\'adulte '
            'alternatif, ou n\'est pas créée (seule l\'aide directe est proposée). '
            'Essayez le cas « Manipulation par l\'adulte lié » dans la démonstration.',
          ),
        ],
      ),
    );
  }
}
