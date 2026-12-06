// SPDX-FileCopyrightText: 2026 SafeLink contributors
// SPDX-License-Identifier: AGPL-3.0-or-later

// Points d'intégration de Guardian dans l'interface FluffyChat :
// * avant envoi (texte encore en clair sur l'appareil, avant chiffrement) ;
// * à l'affichage d'un message reçu (après déchiffrement légitime).
//
// L'utilisateur garde toujours la main : il peut envoyer ou afficher quand
// même, et contester. Rien n'est transmis ni enregistré.

import 'package:guardian_ia/guardian_ia.dart';
import 'package:material_ui/material_ui.dart';
import 'package:matrix/matrix.dart';

import 'guardian_service.dart';
import 'matrix_bridge.dart';
import 'ui/guardian_common.dart';

/// Renvoie `true` si l'envoi peut continuer.
Future<bool> guardianBeforeSend(
  BuildContext context,
  Room room,
  String text,
  Timeline? timeline,
) async {
  final service = GuardianService.instance;
  final GuardianVerdict? v;
  try {
    v = await service.analyzeOutgoing(text, room.client, timeline);
  } catch (_) {
    return true; // une erreur de Guardian ne bloque jamais la messagerie
  }
  if (v == null || !context.mounted) return true;

  if (v.offerSupport) {
    final send = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.favorite_outline),
        title: const Text('Tu traverses un moment difficile ?'),
        content: const Text(
          'Tu n\'es pas seul·e. Ton message sera envoyé si tu le souhaites. '
          'Tu peux aussi parler à quelqu\'un dès maintenant.',
        ),
        actions: [
          TextButton(
            onPressed: () => showGuardianHelp(context),
            child: const Text('Voir l\'aide'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Envoyer'),
          ),
        ],
      ),
    );
    return send ?? true;
  }

  if (v.action == GuardianAction.confirmOrHide ||
      v.action == GuardianAction.protect) {
    final send = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.shield_outlined),
        title: const Text('Avant d\'envoyer…'),
        content: SingleChildScrollView(child: VerdictExplanation(v!)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Modifier'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Envoyer quand même'),
          ),
        ],
      ),
    );
    return send ?? false;
  }

  if (v.action == GuardianAction.inform && v.signals.isNotEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Guardian : ${v.signals.first.reason}. Vérifie que tu veux le partager.',
        ),
      ),
    );
  }
  return true;
}

/// Enveloppe l'affichage d'un message reçu.
class GuardianMessageGate extends StatefulWidget {
  final Event event;
  final Timeline? timeline;
  final Widget child;

  const GuardianMessageGate({
    required this.event,
    required this.timeline,
    required this.child,
    super.key,
  });

  @override
  State<GuardianMessageGate> createState() => _GuardianMessageGateState();
}

class _GuardianMessageGateState extends State<GuardianMessageGate> {
  bool _revealed = false;

  @override
  Widget build(BuildContext context) {
    final service = GuardianService.instance;
    if (!service.isActive(widget.event.room.client) ||
        !MatrixGuardianBridge.isAnalyzable(widget.event)) {
      return widget.child;
    }
    return FutureBuilder<GuardianVerdict?>(
      future: service.analyzeEvent(widget.event, widget.timeline),
      builder: (context, snap) {
        final v = snap.data;
        if (v == null) return widget.child;
        final contested = service.contested.contains(widget.event.eventId);
        final hide =
            !_revealed &&
            !contested &&
            v.action.index >= GuardianAction.confirmOrHide.index;
        final theme = Theme.of(context);
        final banner = <Widget>[
          if (v.offerSupport)
            _Banner(
              icon: Icons.favorite_outline,
              text: widget.event.senderId == widget.event.room.client.userID
                  ? 'Besoin d\'en parler ? De l\'aide existe.'
                  : 'Cette personne semble en difficulté. Voici comment l\'aider.',
              action: TextButton(
                onPressed: () => showGuardianHelp(context),
                child: const Text('Aide'),
              ),
            ),
          if (v.action == GuardianAction.inform && v.signals.isNotEmpty)
            _Banner(
              icon: Icons.info_outline,
              text: 'Guardian : ${v.signals.first.reason}',
            ),
        ];
        if (!hide) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [widget.child, ...banner],
          );
        }
        return Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.shield, color: theme.colorScheme.primary),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      'Message masqué par Guardian : '
                      '${v.categories.map(categoryLabel).join(', ')}',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              const Text(
                'Analyse locale, rien n\'a été transmis.',
                style: TextStyle(fontSize: 12),
              ),
              Wrap(
                spacing: 4,
                children: [
                  TextButton(
                    onPressed: () => setState(() => _revealed = true),
                    child: const Text('Afficher quand même'),
                  ),
                  TextButton(
                    onPressed: () => showDialog(
                      context: context,
                      builder: (context) => AlertDialog(
                        title: const Text('Pourquoi ?'),
                        content: SingleChildScrollView(
                          child: VerdictExplanation(v),
                        ),
                      ),
                    ),
                    child: const Text('Pourquoi ?'),
                  ),
                  TextButton(
                    onPressed: () {
                      service.contested.add(widget.event.eventId);
                      setState(() {});
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Contestation notée sur cet appareil (non transmise).',
                          ),
                        ),
                      );
                    },
                    child: const Text('Contester'),
                  ),
                  if (v.action == GuardianAction.protect)
                    TextButton(
                      onPressed: () => showGuardianHelp(context),
                      child: const Text('Aide'),
                    ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _Banner extends StatelessWidget {
  final IconData icon;
  final String text;
  final Widget? action;
  const _Banner({required this.icon, required this.text, this.action});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16),
        const SizedBox(width: 6),
        Flexible(child: Text(text, style: const TextStyle(fontSize: 12))),
        ?action,
      ],
    ),
  );
}
