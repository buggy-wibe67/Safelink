# 02 — Architecture : E2EE préservé et Guardian IA local

## Vue d'ensemble

```
 Appareil de l'utilisateur                                 Serveur privé
┌──────────────────────────────────────────────┐        ┌──────────────────┐
│ Client SafeLink (fork FluffyChat, Flutter)    │        │ Synapse          │
│                                               │        │ fédération: off  │
│  saisie ──► [Guardian] ──► Matrix Dart SDK ──►│──TLS──►│ ne voit que du   │
│              verdict       chiffrement Megolm │ chiffré│ contenu chiffré  │
│                            (vodozemac)        │        └──────────────────┘
│  affichage ◄─ [Guardian] ◄─ déchiffrement ◄───│
│                                               │
│  Guardian IA (packages/guardian_ia, Dart pur) │
│   normalisation → règles → (LLM local) → politique
│                         │                     │
│                 Ollama 127.0.0.1 (bureau)     │
└──────────────────────────────────────────────┘
```

## Invariants de sécurité (non négociables)

1. **Le chiffrement de bout en bout n'est pas modifié.** Aucun changement dans
   le Dart SDK ni dans vodozemac. Pas de séquestre de clés, pas de « device
   fantôme », pas de copie en clair vers le serveur.
2. **L'analyse se fait sur l'appareil**, sur du texte qui y est déjà en clair
   (avant chiffrement à l'envoi, après déchiffrement à la réception).
3. **Guardian n'émet aucune requête réseau hors de l'appareil.**
   L'adaptateur Ollama refuse toute adresse qui n'est pas de bouclage
   (`localhost`, `127.0.0.0/8`, `::1`) — c'est testé.
4. **Rien n'est persisté** par Guardian : ni texte, ni verdict. Le client peut
   garder un cache mémoire des verdicts par identifiant d'événement.
5. **Panne = dégradé, jamais bloquant** : si le LLM est absent ou répond mal,
   seules les règles s'appliquent (`verdict.degraded == true`).
6. Toute future fonction d'alerte (ex. prévenir un parent) devra être
   **explicite, avec consentement, sans contenu du message**, et transiter par
   un message Matrix **chiffré** ordinaire. Hors périmètre v1.

## Guardian IA — composants

| Fichier | Rôle |
|---|---|
| `models.dart` | Types : message, signal, gravité, action, verdict |
| `normalizer.dart` | Minuscules, accents, leetspeak, répétitions, invisibles, pleine chasse, forme compacte |
| `rules.dart` | `TermRule` (mots, sans faux positifs de sous-chaîne), `PatternRule` (regex), chargement JSON |
| `default_rules.dart` | Jeu de démonstration FR (détresse, menaces, harcèlement, manipulation, arnaques, données perso) |
| `policy.dart` | Seuils → `allow` / `warn` / `confirmOrHide` / `block` ; profils enfant, ado, adulte |
| `llm.dart` | Interface `LlmAnalyzer` + `OllamaAnalyzer` (bouclage uniquement, délai, sortie JSON validée) |
| `engine.dart` | Façade `GuardianEngine.evaluate()` |

Le LLM n'est consulté que si les règles n'ont rien trouvé de grave (réglable),
pour limiter latence et consommation.

## Intégration prévue dans le fork FluffyChat

Code SafeLink regroupé dans `lib/safelink/` du fork pour limiter les conflits :

- `lib/safelink/guardian_provider.dart` : instancie `GuardianEngine` selon le
  profil de l'appareil.
- **Sortant** (`lib/pages/chat/chat.dart`, `send()`) : avant
  `room.sendTextEvent`, `evaluate(outgoing)` ; `confirmOrHide` → boîte de
  confirmation ; `block` → envoi annulé + écran d'aide.
- **Entrant** (`lib/pages/chat/events/message_content.dart`) : pour les
  `m.room.message` déchiffrés, `confirmOrHide` → contenu flouté avec bouton
  « Afficher » ; `block` → masqué + aide / signalement.

## Plateformes et LLM local

- **Linux / macOS / Windows** : Ollama local possible.
- **Android / iOS** : Ollama ne tourne pas ; v1 = règles seules. L'interface
  `LlmAnalyzer` permet d'ajouter plus tard un moteur embarqué (llama.cpp,
  MediaPipe LLM Inference, Core ML) sans toucher au reste.
- **Web** : règles seules.
