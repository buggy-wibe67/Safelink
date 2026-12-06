# 01 — Étude comparative des briques Matrix

> **Mise à jour v0.2 (07/12/2026).** Recommandation appliquée : SafeLink est
> un fork de FluffyChat **v2.11.6** (commit `6bad490e`). Corrections : à ce
> tag, le logo FluffyChat est sous **CC-BY-4.0** ; ce sont la mascotte et la
> bannière qui sont « tous droits réservés ». Tout a été remplacé. Le SDK
> verrouillé par v2.11.6 est `matrix` **16.0.4** (et non ^18, qui était la
> branche principale). Les documents 02 à 04 sont remplacés par
> `ARCHITECTURE.md`, `LICENSES.md` et `UPSTREAM.md` à la racine.

*Données relevées le 6 décembre 2026 directement dans les dépôts sources
(clone du jour, fichiers `LICENSE*`, en-têtes SPDX, `pubspec.yaml`,
`CHANGELOG`). À revérifier avant toute décision juridique.*

## 1. Synthèse

| Projet | Rôle | Langage | Licence (vérifiée) | Plateformes | Dernière activité |
|---|---|---|---|---|---|
| **FluffyChat** | Client | Dart / Flutter | AGPL-3.0-or-later (logo : tous droits réservés, sons : CC-BY-4.0) | Android, iOS, Linux, macOS, Windows, Web | v2.11.6, commit du 06/12/2026 |
| **Element X** | Client | Kotlin (Android), Swift (iOS) sur Rust SDK (FFI) | AGPL-3.0-only **ou** licence commerciale Element | Android, iOS uniquement | commit du 04/12/2026 |
| **Element Web** | Client | TypeScript / React (crypto Rust en WASM) | AGPL-3.0-or-later **ou** GPL-3.0-or-later **ou** commerciale | Web (+ Desktop via Electron) | commit du 04/12/2026 |
| **Matrix Dart SDK** (famedly) | SDK client | Dart (crypto : vodozemac via liaison Rust) | AGPL-3.0-or-later | Toutes celles de Dart/Flutter | v19.0.0 du 04/12/2026 |
| **Matrix Rust SDK** | SDK client | Rust (+ liaisons FFI Kotlin/Swift) | **Apache-2.0** | Toutes (via FFI / WASM) | commit du 04/12/2026 |
| **Synapse** | Serveur | Python + Rust | AGPL-3.0-only **ou** commerciale | Serveur Linux / Docker | v1.166.0 (1.167.0rc1 en cours) |
| **Element Call** | Visio (MatrixRTC) | TypeScript, SFU LiveKit | AGPL-3.0-only **ou** commerciale | Web / widget intégré | commit du 06/12/2026 |
| *vodozemac* (référence) | Primitives Olm/Megolm | Rust | Apache-2.0 | — | commit du 02/12/2026 |

## 2. Analyse par critère

### Licences
- **Tout l'écosystème client/serveur Element est sous AGPL-3.0 (ou commercial).**
  Seuls le Rust SDK et vodozemac sont permissifs (Apache-2.0).
- Un fork de FluffyChat **doit** rester sous AGPL-3.0-or-later : code source
  complet et correspondant à fournir à tout utilisateur de l'application
  distribuée, y compris nos modifications (voir `03-composants-licences.md`).
- Le logo et les icônes FluffyChat sont `LicenseRef-All-Rights-Reserved` :
  **ils doivent être remplacés** dans SafeLink, de même que le nom.
- Synapse non modifié et utilisé tel quel : l'AGPL n'impose rien de plus que
  de fournir le source si on le modifie et l'expose par réseau.

### Architecture
- **FluffyChat** : une seule base Flutter, UI dans `lib/pages/*`, logique
  Matrix entièrement déléguée au paquet `matrix` (Dart SDK). Base locale
  SQLCipher (`sqlite3: source: sqlcipher`), secrets dans
  `flutter_secure_storage`. Appels via `flutter_webrtc` et `livekit_client`.
- **Element X** : UI native ×2 au-dessus de `matrix-sdk-ffi` (Rust).
  Toute la logique (sync glissante, crypto, timeline) est dans Rust.
- **Element Web** : React + `matrix-js-sdk`, crypto du Rust SDK compilée en WASM.
- **Synapse** : serveur de référence, PostgreSQL, workers pour la montée en charge.
- **Element Call** : application web MatrixRTC, média via SFU LiveKit
  (composant serveur supplémentaire à héberger).

