# 04 — Stratégie de récupération des mises à jour de sécurité

## Principes
1. **Modifications minimales et confinées** dans le fork (`lib/safelink/` +
   quelques lignes d'accroche) → fusions amont faciles.
2. **Versions épinglées** partout (tag FluffyChat, `pubspec.lock`, image
   Synapse `v1.166.0`) ; toute mise à jour est un acte volontaire et tracé.
3. **Délais cibles** : correctif de sécurité critique (E2EE, exécution de
   code, contournement d'authentification) appliqué et publié **sous 72 h** ;
   autres sous 2 semaines.

## Organisation du dépôt client

```
remote upstream = https://github.com/krille-chan/fluffychat
branche upstream-sync : suit exactement les tags amont (vX.Y.Z)
branche main          : SafeLink = dernier tag amont + nos commits
```

Procédure à chaque version amont :
```bash
git fetch upstream --tags
git checkout -b sync/vX.Y.Z main
git merge vX.Y.Z            # fusion d'un TAG, jamais d'une branche en cours
flutter pub get && flutter test && dart run license_checker check-licenses -c licenses.yaml --problematic
# + tests Guardian, + test E2EE manuel avec un client Element (vérification croisée)
```
On fusionne (pas de rebase) pour garder l'historique des synchronisations.

## Sources de veille (à surveiller : « Watch → Custom → Releases + Security advisories »)

| Projet | Où |
|---|---|
| FluffyChat | github.com/krille-chan/fluffychat — releases, onglet Security |
| Matrix Dart SDK | github.com/famedly/matrix-dart-sdk — releases, CHANGELOG |
| vodozemac | github.com/matrix-org/vodozemac — advisories |
| Synapse | github.com/element-hq/synapse — releases, advisories |
| Matrix.org | matrix.org/blog (annonces de sécurité coordonnées) |
| Dépendances Dart | `dart pub outdated`, avis pub.dev / OSV (`osv-scanner`) |

Automatisation : Dependabot ou Renovate sur le dépôt (pub, docker,
GitHub Actions), et un job CI hebdomadaire `osv-scanner --lockfile pubspec.lock`.

## Serveur Synapse
- Mettre à jour `SYNAPSE_VERSION` dans `infra/synapse/.env` (modèle : `.env.example`) puis
  `docker compose pull && docker compose up -d`.
- Lire les notes de version (migrations de base, options dépréciées) ;
  sauvegarde PostgreSQL + `data/` **avant** chaque mise à jour.
- Vérifier après mise à jour : `/health`, `/_matrix/federation/v1/version`
  doit rester en **404**.

## Guardian IA
- Composant interne : versionné (semver) avec son jeu de règles.
- Toute modification des règles passe par les tests + un corpus d'évaluation
  (faux positifs / faux négatifs) avant diffusion.
- Les modèles LLM sont épinglés par empreinte (`ollama show --modelfile`).

## Si l'amont s'arrête
FluffyChat étant maintenu par des bénévoles, prévoir un plan B : maintenir le
fork seul (capacité interne Dart/Flutter) ou migrer le client (Element X) —
rendu possible par l'indépendance de Guardian vis-à-vis du SDK.
