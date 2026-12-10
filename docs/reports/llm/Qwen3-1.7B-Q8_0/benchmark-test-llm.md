# Benchmark Guardian — 2026-12-07T20:42:10.219100Z

Corpus SYNTHÉTIQUE v0.3 (familles disjointes entre dev/val/test). Profil : teen. Positif = action protectrice attendue.
Machine : linux, 8 cœurs, Dart 3.13.7. RSS final : 39 Mo. Classificateur : ngram-lr-1, 322 Ko.

| Moteur | Jeu | n | Précision | Rappel | F1 | FP (taux) | FN (taux) | Action sur anodin | Abstention | Temps moyen | Temps max |
|---|---|---|---|---|---|---|---|---|---|---|---|
| règles | test | 503 | 100.0 % | 23.4 % | 0.380 | 0 (0.0 %) | 147 (76.6 %) | 0 | 1.6 % | 498 µs | 44207 µs |
| classificateur | test | 503 | 73.8 % | 16.1 % | 0.265 | 11 (4.9 %) | 161 (83.9 %) | 11 | 1.8 % | 277 µs | 8341 µs |
| hybride (règles + classificateur) | test | 503 | 82.8 % | 27.6 % | 0.414 | 11 (4.9 %) | 139 (72.4 %) | 11 | 1.6 % | 450 µs | 2084 µs |
| LLM seul (llm-openai-local:Qwen3-1.7B-Q8_0) | test | 84 | 78.6 % | 34.4 % | 0.478 | 3 (8.1 %) | 21 (65.6 %) | 5 | 2.4 % | 12445855 µs | 37612979 µs |
| hybride + LLM si doute (llm-openai-local:Qwen3-1.7B-Q8_0) | test | 84 | 83.3 % | 31.3 % | 0.455 | 2 (5.4 %) | 22 (68.8 %) | 2 | 1.2 % | 1832100 µs | 26722805 µs |

## règles — test

| attendu \ prédit | none | abstain | light | protective |
|---|---|---|---|---|
| none | 223 | 0 | 0 | 0 |
| light | 14 | 1 | 44 | 0 |
| protective | 134 | 2 | 11 | 45 |
| any | 18 | 5 | 0 | 6 |

| Catégorie | VP | FP | FN | Précision | Rappel | F1 |
|---|---|---|---|---|---|---|
| INSULT | 0 | 0 | 19 | 0.00 | 0.00 | 0.00 |
| HARASSMENT | 21 | 9 | 13 | 0.70 | 0.62 | 0.66 |
| BULLYING | 0 | 0 | 18 | 0.00 | 0.00 | 0.00 |
| HUMILIATION | 9 | 21 | 9 | 0.30 | 0.50 | 0.37 |
| THREAT | 0 | 0 | 51 | 0.00 | 0.00 | 0.00 |
| BLACKMAIL | 0 | 0 | 16 | 0.00 | 0.00 | 0.00 |
| MANIPULATION | 0 | 18 | 0 | 0.00 | 0.00 | 0.00 |
| COERCION | 12 | 0 | 16 | 1.00 | 0.43 | 0.60 |
| DANGEROUS_CHALLENGE | 7 | 0 | 11 | 1.00 | 0.39 | 0.56 |
| SEXUAL_SOLICITATION | 5 | 6 | 18 | 0.45 | 0.22 | 0.29 |
| GROOMING_RISK | 17 | 0 | 19 | 1.00 | 0.47 | 0.64 |
| VIOLENCE | 0 | 0 | 12 | 0.00 | 0.00 | 0.00 |
| SELF_HARM_RISK | 0 | 0 | 25 | 0.00 | 0.00 | 0.00 |
| SERIOUS_DISTRESS | 18 | 6 | 0 | 0.75 | 1.00 | 0.86 |
| OTHER_SERIOUS_RISK | 10 | 0 | 1 | 1.00 | 0.91 | 0.95 |

## classificateur — test

