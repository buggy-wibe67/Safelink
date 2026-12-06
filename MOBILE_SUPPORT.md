# Prise en charge des plateformes — v0.2.0

État **réellement vérifié** le 07/12/2026 sur Debian 13 (x86-64, 5,8 Go
de RAM), Flutter 3.47.9.

| Plateforme | Compilation | Exécution testée | Guardian | IA locale | Remarques |
|---|---|---|---|---|---|
| Linux x64 | voir `HANDOFF.md` | voir `HANDOFF.md` | règles | Ollama (CLI, données synthétiques) | En-têtes système extraits localement (pas de sudo), voir « Reproduire » |
| Android | voir `HANDOFF.md` | non (pas d'appareil ni d'émulateur lancé) | règles | aucune (Ollama impossible) | `applicationId` `io.github.buggy_wibe67.safelink` |
| iOS | **non compilé** (nécessite macOS/Xcode) | non | — | — | Identifiants préparés ; `GoogleService-Info.plist` FluffyChat à retirer |
| macOS | **non compilé** | non | — | — | Identifiants préparés |
| Windows | **non compilé** | non | — | — | Nom et icône préparés |
| Web | non compilé (Chrome absent) | non | règles | — | Fonctionnerait via `config.json` ; non vérifié |

## Contraintes mobiles

- **Ollama ne fonctionne pas sur Android ni iOS.** Sur mobile, Guardian
  utilise les règles (profils « téléphone ancien » et « milieu de gamme »).
  Un classificateur léger est prévu en v0.4 (`AI_MODELS.md`).
- Aucun téléchargement automatique de modèle, quel que soit l'appareil.
- Notifications push : la passerelle FluffyChat est retirée. Sur Android
  sans Firebase, utiliser UnifiedPush ou une passerelle auto-hébergée (à
  documenter en v0.3). Sans elles, les messages arrivent à l'ouverture de
  l'application ou par la synchronisation en arrière-plan.

## Reproduire la compilation Linux sans droits administrateur

La machine de test n'avait ni `sudo`, ni clang, cmake, ninja ou en-têtes GTK :

```bash
# 1. Chaîne de compilation à partir du SDK/NDK Android
mkdir -p ~/dev/safelink-toolchain/bin
NDK=~/Android/Sdk/ndk/28.2.13676358/toolchains/llvm/prebuilt/linux-x86_64/bin
for b in clang clang++ llvm-ar ld.lld; do ln -sf $NDK/$b ~/dev/safelink-toolchain/bin/; done
ln -sf ~/Android/Sdk/cmake/3.22.1/bin/{cmake,ninja} ~/dev/safelink-toolchain/bin/
# 2. En-têtes : paquets -dev Debian extraits (apt-get download + dpkg -x)
#    dans ~/dev/safelink-sysroot, préfixes .pc réécrits (voir HANDOFF.md)
# 3. Compilation (chemin ASCII : contourne un bogue de flutter analyze/LSP
#    avec « Vidéos »)
export PATH=~/dev/safelink-toolchain/bin:$PATH
export PKG_CONFIG_PATH=~/dev/safelink-sysroot/usr/lib/x86_64-linux-gnu/pkgconfig:~/dev/safelink-sysroot/usr/share/pkgconfig:/usr/lib/x86_64-linux-gnu/pkgconfig:/usr/share/pkgconfig
cd ~/dev/safelink-src/client && ~/dev/flutter-3.47.9/bin/flutter build linux --release
```

Avec des droits administrateur, la voie normale est plus simple :

```bash
sudo apt install clang cmake ninja-build pkg-config libgtk-3-dev libsecret-1-dev libwebkit2gtk-4.1-dev libsoup-3.0-dev libpulse-dev libmpv-dev
```
