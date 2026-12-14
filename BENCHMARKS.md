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

## LLM locaux via Ollama (ServeurIA, 84 scénarios du jeu de test)

Machine : Intel Core i7-4710HQ (8 fils), 15 Go de RAM, GeForce GTX 970M
3 Go (déchargement partiel sur GPU), Ollama 0.34.3, adaptateur
`OllamaEngine` avec raisonnement (`think`) désactivé et 200 jetons maximum.
Modèles déjà présents localement (aucun téléchargement). Reproduire :
`tools/llm/bench_ollama.sh 100 qwen3:4b qwen3:1.7b qwen3:0.6b`.
Détail : `docs/reports/llm/ollama/`.

| Modèle | Mémoire Ollama (dont VRAM) | Chargement à froid | Précision | Rappel | F1 | FP | Latence moy. / max |
|---|---|---|---|---|---|---|---|
| qwen3:0.6b | 887 Mo (887 Mo) | 7 s | 60,0 % | 9,4 % | 0,162 | 2 (5,4 %) | 1,1 s / 10,9 s |
| qwen3:1.7b | 1 812 Mo (1 534 Mo) | 18 s | 68,2 % | 46,9 % | 0,556 | 7 (18,9 %) | 2,2 s / 16,4 s |
| qwen3:4b | 3 063 Mo (1 291 Mo) | 101 s | **94,1 %** | **50,0 %** | **0,653** | 1 (2,7 %) | 13,3 s / 34,9 s |

Hybride + LLM consulté seulement en cas de doute : précision 83 à 85 %,
rappel 31 à 34 %, 2 faux positifs pour les trois modèles ; latence
moyenne 0,1 s (0.6b), 0,2 s (1.7b), 1,1 s (4b).

Qwen3-4B est le meilleur LLM mesuré (F1 0,653, un seul faux positif), mais
13 s par message en moyenne sur ce matériel : usage ponctuel seulement. Le
gain de l'hybride reste faible (F1 0,41 → 0,49) : le LLM n'est consulté que
sur les cas douteux et ne peut pas déclencher seul d'action protectrice.
La mesure llama.cpp de Qwen3-4B (tableau précédent) reste interrompue ;
celle-ci la remplace.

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
