# Relation avec FluffyChat (amont) et mises à jour de sécurité

## Version amont utilisée

| Élément | Valeur |
|---|---|
| Projet | FluffyChat — https://github.com/krille-chan/fluffychat |
| Version | **v2.11.6**, dernière version publiée au 07/12/2026 (publiée le 19/11/2026) |
| Commit | `6bad490e63759f45a9ca0c08f4689d519abe72a9` |
| Licence | AGPL-3.0-or-later |
| SDK Matrix verrouillé | `matrix` 16.0.4, `vodozemac` 0.9.1, `flutter_vodozemac` 0.9.0 |
| Flutter attendu | 3.47.9 (`client/.fvmrc`) |

## Organisation Git

```
main                          versions stables SafeLink (tag v0.2.0)
develop                       intégration
feature/safelink-branding     identité, configuration, mentions légales
feature/guardian-integration  Guardian dans le client
upstream                      arbre FluffyChat v2.11.6 intact (commit squash 0d14828)
remote upstream-fluffychat    https://github.com/krille-chan/fluffychat
```

Le client est importé dans `client/` par **`git subtree --squash`**. Ce
choix plutôt qu'un fork complet se justifie :
- le dépôt FluffyChat pèse environ 3 Go d'historique, contre 17 Mo pour
  l'arbre d'une version ;
- un seul dépôt contient le client, Guardian, l'infrastructure et la
  documentation ;
- `git subtree merge --squash` fusionne une nouvelle version amont **par
  tag** en trois voies, avec l'import précédent comme base. Le commit squash
  mentionne `git-subtree-split: 6bad490e…`, ce qui assure la traçabilité.

## Procédure de mise à jour amont

```bash
git checkout develop
git fetch --depth=1 upstream-fluffychat refs/tags/vX.Y.Z:refs/upstream-tags/fluffychat-vX.Y.Z
git subtree merge --prefix=client --squash refs/upstream-tags/fluffychat-vX.Y.Z \
  -m "Fusion FluffyChat vX.Y.Z"
# Conflits sur client/lib/l10n/*.arb : prendre la version amont, puis
python3 tools/branding/rebrand_l10n.py client/lib/l10n
# Conflits sur les icônes : garder les nôtres, ou régénérer :
python3 tools/branding/generate_icons.py client
# Vérifications
(cd packages/guardian_ia && dart test)
(cd client && flutter test)
FLUTTER=flutter tools/e2ee/run_e2ee_check.sh
git branch -f upstream <commit squash créé>   # nouvelle référence amont
```

Délais cibles : correctif critique (E2EE, exécution de code) sous **72 h** ;
autres mises à jour sous 2 semaines.

## Veille

Surveiller (« Watch → Custom → Releases + Security advisories ») :
FluffyChat, `famedly/matrix-dart-sdk`, `matrix-org/vodozemac`,
`famedly/dart-vodozemac`, `element-hq/synapse`, et les annonces de
sécurité de matrix.org. Vérifier les dépendances Dart avec `dart pub
outdated` et `osv-scanner --lockfile client/pubspec.lock`.

## Différences entre SafeLink et FluffyChat

**Les modifications sont isolées autant que possible** : le code SafeLink
est dans `client/lib/safelink/` (11 fichiers ajoutés). Le code amont n'est
touché que par de courts points d'accroche, marqués d'un commentaire
`// SafeLink :`.

### Code Dart modifié (points d'accroche)

| Fichier | Modification |
|---|---|
| `lib/config/app_config.dart` | couleur, identifiants d'application, schémas d'URL, liens vers le dépôt SafeLink, inscription fermée |
| `lib/config/setting_keys.dart` | nom, serveur par défaut configurable, pas de passerelle push tierce, pas de vérification de mise à jour, liens de confidentialité ; chargement du `config.json` local sur bureau |
| `lib/config/routes.dart` | routes `/rooms/settings/guardian` (+ `demo`, `parental`) |
| `lib/main.dart` | enregistrement des notices de licence SafeLink |
| `lib/pages/chat/chat.dart` | contrôle Guardian avant envoi |
| `lib/pages/chat/chat_view.dart` | indicateur de protection |
| `lib/pages/chat/events/message_content.dart` | filtre Guardian à l'affichage (après déchiffrement) |
| `lib/pages/intro/intro_page.dart` | textes d'accueil SafeLink |
| `lib/pages/settings/settings_view.dart` | entrée « Guardian » |
| `lib/pages/sign_in/view_model/sign_in_view_model.dart` | pas de liste de serveurs publics |
| `lib/utils/platform_infos.dart` | « À propos » : mentions légales, crédits, sources |

### Code ajouté

`lib/safelink/` (configuration, mentions légales, textes, pont Matrix,
service, interface Guardian) ; `test/safelink_guardian_test.dart` ;
`test/safelink_e2ee_test.dart`.

### Identité et plateformes

- Icônes, logos, bannière, mascotte : **toutes remplacées** (logo original
  SafeLink, `tools/branding/generate_icons.py`).
- Traductions : « FluffyChat » → « SafeLink » dans les valeurs, dans
  41 langues (`tools/branding/rebrand_l10n.py`). Les textes de soutien au
  projet amont sont conservés.
- Android : `applicationId` = `io.github.buggy_wibe67.safelink` (l'espace de
  noms Kotlin reste `chat.fluffy.fluffychat`, pour limiter les conflits),
  libellé, schémas `safelink://` et `safelink.auth`.
- Linux : binaire `safelink`, identifiant `io.github.buggy_wibe67.safelink`,
  titre de fenêtre.
- Windows, Web : nom, titre, métadonnées.
- iOS, macOS : identifiants de bundle, groupes d'applications, textes ;
  **non compilés**. Le fichier `ios/Runner/GoogleService-Info.plist` est la
  configuration Firebase **de FluffyChat** : à retirer ou remplacer avant
  toute publication iOS.

### Dépendances ajoutées

`guardian_ia` (chemin local, Apache-2.0), qui apporte `crypto` (BSD-3-Clause).
`pubspec.lock` a été régénéré avec Flutter 3.47.9.
