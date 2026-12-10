# Passation — SafeLink (état au 10/12/2026)

Le travail se poursuit sur un **autre ordinateur (ServeurIA)**, à partir de
GitHub : `git@github.com:buggy-wibe67/Safelink.git`.

## Branches

| Branche | Contenu |
|---|---|
| `feature/family-v04` | **la plus récente** : V0.2 + V0.3 + V0.4 (à reprendre ici) |
| `feature/guardian-v03` | V0.3 seule |
| `develop` | V0.2 |
| `main` | V0.1 seulement (V0.2+ pas encore fusionnées) |
| `upstream` | FluffyChat v2.11.6 intact (`6bad490e`) |
| `feature/safelink-branding`, `feature/guardian-integration` | étapes V0.2 |

**Aucun tag n'est posé.** Les fusions `feature/family-v04 → develop → main`
et les tags `v0.2.0` à `v0.4.0` restent à faire, après les vérifications finales.

## Fait (vérifié)

| Élément | Résultat |
|---|---|
| Build Linux release | OK, lancé, capture `docs/screenshots/linux-accueil.png` |
| APK Android debug | OK (284 Mo, toutes architectures) |
| E2EE réel (V0.2) | 9/9 étapes, 0 message en clair côté serveur (`docs/reports/e2ee-verification.md`) |
| Guardian (paquet) | **147 tests OK** ; taxonomie 17 catégories, règles versionnées, contexte, décision déterministe (8 actions), filtre de confidentialité, classificateur, adaptateur LLM local |
| Corpus | 928 scénarios (dev / val / test disjoints) |
| Benchmarks | `BENCHMARKS.md` (règles, classificateur, hybride, 3 LLM) |
| Guardian Lab | écran de développement (debug ou `SAFELINK_DEV_TOOLS=true`) |
| Family (paquet) | **22 tests OK** : rôles, association, profils, alertes, notifications, abus |
| Client | 13 tests SafeLink OK (Guardian + Family) ; `dart analyze lib` propre à la dernière analyse |
| Notifications | sans contenu par défaut (Android, iOS, bureau) |
| Firebase FluffyChat | clé retirée (gabarit) ; reste dans l'historique ancien (clé déjà publique chez FluffyChat) |
| Déploiement | `scripts/` + Compose consolidé + `DEPLOYMENT.md` |

## En cours ou non fait

| Élément | État |
|---|---|
| Mesure Qwen3-4B | **interrompue** (fin de session) : `tools/llm/bench_llm.sh 100 Qwen3-4B-Q4_K_M.gguf` |
| Analyse du client après les derniers changements (notifications, plist) | **non refaite** : `dart analyze lib` |
| Suite complète `flutter test` + `tools/e2ee/run_e2ee_check.sh` avec la nouvelle étape « alerte Matrix » | **non relancée** |
| Build Web | non tenté |
| Docs à mettre à jour | README, CHANGELOG, ROADMAP, ARCHITECTURE, SECURITY, PRIVACY, THREAT_MODEL, UPSTREAM, LICENSES, AI_MODELS, GUARDIAN_ENGINE, MOBILE_SUPPORT ; à créer : TEST_REPORT.md, SESSION_REPORT.md |
| Fusions, tags, rapport final | non faits |
| iOS / macOS / Windows | impossibles ici (`BLOCKERS.md`) |

Déjà rédigés : `ALERT_POLICY.md`, `FAMILY_ARCHITECTURE.md`,
`DEPLOYMENT.md`, `BLOCKERS.md`, `KNOWN_ISSUES.md`, `NEXT_STEPS.md`, `BENCHMARKS.md`.

## À installer sur la nouvelle machine

1. **Flutter 3.47.9** (version de l'amont, `client/.fvmrc`) :

   ```bash
   git clone -b 3.47.9 --depth 1 https://github.com/flutter/flutter.git ~/dev/flutter-3.47.9
   ```

2. Linux : de préférence
   `sudo apt install clang cmake ninja-build pkg-config libgtk-3-dev libsecret-1-dev libwebkit2gtk-4.1-dev libsoup-3.0-dev libpulse-dev libmpv-dev`.
   Sans sudo : voir `MOBILE_SUPPORT.md` (chaîne NDK et sysroot local).
3. Android : SDK, NDK 28.2, plateforme 37.0, puis :

   ```bash
   rustup target add aarch64-linux-android armv7-linux-androideabi x86_64-linux-android
   ```

   `scripts/build-android.sh` force `RUSTC` (le `rustc` système n'a pas les
   bibliothèques Android).
4. Docker (Synapse, PostgreSQL) pour `scripts/install.sh`, `scripts/start.sh`
   et le test E2EE.
5. Bibliothèque vodozemac pour les tests :
   `cd client && ./scripts/prepare_vodozemac.sh` (version 0.9.1, cargo).
6. LLM (facultatif) : llama.cpp
   `llama-bXXXXX-bin-ubuntu-x64.tar.gz` (releases ggml-org), et les modèles
   GGUF Qwen (Hugging Face, SHA-256 vérifiés : voir `BENCHMARKS.md`) dans
   `~/dev/llm-models`.
7. Si le chemin du dépôt contient un caractère non ASCII (« Vidéos »),
   `flutter analyze` plante : utiliser `dart analyze` ou un lien symbolique ASCII.

## Commandes utiles

```bash
cd packages/guardian_ia && dart test && dart run bin/benchmark_suite.dart --split all
cd packages/safelink_family && dart test
cd client && flutter test
scripts/install.sh && scripts/start.sh && scripts/status.sh
FLUTTER=$(which flutter) tools/e2ee/run_e2ee_check.sh
scripts/build-linux.sh ; scripts/build-android.sh
```

**Rappel** : aucune protection réelle de mineurs ne doit être activée sans
validation humaine, juridique, technique et spécialisée (`BLOCKERS.md`).
