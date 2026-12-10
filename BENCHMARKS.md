# Benchmarks Guardian (mesures réelles, données SYNTHÉTIQUES)

Machine : AMD Ryzen 5 PRO 3500U (8 fils), 5,8 Go de RAM, sans GPU utilisé.
Corpus v0.3 : 928 scénarios (dev 248 / val 177 / **test 503**), familles
disjointes entre les jeux. Profil adolescent. « Positif » = action
protectrice attendue. **Ces chiffres ne valent pas validation réelle.**

Reproduire :

```bash
cd packages/guardian_ia && dart run bin/benchmark_suite.dart --split all
```

```bash
tools/llm/bench_llm.sh 100
```

## Règles, classificateur, hybride (jeu de test, 503 scénarios)

| Moteur | Précision | Rappel | F1 | FP | FN | Temps moyen |
|---|---|---|---|---|---|---|
| Règles | 100 % | 23,4 % | 0,380 | 0 (0 %) | 147 (76,6 %) | 193 µs |
| Classificateur n-grammes | 73,8 % | 16,1 % | 0,265 | 11 (4,9 %) | 161 (83,9 %) | 139 µs |
| Hybride (règles + classificateur) | 82,8 % | 27,6 % | 0,414 | 11 (4,9 %) | 139 (72,4 %) | 290 µs |

Sur les jeux de développement et de validation, les règles obtiennent un
F1 de 0,96 à 0,99. Cet écart avec le test montre un **sur-ajustement** aux
formulations connues. Détail : `docs/reports/benchmark-dev-val-test.md`.

## LLM locaux (llama.cpp b13041, CPU, 84 scénarios répartis dans le jeu de test)

« LLM seul » mesure la capacité brute : en production, un signal du LLM
seul est plafonné et ne déclenche jamais d'action protectrice.

| Modèle (licence Apache-2.0) | Taille | RAM (pic) | Chargement | Précision | Rappel | F1 | FP | Latence moy. / max | Échecs JSON |
|---|---|---|---|---|---|---|---|---|---|
| Qwen2.5-0.5B Q4_K_M | 469 Mo | 614 Mo | 1 s | 56,4 % | 68,8 % | 0,620 | 17 (45,9 %) | 9,0 s / 33,9 s | 2/84 |
| Qwen2.5-1.5B Q4_K_M | 1 066 Mo | 1 849 Mo | 6 s | 38,5 % | 15,6 % | 0,222 | 8 (21,6 %) | 7,7 s / 14,8 s | 0/84 |
| Qwen3-1.7B Q8_0 | 1 750 Mo | 2 092 Mo | 10 s | 78,6 % | 34,4 % | 0,478 | 3 (8,1 %) | 12,4 s / 37,6 s | 0/84 |
| Qwen3-4B Q4_K_M | 2 382 Mo | ≥ 3 744 Mo | — | **mesure interrompue** (fin de session) | | | | | |

Hybride + LLM consulté seulement en cas de doute (84 scénarios) :
précision 82 à 83 %, rappel 28 à 31 %, 2 faux positifs, latence moyenne de
0,7 à 1,8 s.

### Lecture

- Plus gros n'est pas meilleur : le modèle de 1,5 B paramètres fait moins
  bien que celui de 0,5 B. Qwen3-1.7B offre le meilleur compromis
  précision/faux positifs, mais avec 12 s par message sur CPU.
- Le 0,5 B détecte beaucoup (rappel 69 %), mais avec 46 % de faux positifs :
  inutilisable seul.
- Les LLM sont 40 000 fois plus lents que les règles. Sur ce matériel, ils
  ne conviennent qu'à un usage ponctuel, en cas de doute.
- Consommation énergétique : **non mesurée** (pas d'outil disponible).
- Aucun chiffre mobile : les modèles n'ont pas été exécutés sur téléphone.
