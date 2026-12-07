# Déploiement

## Environnements

| Environnement | Usage | Exposition |
|---|---|---|
| **Développement** (défaut) | `scripts/install.sh` puis `scripts/start.sh` ; client avec `--dart-define=SAFELINK_DEV_TOOLS=true` | `127.0.0.1:8008` uniquement |
| **Démonstration** | + `scripts/demo-accounts.sh` (comptes fictifs) ; client Family en mode démo | `127.0.0.1` uniquement |
| **Production** | **documentée, jamais automatique** : voir ci-dessous | à configurer par l'hébergeur |

## Commandes

```bash
scripts/install.sh safelink.localhost   # génère secrets et clé de signature (une fois)
scripts/start.sh                         # Synapse + PostgreSQL (+ SAFELINK_PROFILES=proxy)
scripts/status.sh                        # état agrégé (aucun contenu)
scripts/demo-accounts.sh                 # comptes fictifs : lea, tom, parent, tante, admin
scripts/test.sh                          # tous les tests (SKIP_E2EE=1 pour sauter le test réel)
scripts/backup.sh                        # backups/<horodatage> (contient des secrets)
scripts/restore.sh backups/<h> --je-confirme   # refuse d'écraser une instance existante
scripts/stop.sh
scripts/build-linux.sh | build-android.sh | build-web.sh
scripts/package.sh                       # dist/ + SHA256SUMS (binaires réellement produits)
```

## Composition (`infra/synapse/docker-compose.yml`)

- `postgres:17-alpine` sur le réseau **interne** `backend` (aucun accès externe).
- `synapse` (version épinglée `v1.166.0`) avec contrôle de santé ;
  seule l'API client est publiée, sur `127.0.0.1`.
- `proxy` (Caddy, profil `proxy`) : TLS **local** (certificat interne) sur
  `127.0.0.1:8443`, pour tester HTTPS.
- Volumes persistants : `pgdata`, `caddydata`, `infra/synapse/data`.
- Pas de service de protection ni de notification séparé : les alertes
  passent par des salons Matrix chiffrés (`FAMILY_ARCHITECTURE.md`).

## Production (à faire par un humain)

1. Nom de domaine et DNS ; TLS public (Caddy/nginx avec ACME) devant
   Synapse ; `public_baseurl` à jour.
2. Pare-feu : n'ouvrir que le 443 ; **jamais le 8448** (fédération désactivée).
3. Sauvegardes chiffrées hors site ; tester la restauration sur une
   instance séparée.
4. Supervision (santé, disque, certificats) sans collecte de contenu.
5. Passerelle push auto-hébergée (Sygnal) ou UnifiedPush, configurée côté client.
6. Retirer les limites de débit assouplies : elles n'existent que dans la
   copie éphémère de test.
7. Avis juridique (RGPD, mineurs) et validation spécialisée **avant**
   d'activer toute protection réelle.
