# Rapport de tests — SafeLink (branche `feature/family-v04`)

Date : 14/12/2026. Machine : ServeurIA (Intel i7-4710HQ, 15 Go, Debian 13),
Flutter 3.47.9 / Dart 3.12.2 (`~/dev/flutter-3.47.9`). Données de test
**synthétiques et comptes fictifs uniquement**.

| Suite | Commande | Résultat |
|---|---|---|
| Guardian (paquet) | `cd packages/guardian_ia && dart analyze --fatal-infos && dart test` | analyse propre, **147/147** |
| Family (paquet) | `cd packages/safelink_family && dart analyze --fatal-infos && dart test` | analyse propre, **22/22** |
| Client : analyse | `cd client && dart analyze lib test` | aucun problème |
| Client : tests unitaires et widgets | `flutter test` hors `test/screenshots` | **19 OK**, 10 ignorés (E2EE sans serveur) |
| Client : captures d'origine FluffyChat | `flutter test test/screenshots` | **échec attendu** (images de boutique FluffyChat, voir `KNOWN_ISSUES.md`) |
| E2EE réel (Synapse éphémère 127.0.0.1) | `FLUTTER=… tools/e2ee/run_e2ee_check.sh` | **10/10 étapes**, 0 message ni résumé d'alerte en clair en base, fédération fermée (404) |
| LLM locaux (Ollama) | `tools/llm/bench_ollama.sh 100` | qwen3 0.6b / 1.7b / 4b mesurés : `BENCHMARKS.md` |

## Étapes E2EE

connexion, DM chiffré, groupe à 3, compteur de notifications, verdict
Guardian sur message déchiffré, **alerte minimisée transportée par salon
chiffré** (nouvelle), sessions multiples, vérification SAS émojis, blocage
d'un contact, déconnexion. Côté serveur : 8 événements `m.room.encrypted`,
0 `m.room.message` en clair, 0 occurrence du marqueur.

## Corrections faites pendant cette campagne

- Test « alerte Matrix » : il lisait `Room.lastEvent`, qui ignore les types
  d'événements personnalisés ; il écoute désormais `onTimelineEvent`. Le
  code de transport n'a pas changé.
- `OllamaEngine` : raisonnement Qwen3 désactivé (`think: false`) et
  `num_predict` borné à 200, comme l'adaptateur llama.cpp.
- CI : captures d'origine exclues de `flutter test`.

## Non testé ici

Build Web, iOS, macOS, Windows (`BLOCKERS.md`) ; affichage réel des
notifications système ; consommation énergétique ; mesures sur téléphone.
