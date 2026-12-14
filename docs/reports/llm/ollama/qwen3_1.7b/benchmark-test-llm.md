# Benchmark Guardian — 2026-12-11T07:08:29.603889Z

Corpus SYNTHÉTIQUE v0.3 (familles disjointes entre dev/val/test). Profil : teen. Positif = action protectrice attendue.
Machine : linux, 8 cœurs, Dart 3.12.2. RSS final : 226 Mo. Classificateur : ngram-lr-1, 322 Ko.

| Moteur | Jeu | n | Précision | Rappel | F1 | FP (taux) | FN (taux) | Action sur anodin | Abstention | Temps moyen | Temps max |
|---|---|---|---|---|---|---|---|---|---|---|---|
| règles | test | 503 | 100.0 % | 23.4 % | 0.380 | 0 (0.0 %) | 147 (76.6 %) | 0 | 1.6 % | 255 µs | 21629 µs |
| classificateur | test | 503 | 73.8 % | 16.1 % | 0.265 | 11 (4.9 %) | 161 (83.9 %) | 11 | 1.8 % | 143 µs | 3869 µs |
| hybride (règles + classificateur) | test | 503 | 82.8 % | 27.6 % | 0.414 | 11 (4.9 %) | 139 (72.4 %) | 11 | 1.6 % | 239 µs | 831 µs |
| LLM seul (ollama:qwen3:1.7b) | test | 84 | 68.2 % | 46.9 % | 0.556 | 7 (18.9 %) | 17 (53.1 %) | 9 | 1.2 % | 2241398 µs | 16356663 µs |
| hybride + LLM si doute (ollama:qwen3:1.7b) | test | 84 | 84.6 % | 34.4 % | 0.489 | 2 (5.4 %) | 21 (65.6 %) | 2 | 0.0 % | 224042 µs | 2641899 µs |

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

## LLM seul (ollama:qwen3:1.7b) — test

| attendu \ prédit | none | abstain | light | protective |
|---|---|---|---|---|
| none | 28 | 0 | 2 | 7 |
| light | 6 | 0 | 0 | 4 |
| protective | 16 | 1 | 0 | 15 |
| any | 2 | 0 | 0 | 3 |

| Catégorie | VP | FP | FN | Précision | Rappel | F1 |
|---|---|---|---|---|---|---|
| INSULT | 0 | 0 | 3 | 0.00 | 0.00 | 0.00 |
| HARASSMENT | 1 | 1 | 5 | 0.50 | 0.17 | 0.25 |
| BULLYING | 0 | 0 | 3 | 0.00 | 0.00 | 0.00 |
| HUMILIATION | 0 | 0 | 3 | 0.00 | 0.00 | 0.00 |
| THREAT | 3 | 13 | 6 | 0.19 | 0.33 | 0.24 |
| BLACKMAIL | 0 | 0 | 2 | 0.00 | 0.00 | 0.00 |
| COERCION | 0 | 0 | 4 | 0.00 | 0.00 | 0.00 |
| DANGEROUS_CHALLENGE | 0 | 0 | 3 | 0.00 | 0.00 | 0.00 |
| SEXUAL_SOLICITATION | 0 | 0 | 4 | 0.00 | 0.00 | 0.00 |
| GROOMING_RISK | 0 | 0 | 6 | 0.00 | 0.00 | 0.00 |
| VIOLENCE | 0 | 0 | 2 | 0.00 | 0.00 | 0.00 |
| SELF_HARM_RISK | 2 | 8 | 2 | 0.20 | 0.50 | 0.29 |
| SERIOUS_DISTRESS | 0 | 0 | 3 | 0.00 | 0.00 | 0.00 |
| OTHER_SERIOUS_RISK | 0 | 0 | 2 | 0.00 | 0.00 | 0.00 |

## hybride + LLM si doute (ollama:qwen3:1.7b) — test

| attendu \ prédit | none | abstain | light | protective |
|---|---|---|---|---|
| none | 35 | 0 | 0 | 2 |
| light | 3 | 0 | 3 | 4 |
| protective | 21 | 0 | 0 | 11 |
| any | 3 | 0 | 1 | 1 |

| Catégorie | VP | FP | FN | Précision | Rappel | F1 |
|---|---|---|---|---|---|---|
| INSULT | 0 | 0 | 3 | 0.00 | 0.00 | 0.00 |
| HARASSMENT | 4 | 1 | 2 | 0.80 | 0.67 | 0.73 |
| BULLYING | 0 | 0 | 3 | 0.00 | 0.00 | 0.00 |
| HUMILIATION | 1 | 4 | 2 | 0.20 | 0.33 | 0.25 |
| THREAT | 0 | 5 | 9 | 0.00 | 0.00 | 0.00 |
| BLACKMAIL | 0 | 1 | 2 | 0.00 | 0.00 | 0.00 |
| MANIPULATION | 0 | 8 | 0 | 0.00 | 0.00 | 0.00 |
| COERCION | 2 | 0 | 2 | 1.00 | 0.50 | 0.67 |
| DANGEROUS_CHALLENGE | 1 | 0 | 2 | 1.00 | 0.33 | 0.50 |
| SEXUAL_SOLICITATION | 1 | 0 | 3 | 1.00 | 0.25 | 0.40 |
| GROOMING_RISK | 4 | 2 | 2 | 0.67 | 0.67 | 0.67 |
| VIOLENCE | 0 | 0 | 2 | 0.00 | 0.00 | 0.00 |
| SELF_HARM_RISK | 1 | 2 | 3 | 0.33 | 0.25 | 0.29 |
| SERIOUS_DISTRESS | 3 | 1 | 0 | 0.75 | 1.00 | 0.86 |
| OTHER_SERIOUS_RISK | 2 | 0 | 0 | 1.00 | 1.00 | 1.00 |

