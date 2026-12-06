# SafeLink

Messagerie sécurisée basée sur Matrix, avec un moteur local de protection
« Guardian IA ». Le chiffrement de bout en bout n'est jamais affaibli :
l'analyse se fait uniquement sur l'appareil.

## Contenu

| Dossier | Contenu | État |
|---|---|---|
| `docs/01-etude-comparative.md` | FluffyChat, Element X/Web, Dart SDK, Rust SDK, Synapse, Element Call | Fait |
| `docs/02-architecture.md` | E2EE préservé, intégration Guardian | Fait |
| `docs/03-composants-licences.md` | Composants réutilisés, modifications, obligations | Fait |
| `docs/04-mises-a-jour-securite.md` | Suivi amont et correctifs | Fait |
| `packages/guardian_ia/` | Moteur Guardian IA (Dart pur, testé) | v0.1.0 |
| `infra/synapse/` | Instance Matrix privée, fédération désactivée | Testé |
| `client/` (fork FluffyChat v2.11.6) | Client SafeLink + Guardian expérimental | v0.2.0 (build Linux à finaliser, voir HANDOFF.md) |
| `tools/` | Identité visuelle, vérification E2EE | v0.2.0 |

## Décision v1
Fork de **FluffyChat** (Flutter, 6 plateformes) + **Synapse** privé +
**Guardian IA** indépendant. Détails et risques : `docs/01-etude-comparative.md`.


Documentation : `HANDOFF.md` (état et suite), `ARCHITECTURE.md`, `GUARDIAN_ENGINE.md`, `AI_MODELS.md`, `THREAT_MODEL.md`, `PRIVACY.md`, `SECURITY.md`, `UPSTREAM.md`, `LICENSES.md`, `MOBILE_SUPPORT.md`, `ROADMAP.md`, `CHANGELOG.md`.