### Maintenance
- Tous les projets ont des commits dans les 5 derniers jours.
- **Matrix Dart SDK : 3 versions majeures en ~3 semaines (17.0.0 le 18/11,
  18.0.0 le 25/11, 19.0.0 le 04/12)** ; FluffyChat épingle `matrix: ^18.0.0`.
  → API instable : prévoir du temps de maintenance à chaque mise à jour.
- FluffyChat est maintenu par des **bénévoles** (son `SECURITY.md` précise :
  « provided without guarantees ») ; Element X / Web / Synapse sont portés
  par une entreprise (Element) avec équipe sécurité dédiée.

### Sécurité (E2EE)
- **Primitives cryptographiques identiques** : FluffyChat (via
  `flutter_vodozemac`) et Element X utilisent tous deux **vodozemac**.
- **Différence** : la gestion des sessions Olm/Megolm, de la signature
  croisée, du stockage des clés (SSSS) est écrite **en Dart** dans le Dart SDK
  (`lib/encryption/*`), alors qu'Element X utilise `matrix-sdk-crypto` (Rust),
  l'implémentation de référence la plus déployée et la plus auditée.
  → C'est le principal risque du choix FluffyChat ; il est accepté pour la v1
  à condition de suivre de près les avis de sécurité du Dart SDK.
- Les deux stockent localement de façon chiffrée.

### Multiplateforme
- **FluffyChat : 6 plateformes avec un seul code.** Element X : mobile seul
  (2 codes natifs) ; il faudrait Element Web/Desktop en plus pour l'ordinateur.

### Extensibilité (intégration de Guardian IA)
- **FluffyChat** : le moteur Guardian (paquet Dart pur) s'importe directement.
  Deux points d'accroche suffisent :
  - **sortant** : `lib/pages/chat/chat.dart`, méthode `send()`, juste avant
    `room.sendTextEvent(...)` (texte en clair, sur l'appareil, avant chiffrement) ;
  - **entrant** : `lib/pages/chat/events/message_content.dart`, à l'affichage
    d'un événement déjà déchiffré localement.
- **Element X** : il faudrait intégrer Guardian deux fois (Kotlin + Swift) ou
  l'écrire en Rust et l'exposer par FFI.
- **Element Web** : intégration TypeScript, web uniquement.

## 3. Recommandation

**Retenir un fork de FluffyChat pour la v1**, avec :
1. Synapse privé (fédération désactivée) côté serveur ;
2. Guardian IA comme paquet Dart indépendant (`packages/guardian_ia`), branché
   par deux points d'accroche, sans modifier le SDK ni la cryptographie ;
3. un suivi actif des mises à jour amont (`04-mises-a-jour-securite.md`).

**Ne pas retenir pour la v1** :
- *Element X* : meilleure crypto, mais pas de bureau/Web et deux codes natifs
  à maintenir ; à réévaluer si un client Flutter basé sur le Rust SDK devient
  disponible ou si les exigences de sécurité l'imposent.
- *Element Web* : uniquement Web/Desktop.
- *Element Call* : reporté (nécessite LiveKit en plus). Les appels 1-à-1 de
  FluffyChat suffisent pour la v1 ; à étudier en v2.
- *Matrix Rust SDK en direct* : pas de liaison Dart/Flutter officielle ;
  coût de développement trop élevé pour la v1.

**Point de réversibilité** : Guardian IA n'a aucune dépendance au SDK Matrix
et ses règles sont des données (JSON). Un changement de client plus tard
(ex. Element X) ne remet en cause que la couche d'intégration.

## 4. Risques identifiés

| Risque | Gravité | Atténuation |
|---|---|---|
| Implémentation crypto Dart moins éprouvée que Rust | Élevée | Pas de modification du SDK ; veille des avis ; mise à jour rapide ; tests E2EE avec Element en recette |
| API Dart SDK instable (majeures fréquentes) | Moyenne | Modifications du fork confinées, points d'accroche minimes |
| Projet amont bénévole | Moyenne | Capacité interne à corriger, contribution amont |
| AGPL sur les magasins d'applications (iOS notamment) | Moyenne | Avis juridique avant publication |
| Ollama indisponible sur Android/iOS | Moyenne | v1 mobile = règles seules ; interface `LlmAnalyzer` prête pour un moteur embarqué |
