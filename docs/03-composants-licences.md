# 03 — Composants réutilisés, modifications et obligations de licence

## Composants réutilisés

| Composant | Version de référence | Licence | Usage | Modifié ? |
|---|---|---|---|---|
| FluffyChat | v2.11.6 | AGPL-3.0-or-later | Base du client | **Oui** (fork) |
| Matrix Dart SDK (`matrix`) | ^18 (épinglé par FluffyChat) | AGPL-3.0-or-later | Protocole, E2EE | Non |
| vodozemac / flutter_vodozemac | 0.10.x | Apache-2.0 | Primitives Olm/Megolm | Non |
| Synapse | v1.166.0 | AGPL-3.0-only ou commerciale | Serveur | Non (configuration seulement) |
| PostgreSQL | 17 | PostgreSQL License | Base serveur | Non |
| `http` (Dart) | ^1.2 | BSD-3-Clause | Guardian → Ollama | Non |
| Ollama (optionnel, poste) | — | MIT | LLM local | Non |
| Modèle LLM (ex. Llama 3.2 3B) | — | **Licence propre au modèle** | Classification | Non — licence à vérifier par modèle |

Composants **étudiés mais non retenus** en v1 : Element X, Element Web,
Element Call, Matrix Rust SDK (voir `01-etude-comparative.md`).

## Modifications apportées / prévues

| Où | Nature | Statut |
|---|---|---|
| `packages/guardian_ia/` | Code original SafeLink | Fait (v0.1.0, 25 tests) |
| `infra/synapse/` | Configuration originale (fédération off, inscription fermée, E2EE par défaut, vie privée) | Fait, testé |
| Fork FluffyChat : nom, identifiants d'app, logo, icônes | Remplacement obligatoire (logo « tous droits réservés ») | À faire |
| Fork FluffyChat : `lib/safelink/` + 2 points d'accroche | Intégration Guardian | À faire |
| Fork FluffyChat : `config.sample.json` / serveur par défaut | Pointer vers l'instance privée, retirer `recommended_homeservers.json` | À faire |

Chaque fichier modifié du fork recevra une ligne
`SPDX-FileCopyrightText: <année> SafeLink` en plus des mentions existantes
(le dépôt amont utilise REUSE ; on conserve ce format).

## Obligations de licence

### AGPL-3.0 (FluffyChat, Dart SDK)
1. **Distribuer le source complet et correspondant** de l'application SafeLink
   (fork + Guardian + dépendances modifiées) sous AGPL-3.0-or-later, à toute
   personne recevant l'application : lien visible dans l'app (« À propos ») vers
   le dépôt public au **tag exact** de la version installée.
2. **§13 (usage réseau)** : si une version modifiée est proposée via le réseau
   (ex. client Web hébergé), offrir le source aux utilisateurs distants.
3. **Conserver** les mentions de copyright, la licence, et **indiquer les
   modifications** (date + nature) dans les fichiers modifiés.
4. Pas de restrictions supplémentaires (pas de DRM empêchant de remplacer
   l'app, pas de clause contractuelle contraire).
5. Le paquet `guardian_ia` peut avoir sa propre licence **compatible**
   (AGPL, Apache-2.0, MIT…) ; une fois intégré, l'application entière est
   distribuée sous AGPL. **Choix de licence de `guardian_ia` : à décider.**

### Ressources de FluffyChat
- **Logo et icônes : tous droits réservés → à remplacer.**
- Sons (`assets/sounds/`, Pixabay) : CC-BY-4.0 → attribution dans « À propos »
  ou remplacement.
- `assets/sas-emoji.json` : Apache-2.0 (Matrix Foundation) → conserver la mention.

### Synapse (AGPL-3.0-only)
- Utilisé sans modification : aucune obligation particulière au-delà de la
  licence. Si on le modifie, publier le source modifié aux utilisateurs (§13).

### Apache-2.0 (vodozemac)
- Conserver `LICENSE` et `NOTICE` éventuels dans la distribution
  (écran des licences tierces généré par Flutter : `showLicensePage`).

### Modèles LLM
- Chaque modèle a sa licence (ex. Llama Community License, Apache-2.0 pour
  d'autres). Vérifier usage commercial, attribution et restrictions avant
  d'en recommander un.

### Magasins d'applications
- Compatibilité AGPL / conditions de l'App Store : **avis juridique requis**
  avant publication iOS.

## Contrôle automatique
Le fork conserve `licenses.yaml` et le contrôle CI de FluffyChat
(`dart run license_checker check-licenses -c licenses.yaml --problematic`),
qui refuse toute dépendance sous licence incompatible.
