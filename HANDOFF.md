# Passation — SafeLink v0.2.0 (7 décembre 2026)

## État
| Élément | État réel |
|---|---|
| Guardian (`packages/guardian_ia`) | 69 tests OK ; dev 139 scénarios : 0 FP / 0 FN ; **contrôle 40 : 0 FP / 85 % FN** |
| Client Flutter | `dart analyze lib` propre ; `flutter test` : 12/13 (échec = golden amont sans lib vodozemac au moment du test) |
| E2EE réel | `tools/e2ee/run_e2ee_check.sh` : 9/9, 7 événements chiffrés, 0 en clair, fédération 404 |
| Build Linux | **ÉCHEC à l'édition de liens** : `undefined reference: fribidi_get_bidi_type` (sysroot local) |
| APK Android | **non lancé** (limite atteinte) |
| iOS / macOS / Windows / Web | non compilés |
| Push GitHub | **non fait** (auth SSH non vérifiée : clé hôte github.com absente) |

## Outils installés hors dépôt
- `~/dev/flutter-3.47.9` (version amont), `~/dev/safelink-toolchain` (clang NDK, cmake/ninja SDK Android),
  `~/dev/safelink-sysroot` (paquets -dev Debian extraits), `~/dev/safelink-src` → lien ASCII vers le projet
  (contourne un bogue de `flutter analyze` avec « Vidéos »).

## Prochaines étapes
1. Linux : le plus simple est `sudo apt install clang cmake ninja-build libgtk-3-dev libsecret-1-dev libwebkit2gtk-4.1-dev libsoup-3.0-dev libpulse-dev libmpv-dev`, puis `flutter build linux`. Sinon, ajouter explicitement `-lfribidi` / vérifier l'ordre des bibliothèques avec lld.
2. `~/dev/flutter-3.47.9/bin/flutter build apk --debug` dans `~/dev/safelink-src/client`.
3. Pousser : `git push -u origin main develop upstream feature/safelink-branding feature/guardian-integration` après vérification de l'accès SSH.
4. Puis ROADMAP v0.3 (notifications masquées, rapports d'erreur, classificateur).
