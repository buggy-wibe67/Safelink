# Politique de sécurité — SafeLink

## Signaler une vulnérabilité

**N'ouvrez pas d'issue publique.** Utilisez l'onglet « Security » →
« Report a vulnerability » du dépôt GitHub `buggy-wibe67/Safelink`
(avis de sécurité privé).

Si la vulnérabilité concerne FluffyChat, le SDK Matrix Dart, vodozemac ou
Synapse, signalez-la **aussi** au projet amont : voir `UPSTREAM.md`.

## Versions prises en charge

| Version | Statut |
|---|---|
| 0.2.x | Expérimentale : environnements de test uniquement |
| < 0.2 | Non prise en charge |

## Engagements

- Correctif d'une faille critique (E2EE, exécution de code, contournement
  d'authentification) : objectif de publication sous **72 h**.
- Suivi des avis de sécurité amont : procédure dans `UPSTREAM.md`.
- Pas de modification de la cryptographie standard Matrix.

## Vérifications automatisées

- `packages/guardian_ia` : `dart test` (69 tests, dont l'adresse locale
  imposée pour Ollama et la minimisation des alertes).
- `tools/e2ee/run_e2ee_check.sh` : chiffrement vérifié côté serveur (aucun
  message en clair dans PostgreSQL) et fédération fermée.

## Modèle de menace

Voir `THREAT_MODEL.md`.
