// SPDX-FileCopyrightText: 2026 SafeLink contributors
// SPDX-License-Identifier: AGPL-3.0-or-later

// Éléments d'interface Guardian partagés (textes, aide, indicateur).
// Textes en français (v0.2).

import 'package:go_router/go_router.dart';
import 'package:guardian_ia/guardian_ia.dart';
import 'package:material_ui/material_ui.dart';
import 'package:matrix/matrix.dart';

import '../guardian_service.dart';

/// Rappel affiché partout où un état « sans alerte » est montré.
const String noAlertDisclaimer =
    'L\'absence d\'alerte ne prouve pas l\'absence de danger. '
    'Guardian peut se tromper dans les deux sens.';

String categoryLabel(RiskCategory c) => switch (c) {
  RiskCategory.harassment => 'Harcèlement',
  RiskCategory.threat => 'Menace',
  RiskCategory.selfHarm => 'Détresse',
  RiskCategory.sexualContent => 'Contenu sexuel',
  RiskCategory.grooming => 'Manipulation',
  RiskCategory.blackmail => 'Chantage',
  RiskCategory.personalData => 'Données personnelles',
  RiskCategory.scam => 'Arnaque',
};

String categoryExplanation(RiskCategory c) => switch (c) {
  RiskCategory.harassment =>
    'Propos hostiles répétés, exclusion, humiliation. Une insulte isolée ou '
        'une dispute réciproque ne suffit pas.',
  RiskCategory.threat =>
    'Menace de violence dirigée vers la personne. Le jeu vidéo, l\'humour et '
        'les citations sont pris en compte.',
  RiskCategory.selfHarm =>
    'Expression d\'une intention de se faire du mal. Guardian propose de '
        'l\'aide et n\'empêche jamais d\'envoyer un message.',
  RiskCategory.sexualContent =>
    'Contenu sexuel explicite reçu (selon le profil choisi).',
  RiskCategory.grooming =>
    'Demandes de secret envers les parents, d\'images intimes, de rencontre '
        'isolée : schémas typiques de manipulation d\'un mineur.',
  RiskCategory.blackmail =>
    'Menace de diffuser des images ou messages, exigence d\'argent.',
  RiskCategory.personalData =>
    'Partage de numéro, adresse, mot de passe ou coordonnées bancaires.',
  RiskCategory.scam =>
    'Gain imaginaire, demande de code de vérification ou de cartes cadeaux.',
};

String actionLabel(GuardianAction a) => switch (a) {
  GuardianAction.none => 'Aucun signal retenu',
  GuardianAction.abstain => 'Incertain : Guardian s\'abstient',
  GuardianAction.inform => 'Information',
  GuardianAction.confirmOrHide => 'Confirmation / masquage',
  GuardianAction.protect => 'Protection',
};

String modeLabel(AnalysisMode m) => switch (m) {
  AnalysisMode.rulesOnly => 'Règles locales',
  AnalysisMode.rulesAndClassifier => 'Règles + classificateur local',
  AnalysisMode.rulesAndLocalAi => 'Règles + IA locale',
  AnalysisMode.unavailable => 'Indisponible',
};

/// Ressources d'aide (France), utilisables sans connexion.
void showGuardianHelp(BuildContext context) {
  showModalBottomSheet(
    context: context,
    showDragHandle: true,
    builder: (context) => SafeArea(
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: const [
          Text(
            'Besoin d\'aide ?',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          SizedBox(height: 8),
          Text(
            'Tu peux en parler à un adulte de confiance, ou contacter '
            'gratuitement et anonymement :',
          ),
          ListTile(
            leading: Icon(Icons.emergency_outlined),
            title: Text('112 ou 17 — Danger immédiat'),
          ),
          ListTile(
            leading: Icon(Icons.favorite_outline),
            title: Text('3114 — Prévention du suicide (24h/24)'),
          ),
          ListTile(
            leading: Icon(Icons.shield_outlined),
            title: Text('3018 — Harcèlement et violences numériques'),
          ),
          ListTile(
            leading: Icon(Icons.child_care_outlined),
            title: Text('119 — Enfance en danger (24h/24)'),
          ),
          SizedBox(height: 8),
          Text(
            'Numéros valables en France. SafeLink ne contacte personne à ta place.',
            style: TextStyle(fontSize: 12),
          ),
        ],
      ),
    ),
  );
}

/// Indicateur visible de protection (barre de conversation).
class GuardianIndicator extends StatelessWidget {
  final Client client;
  const GuardianIndicator({required this.client, super.key});

  @override
  Widget build(BuildContext context) {
    final service = GuardianService.instance;
    return ListenableBuilder(
      listenable: service,
      builder: (context, _) {
        final active = service.isActive(client);
        final theme = Theme.of(context);
        return IconButton(
          tooltip: active
              ? 'Guardian actif (démonstration, analyse locale)'
              : 'Guardian inactif',
          icon: Icon(
            active ? Icons.shield : Icons.shield_outlined,
            color: active
                ? theme.colorScheme.primary
                : theme.colorScheme.onSurfaceVariant,
          ),
          onPressed: () => context.go('/rooms/settings/guardian'),
        );
      },
    );
  }
}

/// Explication d'un verdict (sans recopier le message).
class VerdictExplanation extends StatelessWidget {
  final GuardianVerdict verdict;
  const VerdictExplanation(this.verdict, {super.key});

  @override
  Widget build(BuildContext context) {
    final v = verdict;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('${actionLabel(v.action)} — mode : ${modeLabel(v.mode)}'),
        Text(
          'Incertitude : ${(v.uncertainty * 100).round()} %',
          style: const TextStyle(fontSize: 12),
        ),
        for (final s in v.signals)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              '• ${categoryLabel(s.category)} (${s.severity.name}, '
              'confiance ${(s.confidence * 100).round()} %) : ${s.reason}'
              '${s.modifiers.isEmpty ? '' : ' — atténuants/aggravants : ${s.modifiers.map((m) => m.description).join(', ')}'}',
              style: const TextStyle(fontSize: 12),
            ),
          ),
      ],
    );
  }
}
