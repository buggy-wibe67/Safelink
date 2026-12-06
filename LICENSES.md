# Licences et obligations

## Licences du dépôt

| Partie | Licence | Fichier |
|---|---|---|
| `client/` (dérivé de FluffyChat) | **AGPL-3.0-or-later** | `client/LICENSE`, `client/LICENSES/` |
| `packages/guardian_ia/` (code original) | **Apache-2.0** | `packages/guardian_ia/LICENSE` |
| `tools/`, `infra/`, documentation | Apache-2.0 (en-têtes SPDX) | — |
| Logo SafeLink (`tools/branding/`) | Apache-2.0, création originale | — |

L'application distribuée (client + Guardian) forme un tout couvert par
l'**AGPL-3.0-or-later**. Guardian reste réutilisable seul sous Apache-2.0,
licence compatible avec l'AGPL-3.0.

## Vérification des dépendances de Guardian

| Dépendance | Licence | Compatible Apache-2.0 / AGPL |
|---|---|---|
| `http` | BSD-3-Clause | oui |
| `crypto` | BSD-3-Clause | oui |
| dépendances transitives (`async`, `collection`, `meta`, `path`, `typed_data`, `http_parser`, `source_span`, `string_scanner`, `term_glyph`, `web`) | BSD-3-Clause (projet Dart) | oui |

## Obligations AGPL (client)

1. **Source complet et correspondant** : publié sur
   https://github.com/buggy-wibe67/Safelink. Chaque binaire distribué doit
   correspondre à un tag (`v0.2.0`). Le lien est visible dans « À propos ».
2. **§13 (usage réseau)** : une version Web hébergée doit proposer le source
   à ses utilisateurs (même lien).
3. **Mentions conservées** : `client/LICENSE`, `client/LICENSES/`, en-têtes
   SPDX et `REUSE.toml` amont inchangés. Les fichiers ajoutés portent
   `SPDX-FileCopyrightText: 2026 SafeLink contributors`.
4. **Modifications indiquées** : liste dans `UPSTREAM.md` ; commentaires
   `// SafeLink :` dans le code amont modifié ; historique Git.
5. **Pas de restriction supplémentaire** imposée aux utilisateurs.
6. **Licences tierces dans l'application** : page « Licences » de Flutter
   (générée automatiquement), complétée par les notices SafeLink, Guardian
   et ressources (`lib/safelink/branding/legal.dart`).

## Ressources FluffyChat (v2.11.6, d'après `client/REUSE.toml`)

| Ressource | Licence | Traitement dans SafeLink |
|---|---|---|
| Logo, icônes (Fabiyamada) | CC-BY-4.0 | **Remplacés** |
| Mascotte, bannière (Christian Kußowski) | LicenseRef-All-Rights-Reserved | **Remplacées** |
| Sons de notification (Pixabay) | CC-BY-4.0 | Conservés, attribution dans les licences |
| `assets/sas-emoji.json` (Matrix Foundation) | Apache-2.0 | Conservé |

Correction par rapport à l'étude v0.1 : à la version v2.11.6, le **logo**
est sous CC-BY-4.0. C'est la **mascotte et la bannière** qui sont « tous
droits réservés ». Tout a été remplacé de toute façon.

## Composants serveur et outils

| Composant | Licence | Usage |
|---|---|---|
| Synapse v1.166.0 | AGPL-3.0-only ou commerciale | Non modifié (configuration seulement) |
| PostgreSQL 17 | PostgreSQL License | Non modifié |
| vodozemac / dart-vodozemac | Apache-2.0 | Non modifiés |
| Matrix Dart SDK 16.0.4 | AGPL-3.0-or-later | Non modifié |

## Modèles d'IA

Aucun modèle n'est distribué en v0.2. La politique de licences des modèles
est appliquée par `LicensePolicy` (voir `AI_MODELS.md`).

## Points nécessitant un avis juridique

- Publication sur l'App Store sous AGPL.
- Licences de modèles à conditions (Gemma, Llama, Qwen).
- Marque « SafeLink » : vérifier les antériorités avant diffusion publique.
