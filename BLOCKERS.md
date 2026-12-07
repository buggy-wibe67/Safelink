# Points nécessitant une intervention humaine

| # | Sujet | Pourquoi je ne peux pas le faire seul | Action attendue |
|---|---|---|---|
| B1 | **Validation avant tout usage réel** | Décision éthique, juridique et spécialisée | Comité : juriste (RGPD, droit des mineurs), spécialistes de la protection de l'enfance, revue de sécurité externe. Aucune protection réelle ne doit être activée avant. |
| B2 | **Données d'entraînement réelles** | Collecte de données de mineurs : consentement, cadre éthique | Définir un protocole d'annotation et d'anonymisation avant tout entraînement sérieux du classificateur. |
| B3 | **iOS / macOS** | Nécessitent macOS et Xcode | Compiler sur un Mac ; remplacer `ios/Runner/GoogleService-Info.plist` (configuration Firebase de FluffyChat). |
| B4 | **Windows** | Nécessite Windows et Visual Studio | Compiler sur Windows. |
| B5 | **Push GitHub** | Clé hôte SSH de github.com absente de `known_hosts`, aucun jeton HTTPS ; le dépôt est **public** | Vérifier l'accès, puis `git push -u origin main develop upstream feature/*` et `git push origin --tags`. |
| B6 | **Publication sur les magasins** | Hors périmètre ; questions de licence AGPL et App Store | Avis juridique. |
| B7 | **Paquets système Linux** | Pas de `sudo` sur la machine | Optionnel : `sudo apt install clang cmake ninja-build libgtk-3-dev libsecret-1-dev libwebkit2gtk-4.1-dev libsoup-3.0-dev libpulse-dev libmpv-dev` pour une compilation standard (sinon le sysroot local fonctionne). |
| B8 | **Production** | Nom de domaine, TLS public, pare-feu, sauvegardes hors site | Voir `DEPLOYMENT.md`. |
| B9 | **Clé de signature Android (release)** | Secret à créer et conserver par le propriétaire | Créer un keystore hors du dépôt ; seul un APK de debug est produit. |
| B10 | **Marque « SafeLink »** | Vérification d'antériorité | Recherche de marques avant diffusion publique. |
