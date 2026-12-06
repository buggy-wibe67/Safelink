# Instance Matrix privée SafeLink (Synapse)

v1 : **fédération désactivée**, inscription fermée, E2EE activé par défaut
pour tous les salons, pas d'aperçu d'URL, pas de présence, aucun contact avec
matrix.org (`trusted_key_servers: []`).

## Démarrage

```bash
./init.sh matrix.exemple.fr      # génère data/ et secrets/ (jamais commités)
docker compose up -d
docker compose exec synapse register_new_matrix_user -c /data/homeserver.yaml http://localhost:8008
```

Synapse écoute sur `127.0.0.1:8008` (API client seulement). Placer un reverse
proxy TLS (Caddy, nginx) devant pour `https://matrix.exemple.fr`. **Ne jamais
publier le port 8448.**

## Comment la fédération est désactivée (défense en profondeur)
1. `federation_domain_whitelist: []` — méthode recommandée par la doc Synapse.
2. Le listener ne sert que la ressource `client` (pas `federation`).
3. Le port de fédération n'est pas publié par Docker.

## Test de bout en bout automatisé

`tools/e2ee/run_e2ee_check.sh` démarre une copie éphémère de cette
configuration (port 18008), avec des limites de débit assouplies **dans la
copie seulement**. Il vérifie le chiffrement côté base de données. Résultat :
`docs/reports/e2ee-verification.md`.

## Vérifié le 06/12/2026 (Synapse v1.166.0, nom `safelink.localhost`)

| Test | Résultat |
|---|---|
| `GET /health` | `OK` |
| `GET /_matrix/client/versions` | 200 |
| `GET /_matrix/federation/v1/version` | **404** |
| `GET /_matrix/key/v2/server` | **404** |
| Inscription libre `POST /register` | `M_FORBIDDEN Registration has been disabled` |
| Nouveau salon | `m.room.encryption` = `m.megolm.v1.aes-sha2` |
| Rejoindre `#matrix:matrix.org` | refusé ; log : `Federation denied with matrix.org` |
