# Architecture — SafeLink v0.2.0

```
 Appareil                                                    Serveur privé
┌───────────────────────────────────────────────────────┐   ┌─────────────────────┐
│ client/ (fork FluffyChat v2.11.6, Flutter)             │   │ infra/synapse       │
│                                                        │   │ Synapse v1.166.0    │
│  Interface FluffyChat ──points d'accroche──┐           │   │ + PostgreSQL 17     │
│                                            ▼           │   │ fédération : off    │
│  lib/safelink/guardian/                                │   │ inscription : fermée│
│   ├ guardian_hooks.dart   (avant envoi / affichage)    │   │ E2EE par défaut     │
│   ├ guardian_service.dart (réglages, démo, garde-fous) │   │                     │
│   ├ matrix_bridge.dart    (SEULE couche Matrix)        │   │ ne stocke que des   │
│   └ ui/ (tableau de bord, démo, adulte de confiance)   │   │ m.room.encrypted    │
│                    │ texte déjà déchiffré              │   └──────────▲──────────┘
│                    ▼                                   │              │
│  packages/guardian_ia (Dart pur, Apache-2.0)           │              │ HTTPS (proxy)
│   analyse → inférence → politique → alertes            │              │
│   confidentialité · adulte de confiance · modèles      │              │
│                                                        │              │
│  SDK Matrix Dart 16.0.4 + vodozemac (Olm/Megolm) ──────┼──────────────┘
│   (non modifiés)                                       │
└───────────────────────────────────────────────────────┘
```

## Flux d'un message

**Envoi** : saisie → `guardianBeforeSend()` (si Guardian est actif : verdict
local ; l'utilisateur peut toujours envoyer) → `room.sendTextEvent()` → le
SDK chiffre (Megolm) → le serveur reçoit un `m.room.encrypted`.

**Réception** : le serveur relaie un `m.room.encrypted` → le SDK déchiffre
sur l'appareil → `MessageContent` → `GuardianMessageGate` (si actif :
verdict en mémoire, masquage avec « Afficher quand même », « Pourquoi ? »,
« Contester », aide).

## Garde-fous de Guardian (v0.2)

L'analyse n'a lieu que si **toutes** ces conditions sont réunies :
1. l'utilisateur a activé le **mode démonstration** dans l'écran Guardian ;
2. le compte appartient à un **serveur de démonstration**
   (`SafeLinkConfig.demoServerNames`) ;
3. le sens (reçu / envoyé) est activé dans les réglages.

Le moteur utilisé est celui des règles (aucun modèle installé). Ollama n'est
utilisable que depuis l'outil en ligne de commande, sur données synthétiques.

## Séparation des responsabilités

Voir le tableau dans `GUARDIAN_ENGINE.md`. Seul `matrix_bridge.dart` dépend
du SDK Matrix. Il ne transmet que le texte, le sens et une **clé opaque**
(hachage salé) de l'expéditeur. Il ne touche jamais aux clés.

## Configuration et auto-hébergement

| Moyen | Plateforme | Exemple |
|---|---|---|
| Compilation | toutes | `flutter build linux --dart-define=SAFELINK_HOMESERVER=https://matrix.exemple.fr --dart-define=SAFELINK_LOCK_HOMESERVER=true` |
| Fichier local | Linux / macOS / Windows | `~/.config/safelink/config.json` : `{"defaultHomeserver": "https://matrix.exemple.fr"}` |
| `config.json` servi | Web | mécanisme FluffyChat |
| Configuration gérée (MDM) | Android / iOS | mécanisme FluffyChat |

Serveur par défaut : `http://localhost:8008` (environnement de test local).

## Serveur

`infra/synapse/` : voir son README. Vérification automatique :
`tools/e2ee/run_e2ee_check.sh`.

## Étude comparative

`docs/01-etude-comparative.md` (v0.1, mise à jour v0.2).
