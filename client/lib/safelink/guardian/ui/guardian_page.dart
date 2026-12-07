// SPDX-FileCopyrightText: 2026 SafeLink contributors
// SPDX-License-Identifier: AGPL-3.0-or-later

// Tableau de bord Guardian (expérimental).

import 'package:fluffychat/widgets/matrix.dart';
import 'package:go_router/go_router.dart';
import 'package:guardian_ia/guardian_ia.dart';
import 'package:material_ui/material_ui.dart';

import '../../notification_privacy.dart';
import '../../safelink_config.dart';
import '../guardian_service.dart';
import 'guardian_common.dart';

class GuardianPage extends StatelessWidget {
  const GuardianPage({super.key});

  @override
  Widget build(BuildContext context) {
    final service = GuardianService.instance;
    final client = Matrix.of(context).client;
    final theme = Theme.of(context);
    return ListenableBuilder(
      listenable: service,
      builder: (context, _) {
        final s = service.settings;
        final active = service.isActive(client);
        final demoAccount = GuardianService.isDemoAccount(client);
        return Scaffold(
          appBar: AppBar(
            title: const Text('Guardian'),
            actions: [
              IconButton(
                tooltip: 'Aide',
                icon: const Icon(Icons.support_outlined),
                onPressed: () => showGuardianHelp(context),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.only(bottom: 32),
            children: [
              Card(
                margin: const EdgeInsets.all(16),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            active ? Icons.shield : Icons.shield_outlined,
                            size: 40,
                            color: active
                                ? theme.colorScheme.primary
                                : theme.colorScheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              active
                                  ? 'Protection active — démonstration, analyse sur cet appareil'
                                  : 'Protection inactive',
                              style: theme.textTheme.titleMedium,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      const Text('Version expérimentale. $noAlertDisclaimer'),
                      if (!demoAccount) ...[
                        const SizedBox(height: 8),
                        Text(
                          'En v0.2, l\'analyse ne fonctionne qu\'avec des comptes '
                          'fictifs d\'un serveur de démonstration.',
                          style: TextStyle(color: theme.colorScheme.error),
                        ),
                      ],
                      const SizedBox(height: 12),
                      FilledButton.tonalIcon(
                        onPressed: () => showGuardianHelp(context),
                        icon: const Icon(Icons.support_outlined),
                        label: const Text('Demander de l\'aide'),
                      ),
                    ],
                  ),
                ),
              ),
              const _SectionTitle('Moteur'),
              FutureBuilder<GuardianStatus>(
                future: service.engine.status(),
                builder: (context, snap) {
                  final st = snap.data;
                  if (st == null) {
                    return const ListTile(title: Text('…'));
                  }
                  return Column(
                    children: [
                      ListTile(
                        leading: const Icon(Icons.memory_outlined),
                        title: const Text('Mode d\'analyse'),
                        subtitle: Text(modeLabel(st.bestMode)),
                      ),
                      for (final e in st.engines)
                        ListTile(
                          dense: true,
                          leading: Icon(
                            e.status.isReady
                                ? Icons.check_circle_outline
                                : Icons.remove_circle_outline,
                          ),
                          title: Text(e.id),
                          subtitle: Text(e.status.toString()),
                        ),
                    ],
                  );
                },
              ),
              const _SectionTitle('Modèles d\'IA'),
              Builder(
                builder: (context) {
                  final hw = GuardianService.detectHardware();
                  return ListTile(
                    leading: const Icon(Icons.download_for_offline_outlined),
                    title: const Text('Aucun modèle installé'),
                    subtitle: Text(
                      'Profil matériel estimé : ${selectProfile(hw).name} '
                      '(${hw.ramMb > 0 ? '${hw.ramMb} Mo de RAM, ' : ''}${hw.cpuCores} cœurs). '
                      'Aucun téléchargement automatique : l\'installation '
                      'd\'un modèle demandera votre accord explicite (à venir).',
                    ),
                  );
                },
              ),
              const _SectionTitle('Confidentialité'),
              SwitchListTile(
                title: const Text('Mode démonstration (comptes fictifs)'),
                subtitle: Text(
                  demoAccount
                      ? 'Active l\'analyse locale pour tester SafeLink.'
                      : 'Indisponible : compte hors serveur de démonstration.',
                ),
                value: s.demoMode,
                onChanged: demoAccount || s.demoMode
                    ? (v) => service.updateSettings(
                        s.copyWith(demoMode: v, analysisEnabled: v),
                      )
                    : null,
              ),
              SwitchListTile(
                title: const Text('Analyser les messages reçus'),
                value: s.analyzeIncoming,
                onChanged: (v) =>
                    service.updateSettings(s.copyWith(analyzeIncoming: v)),
              ),
              SwitchListTile(
                title: const Text('Vérifier mes messages avant envoi'),
                value: s.analyzeOutgoing,
                onChanged: (v) =>
                    service.updateSettings(s.copyWith(analyzeOutgoing: v)),
              ),
              SwitchListTile(
                title: const Text('Autoriser une IA locale'),
                subtitle: const Text(
                  'Aucun moteur local installé en v0.2 : sans effet.',
                ),
                value: s.allowLocalAi,
                onChanged: (v) =>
                    service.updateSettings(s.copyWith(allowLocalAi: v)),
              ),
              SwitchListTile(
                title: const Text('Alertes vers un adulte de confiance'),
                subtitle: const Text(
                  'Démonstration uniquement : aucune alerte réelle n\'est envoyée.',
                ),
                value: s.allowTrustedAdultAlerts,
                onChanged: (v) => service.updateSettings(
                  s.copyWith(allowTrustedAdultAlerts: v),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.person_outline),
                title: const Text('Profil de protection'),
                trailing: DropdownButton<ProtectionProfile>(
                  value: service.profile,
                  onChanged: (p) => p == null ? null : service.updateProfile(p),
                  items: const [
                    DropdownMenuItem(
                      value: ProtectionProfile.child,
                      child: Text('Enfant'),
                    ),
                    DropdownMenuItem(
                      value: ProtectionProfile.teen,
                      child: Text('Adolescent'),
                    ),
                    DropdownMenuItem(
                      value: ProtectionProfile.adult,
                      child: Text('Adulte'),
                    ),
                  ],
                ),
              ),
              SwitchListTile(
                title: const Text('Masquer le contenu des notifications'),
                subtitle: const Text(
                  'Recommandé : ni texte, ni expéditeur, ni nom de salon sur l\'écran verrouillé.',
                ),
                value: SafeLinkNotificationPrivacy.hideContent,
                onChanged: (v) async {
                  await SafeLinkNotificationPrivacy.setHideContent(v);
                  service.refresh();
                },
              ),
              const _Bullets([
                'Analyse uniquement sur cet appareil, après déchiffrement normal.',
                'Aucun message, aucune clé, aucun verdict n\'est envoyé ni enregistré.',
                'Aucun parent ne peut lire vos conversations.',
                'Vous pouvez toujours afficher, envoyer quand même ou contester.',
              ]),
              const _SectionTitle('Démonstration'),
              ListTile(
                leading: const Icon(Icons.science_outlined),
                title: const Text('Démonstration des alertes'),
                subtitle: const Text(
                  'Conversations fictives analysées localement',
                ),
                onTap: () => context.go('/rooms/settings/guardian/demo'),
              ),
              ListTile(
                leading: const Icon(Icons.family_restroom_outlined),
                title: const Text('Espace adulte de confiance (démo)'),
                onTap: () => context.go('/rooms/settings/guardian/parental'),
              ),
              if (SafeLinkConfig.devTools)
                ListTile(
                  leading: const Icon(Icons.biotech_outlined),
                  title: const Text('Guardian Lab (développement)'),
                  onTap: () => context.go('/rooms/settings/guardian/lab'),
                ),
              const _SectionTitle('Catégories de risques'),
              for (final c in RiskCategory.values)
                ListTile(
                  dense: true,
                  title: Text(categoryLabel(c)),
                  subtitle: Text(categoryExplanation(c)),
                ),
              const _SectionTitle('Limites'),
              const _Bullets([
                'Règles évaluées sur des scénarios synthétiques seulement : beaucoup de formulations nouvelles ne sont pas détectées.',
                'Des faux positifs restent possibles (humour, contexte).',
                'Guardian ne protège pas un appareil compromis, ni les messages lus avec un autre client Matrix.',
                'Les images, sons et vidéos ne sont pas analysés.',
                'Ce n\'est pas un dispositif validé pour la protection des mineurs.',
              ]),
            ],
          ),
        );
      },
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle(this.text);
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
    child: Text(
      text,
      style: TextStyle(
        color: Theme.of(context).colorScheme.primary,
        fontWeight: FontWeight.bold,
      ),
    ),
  );
}

class _Bullets extends StatelessWidget {
  final List<String> items;
  const _Bullets(this.items);
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final i in items)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Text('• $i'),
          ),
      ],
    ),
  );
}
