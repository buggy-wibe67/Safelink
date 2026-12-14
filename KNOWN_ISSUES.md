# Problèmes connus

## Guardian
- **Rappel faible sur le jeu de test** (familles jamais vues) : règles 23 %,
  hybride 28 %. Les formulations nouvelles échappent aux règles (`BENCHMARKS.md`).
- Le classificateur n-grammes, entraîné sur peu de données synthétiques,
  généralise mal (rappel 16 % en test) et ajoute 4,9 % de faux positifs.
- Langues autres que le français et l'anglais : non couvertes (espagnol,
  allemand, italien non détectés).
- Contournement résiduel : des marqueurs de discours rapporté (« il a dit… »)
  atténuent une règle.
- Le jeu de contrôle v0.2 (40 scénarios) n'est plus indépendant pour la
  v0.3 : une règle d'humiliation reprend l'une de ses formulations. Le jeu
  de test v0.3 (503 scénarios, familles disjointes) le remplace.
- Les scénarios et les règles ont le même auteur : biais possible même sur
  le jeu de test.

## Client
- Android : la cause exacte du choix du `rustc` système par cargo dans
  l'environnement Gradle n'est pas élucidée ; contournement via `RUSTC`
  dans `scripts/build-android.sh`.
- Linux : sans `libmpv` système, la lecture audio dépend de la `libmpv`
  fournie dans le paquet (lanceur `safelink.sh`).
- Linux : compilation avec `lld` du NDK et `--allow-shlib-undefined`
  (greffon `handy_window` sans dépendance `fribidi` déclarée).
- L'écran d'accueil propose « Créer un nouveau compte » alors que
  l'inscription est fermée sur le serveur (message d'erreur du serveur).
- Écrans Guardian et Family en français seulement.
- Les données Family de démonstration sont en mémoire et perdues au
  redémarrage ; aucune synchronisation entre appareils hors transport Matrix.
- `flutter analyze` plante avec un chemin non ASCII (« Vidéos ») : utiliser
  `dart analyze` ou le lien `~/dev/safelink-src`.
- Test d'origine des captures d'écran (`test/screenshots`) : nécessite la
  bibliothèque native vodozemac (`client/test/rust`), compilée localement.
  Ses images de référence sont les captures de boutique de FluffyChat : avec
  la marque SafeLink, la comparaison échoue (2 à 12 % de pixels différents,
  polices Apple absentes). Ce test est exclu de la CI SafeLink ; les images
  seront régénérées (`flutter test --update-goldens`, polices Apple
  installées) quand les captures SafeLink seront voulues.

## Infrastructure
- Résolution DNS intermittente sur la machine de développement :
  téléchargements Gradle et pub parfois en échec (réessais intégrés).
- Le proxy TLS (Caddy) utilise un certificat interne non public.
- Un administrateur Synapse peut réinitialiser un mot de passe et ouvrir
  une nouvelle session. Il ne récupère pas pour autant l'historique chiffré
  sans la clé de récupération ni la vérification d'appareil (risque standard Matrix).
