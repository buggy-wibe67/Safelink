# Journal des modifications

## [0.2.0] — 2026-12-07 — Première application de test

### Ajouté
- **Client SafeLink** : fork de FluffyChat v2.11.6 (`6bad490e`) importé dans
  `client/` par `git subtree --squash`, avec la branche `upstream` et le
  dépôt distant `upstream-fluffychat`.
- **Identité** : logo original (bouclier + maillons), toutes les icônes
  remplacées (Android, iOS, macOS, Linux, Windows, Web), nom, couleurs,
  identifiants `io.github.buggy_wibe67.safelink`, textes d'accueil, « À
  propos » avec mentions AGPL et crédits.
- **Serveur privé** : serveur par défaut `http://localhost:8008`,
  configurable par `--dart-define` ou `~/.config/safelink/config.json`.
- **Guardian 0.2** (Apache-2.0) : interface `GuardianInferenceEngine`
  (`RuleBasedEngine`, `LightClassifierEngine`, `OllamaEngine`,
  `EmbeddedLlmEngine`), analyse contextuelle, abstention et incertitude,
  profils enfant / ado / adulte, alertes minimisées, adulte de confiance,
  gestion des modèles (profils matériels, consentement, SHA-256, licences).
- **Intégration client** expérimentale : contrôle avant envoi, filtre à
  l'affichage après déchiffrement, indicateur de protection, tableau de
  bord, démonstration des alertes, espace adulte de confiance (démo).
- **Évaluation** : 139 scénarios de développement + 40 de contrôle ;
  faux positifs et faux négatifs mesurés séparément.
- **Vérification E2EE réelle** (`tools/e2ee/run_e2ee_check.sh`) : 9 étapes
  contre un Synapse éphémère, inspection PostgreSQL (0 message en clair).
- Documentation : ARCHITECTURE, SECURITY, PRIVACY, THREAT_MODEL, UPSTREAM,
  LICENSES, AI_MODELS, GUARDIAN_ENGINE, MOBILE_SUPPORT, ROADMAP, HANDOFF.

### Modifié
- Guardian : jamais d'alerte sur un mot-clé seul ; la détresse propose de
  l'aide sans jamais bloquer l'envoi ; signaux du LLM seuls plafonnés.

### Retiré (par rapport à FluffyChat)
- Liste de serveurs publics téléchargée depuis GitHub, passerelle push
  FluffyChat par défaut, vérification automatique des mises à jour.

### Corrigé
- Guardian : des guillemets ajoutés n'importe où neutralisaient une menace.
- Guardian : l'abréviation « u » cassait la détection des lettres espacées.
- Guardian : le sel n'était pas appliqué dans la clé opaque (détecté par test).

### Sécurité
- Voir `THREAT_MODEL.md` : notifications affichant le texte, rapports
  d'erreur pré-remplis, journaux du SDK en mémoire (à traiter en v0.3).

## [0.1.0] — 2026-12-06
- Étude comparative des briques Matrix, premier moteur Guardian (règles),
  Synapse privé sans fédération.