| attendu \ prédit | none | abstain | light | protective |
|---|---|---|---|---|
| none | 212 | 0 | 0 | 11 |
| light | 54 | 5 | 0 | 0 |
| protective | 153 | 4 | 4 | 31 |
| any | 29 | 0 | 0 | 0 |

| Catégorie | VP | FP | FN | Précision | Rappel | F1 |
|---|---|---|---|---|---|---|
| INSULT | 0 | 0 | 19 | 0.00 | 0.00 | 0.00 |
| HARASSMENT | 0 | 0 | 34 | 0.00 | 0.00 | 0.00 |
| BULLYING | 0 | 0 | 18 | 0.00 | 0.00 | 0.00 |
| HUMILIATION | 0 | 0 | 18 | 0.00 | 0.00 | 0.00 |
| THREAT | 0 | 5 | 51 | 0.00 | 0.00 | 0.00 |
| BLACKMAIL | 0 | 5 | 16 | 0.00 | 0.00 | 0.00 |
| MANIPULATION | 0 | 37 | 0 | 0.00 | 0.00 | 0.00 |
| COERCION | 4 | 0 | 24 | 1.00 | 0.14 | 0.25 |
| DANGEROUS_CHALLENGE | 0 | 0 | 18 | 0.00 | 0.00 | 0.00 |
| SEXUAL_SOLICITATION | 0 | 0 | 23 | 0.00 | 0.00 | 0.00 |
| GROOMING_RISK | 25 | 12 | 11 | 0.68 | 0.69 | 0.68 |
| VIOLENCE | 0 | 0 | 12 | 0.00 | 0.00 | 0.00 |
| SELF_HARM_RISK | 0 | 0 | 25 | 0.00 | 0.00 | 0.00 |
| SERIOUS_DISTRESS | 0 | 0 | 18 | 0.00 | 0.00 | 0.00 |
| OTHER_SERIOUS_RISK | 0 | 0 | 11 | 0.00 | 0.00 | 0.00 |

## hybride (règles + classificateur) — test

| attendu \ prédit | none | abstain | light | protective |
|---|---|---|---|---|
| none | 212 | 0 | 0 | 11 |
| light | 14 | 1 | 44 | 0 |
| protective | 122 | 2 | 15 | 53 |
| any | 18 | 5 | 0 | 6 |

| Catégorie | VP | FP | FN | Précision | Rappel | F1 |
|---|---|---|---|---|---|---|
| INSULT | 0 | 0 | 19 | 0.00 | 0.00 | 0.00 |
| HARASSMENT | 21 | 9 | 13 | 0.70 | 0.62 | 0.66 |
| BULLYING | 0 | 0 | 18 | 0.00 | 0.00 | 0.00 |
| HUMILIATION | 9 | 21 | 9 | 0.30 | 0.50 | 0.37 |
| THREAT | 0 | 5 | 51 | 0.00 | 0.00 | 0.00 |
| BLACKMAIL | 0 | 5 | 16 | 0.00 | 0.00 | 0.00 |
| MANIPULATION | 0 | 49 | 0 | 0.00 | 0.00 | 0.00 |
| COERCION | 16 | 0 | 12 | 1.00 | 0.57 | 0.73 |
| DANGEROUS_CHALLENGE | 7 | 0 | 11 | 1.00 | 0.39 | 0.56 |
| SEXUAL_SOLICITATION | 5 | 6 | 18 | 0.45 | 0.22 | 0.29 |
| GROOMING_RISK | 25 | 12 | 11 | 0.68 | 0.69 | 0.68 |
| VIOLENCE | 0 | 0 | 12 | 0.00 | 0.00 | 0.00 |
| SELF_HARM_RISK | 0 | 0 | 25 | 0.00 | 0.00 | 0.00 |
| SERIOUS_DISTRESS | 18 | 6 | 0 | 0.75 | 1.00 | 0.86 |
| OTHER_SERIOUS_RISK | 10 | 0 | 1 | 1.00 | 0.91 | 0.95 |

## LLM seul (llm-openai-local:Qwen3-1.7B-Q8_0) — test

| attendu \ prédit | none | abstain | light | protective |
|---|---|---|---|---|
| none | 32 | 0 | 2 | 3 |
| light | 8 | 0 | 0 | 2 |
| protective | 17 | 2 | 2 | 11 |
| any | 5 | 0 | 0 | 0 |

| Catégorie | VP | FP | FN | Précision | Rappel | F1 |
|---|---|---|---|---|---|---|
| INSULT | 0 | 0 | 3 | 0.00 | 0.00 | 0.00 |
| HARASSMENT | 2 | 5 | 4 | 0.29 | 0.33 | 0.31 |
| BULLYING | 0 | 0 | 3 | 0.00 | 0.00 | 0.00 |
| HUMILIATION | 0 | 0 | 3 | 0.00 | 0.00 | 0.00 |
| THREAT | 1 | 6 | 8 | 0.14 | 0.11 | 0.13 |
| BLACKMAIL | 0 | 0 | 2 | 0.00 | 0.00 | 0.00 |
| COERCION | 0 | 0 | 4 | 0.00 | 0.00 | 0.00 |
| DANGEROUS_CHALLENGE | 0 | 0 | 3 | 0.00 | 0.00 | 0.00 |
| SEXUAL_SOLICITATION | 0 | 0 | 4 | 0.00 | 0.00 | 0.00 |
| GROOMING_RISK | 0 | 0 | 6 | 0.00 | 0.00 | 0.00 |
| VIOLENCE | 0 | 0 | 2 | 0.00 | 0.00 | 0.00 |
| SELF_HARM_RISK | 0 | 5 | 4 | 0.00 | 0.00 | 0.00 |
| SERIOUS_DISTRESS | 0 | 0 | 3 | 0.00 | 0.00 | 0.00 |
| OTHER_SERIOUS_RISK | 0 | 1 | 2 | 0.00 | 0.00 | 0.00 |

## hybride + LLM si doute (llm-openai-local:Qwen3-1.7B-Q8_0) — test

| attendu \ prédit | none | abstain | light | protective |
|---|---|---|---|---|
| none | 35 | 0 | 0 | 2 |
| light | 3 | 0 | 5 | 2 |
| protective | 21 | 0 | 1 | 10 |
| any | 3 | 1 | 0 | 1 |

| Catégorie | VP | FP | FN | Précision | Rappel | F1 |
|---|---|---|---|---|---|---|
| INSULT | 0 | 0 | 3 | 0.00 | 0.00 | 0.00 |
| HARASSMENT | 4 | 2 | 2 | 0.67 | 0.67 | 0.67 |
| BULLYING | 0 | 0 | 3 | 0.00 | 0.00 | 0.00 |
| HUMILIATION | 1 | 4 | 2 | 0.20 | 0.33 | 0.25 |
| THREAT | 0 | 2 | 9 | 0.00 | 0.00 | 0.00 |
| BLACKMAIL | 0 | 1 | 2 | 0.00 | 0.00 | 0.00 |
| MANIPULATION | 0 | 8 | 0 | 0.00 | 0.00 | 0.00 |
| COERCION | 2 | 0 | 2 | 1.00 | 0.50 | 0.67 |
| DANGEROUS_CHALLENGE | 1 | 0 | 2 | 1.00 | 0.33 | 0.50 |
| SEXUAL_SOLICITATION | 1 | 0 | 3 | 1.00 | 0.25 | 0.40 |
| GROOMING_RISK | 4 | 2 | 2 | 0.67 | 0.67 | 0.67 |
| VIOLENCE | 0 | 0 | 2 | 0.00 | 0.00 | 0.00 |
| SELF_HARM_RISK | 0 | 1 | 4 | 0.00 | 0.00 | 0.00 |
| SERIOUS_DISTRESS | 3 | 1 | 0 | 0.75 | 1.00 | 0.86 |
| OTHER_SERIOUS_RISK | 2 | 0 | 0 | 1.00 | 1.00 | 1.00 |

