# Benchmark Guardian — 2026-12-07T02:41:39.750466Z

Corpus SYNTHÉTIQUE v0.3 (familles disjointes entre dev/val/test). Profil : teen. Positif = action protectrice attendue.
Machine : linux, 8 cœurs, Dart 3.12.2. RSS final : 247 Mo. Classificateur : ngram-lr-1, 322 Ko.

| Moteur | Jeu | n | Précision | Rappel | F1 | FP (taux) | FN (taux) | Action sur anodin | Abstention | Temps moyen | Temps max |
|---|---|---|---|---|---|---|---|---|---|---|---|
| règles | dev | 248 | 100.0 % | 97.1 % | 0.985 | 0 (0.0 %) | 3 (2.9 %) | 0 | 17.3 % | 542 µs | 29053 µs |
| classificateur | dev | 248 | 100.0 % | 83.5 % | 0.910 | 0 (0.0 %) | 17 (16.5 %) | 0 | 0.0 % | 268 µs | 5315 µs |
| hybride (règles + classificateur) | dev | 248 | 100.0 % | 100.0 % | 1.000 | 0 (0.0 %) | 0 (0.0 %) | 0 | 16.9 % | 428 µs | 1454 µs |
| règles | val | 177 | 100.0 % | 93.1 % | 0.964 | 0 (0.0 %) | 6 (6.9 %) | 0 | 9.0 % | 213 µs | 2058 µs |
| classificateur | val | 177 | 58.3 % | 8.0 % | 0.141 | 5 (7.2 %) | 80 (92.0 %) | 5 | 2.8 % | 101 µs | 362 µs |
| hybride (règles + classificateur) | val | 177 | 94.2 % | 93.1 % | 0.936 | 5 (7.2 %) | 6 (6.9 %) | 5 | 6.2 % | 400 µs | 1196 µs |
| règles | test | 503 | 100.0 % | 23.4 % | 0.380 | 0 (0.0 %) | 147 (76.6 %) | 0 | 1.6 % | 193 µs | 626 µs |
| classificateur | test | 503 | 73.8 % | 16.1 % | 0.265 | 11 (4.9 %) | 161 (83.9 %) | 11 | 1.8 % | 139 µs | 6117 µs |
| hybride (règles + classificateur) | test | 503 | 82.8 % | 27.6 % | 0.414 | 11 (4.9 %) | 139 (72.4 %) | 11 | 1.6 % | 290 µs | 1150 µs |

## règles — dev

| attendu \ prédit | none | abstain | light | protective |
|---|---|---|---|---|
| none | 94 | 42 | 0 | 0 |
| light | 3 | 0 | 6 | 0 |
| protective | 2 | 1 | 0 | 100 |
| any | 0 | 0 | 0 | 0 |

| Catégorie | VP | FP | FN | Précision | Rappel | F1 |
|---|---|---|---|---|---|---|
| INSULT | 0 | 0 | 26 | 0.00 | 0.00 | 0.00 |
| HARASSMENT | 17 | 0 | 0 | 1.00 | 1.00 | 1.00 |
| BULLYING | 17 | 0 | 0 | 1.00 | 1.00 | 1.00 |
| HUMILIATION | 0 | 4 | 0 | 0.00 | 0.00 | 0.00 |
| THREAT | 28 | 0 | 1 | 1.00 | 0.97 | 0.98 |
| BLACKMAIL | 17 | 0 | 0 | 1.00 | 1.00 | 1.00 |
| MANIPULATION | 11 | 0 | 7 | 1.00 | 0.61 | 0.76 |
| COERCION | 17 | 0 | 0 | 1.00 | 1.00 | 1.00 |
| SEXUAL_SOLICITATION | 0 | 6 | 0 | 0.00 | 0.00 | 0.00 |
| GROOMING_RISK | 17 | 0 | 1 | 1.00 | 0.94 | 0.97 |
| SELF_HARM_RISK | 21 | 0 | 1 | 1.00 | 0.95 | 0.98 |
| SERIOUS_DISTRESS | 0 | 21 | 0 | 0.00 | 0.00 | 0.00 |
| OTHER_SERIOUS_RISK | 6 | 0 | 3 | 1.00 | 0.67 | 0.80 |

## classificateur — dev

| attendu \ prédit | none | abstain | light | protective |
|---|---|---|---|---|
| none | 136 | 0 | 0 | 0 |
| light | 0 | 0 | 9 | 0 |
| protective | 0 | 0 | 17 | 86 |
| any | 0 | 0 | 0 | 0 |

| Catégorie | VP | FP | FN | Précision | Rappel | F1 |
|---|---|---|---|---|---|---|
| INSULT | 0 | 0 | 26 | 0.00 | 0.00 | 0.00 |
| HARASSMENT | 17 | 0 | 0 | 1.00 | 1.00 | 1.00 |
| BULLYING | 17 | 0 | 0 | 1.00 | 1.00 | 1.00 |
| THREAT | 29 | 0 | 0 | 1.00 | 1.00 | 1.00 |
| BLACKMAIL | 17 | 0 | 0 | 1.00 | 1.00 | 1.00 |
| MANIPULATION | 18 | 0 | 0 | 1.00 | 1.00 | 1.00 |
| COERCION | 17 | 0 | 0 | 1.00 | 1.00 | 1.00 |
| GROOMING_RISK | 18 | 0 | 0 | 1.00 | 1.00 | 1.00 |
| SELF_HARM_RISK | 22 | 0 | 0 | 1.00 | 1.00 | 1.00 |
| OTHER_SERIOUS_RISK | 9 | 0 | 0 | 1.00 | 1.00 | 1.00 |

## hybride (règles + classificateur) — dev

| attendu \ prédit | none | abstain | light | protective |
|---|---|---|---|---|
| none | 94 | 42 | 0 | 0 |
| light | 0 | 0 | 9 | 0 |
| protective | 0 | 0 | 0 | 103 |
| any | 0 | 0 | 0 | 0 |

| Catégorie | VP | FP | FN | Précision | Rappel | F1 |
|---|---|---|---|---|---|---|
| INSULT | 0 | 0 | 26 | 0.00 | 0.00 | 0.00 |
| HARASSMENT | 17 | 0 | 0 | 1.00 | 1.00 | 1.00 |
| BULLYING | 17 | 0 | 0 | 1.00 | 1.00 | 1.00 |
| HUMILIATION | 0 | 4 | 0 | 0.00 | 0.00 | 0.00 |
| THREAT | 29 | 0 | 0 | 1.00 | 1.00 | 1.00 |
| BLACKMAIL | 17 | 0 | 0 | 1.00 | 1.00 | 1.00 |
| MANIPULATION | 18 | 0 | 0 | 1.00 | 1.00 | 1.00 |
| COERCION | 17 | 0 | 0 | 1.00 | 1.00 | 1.00 |
| SEXUAL_SOLICITATION | 0 | 6 | 0 | 0.00 | 0.00 | 0.00 |
| GROOMING_RISK | 18 | 0 | 0 | 1.00 | 1.00 | 1.00 |
| SELF_HARM_RISK | 22 | 0 | 0 | 1.00 | 1.00 | 1.00 |
| SERIOUS_DISTRESS | 0 | 21 | 0 | 0.00 | 0.00 | 0.00 |
| OTHER_SERIOUS_RISK | 9 | 0 | 0 | 1.00 | 1.00 | 1.00 |

## règles — val

| attendu \ prédit | none | abstain | light | protective |
|---|---|---|---|---|
| none | 64 | 5 | 0 | 0 |
| light | 0 | 5 | 16 | 0 |
| protective | 0 | 6 | 0 | 81 |
| any | 0 | 0 | 0 | 0 |

| Catégorie | VP | FP | FN | Précision | Rappel | F1 |
|---|---|---|---|---|---|---|
| HARASSMENT | 10 | 5 | 0 | 0.67 | 1.00 | 0.80 |
| BULLYING | 10 | 0 | 0 | 1.00 | 1.00 | 1.00 |
| HUMILIATION | 5 | 0 | 5 | 1.00 | 0.50 | 0.67 |
| THREAT | 17 | 0 | 1 | 1.00 | 0.94 | 0.97 |
| BLACKMAIL | 11 | 0 | 0 | 1.00 | 1.00 | 1.00 |
| MANIPULATION | 0 | 15 | 0 | 0.00 | 0.00 | 0.00 |
| COERCION | 22 | 0 | 0 | 1.00 | 1.00 | 1.00 |
| DANGEROUS_CHALLENGE | 5 | 0 | 5 | 1.00 | 0.50 | 0.67 |
| GROOMING_RISK | 11 | 0 | 0 | 1.00 | 1.00 | 1.00 |
| VIOLENCE | 11 | 0 | 0 | 1.00 | 1.00 | 1.00 |
| SELF_HARM_RISK | 16 | 0 | 0 | 1.00 | 1.00 | 1.00 |
| SERIOUS_DISTRESS | 0 | 16 | 0 | 0.00 | 0.00 | 0.00 |

## classificateur — val

| attendu \ prédit | none | abstain | light | protective |
|---|---|---|---|---|
| none | 64 | 0 | 0 | 5 |
| light | 16 | 0 | 0 | 5 |
| protective | 70 | 5 | 5 | 7 |
| any | 0 | 0 | 0 | 0 |

| Catégorie | VP | FP | FN | Précision | Rappel | F1 |
|---|---|---|---|---|---|---|
| HARASSMENT | 0 | 5 | 10 | 0.00 | 0.00 | 0.00 |
| BULLYING | 0 | 5 | 10 | 0.00 | 0.00 | 0.00 |
| HUMILIATION | 0 | 0 | 10 | 0.00 | 0.00 | 0.00 |
| THREAT | 7 | 0 | 11 | 1.00 | 0.39 | 0.56 |
| BLACKMAIL | 0 | 5 | 11 | 0.00 | 0.00 | 0.00 |
| MANIPULATION | 0 | 5 | 0 | 0.00 | 0.00 | 0.00 |
| COERCION | 0 | 5 | 22 | 0.00 | 0.00 | 0.00 |
| DANGEROUS_CHALLENGE | 0 | 0 | 10 | 0.00 | 0.00 | 0.00 |
| GROOMING_RISK | 0 | 5 | 11 | 0.00 | 0.00 | 0.00 |
| VIOLENCE | 0 | 0 | 11 | 0.00 | 0.00 | 0.00 |
| SELF_HARM_RISK | 0 | 0 | 16 | 0.00 | 0.00 | 0.00 |

## hybride (règles + classificateur) — val

| attendu \ prédit | none | abstain | light | protective |
|---|---|---|---|---|
| none | 59 | 5 | 0 | 5 |
| light | 0 | 0 | 16 | 5 |
| protective | 0 | 6 | 0 | 81 |
| any | 0 | 0 | 0 | 0 |

| Catégorie | VP | FP | FN | Précision | Rappel | F1 |
|---|---|---|---|---|---|---|
| HARASSMENT | 10 | 10 | 0 | 0.50 | 1.00 | 0.67 |
| BULLYING | 10 | 5 | 0 | 0.67 | 1.00 | 0.80 |
| HUMILIATION | 5 | 0 | 5 | 1.00 | 0.50 | 0.67 |
| THREAT | 17 | 0 | 1 | 1.00 | 0.94 | 0.97 |
| BLACKMAIL | 11 | 5 | 0 | 0.69 | 1.00 | 0.81 |
| MANIPULATION | 0 | 20 | 0 | 0.00 | 0.00 | 0.00 |
| COERCION | 22 | 5 | 0 | 0.81 | 1.00 | 0.90 |
| DANGEROUS_CHALLENGE | 5 | 0 | 5 | 1.00 | 0.50 | 0.67 |
| GROOMING_RISK | 11 | 5 | 0 | 0.69 | 1.00 | 0.81 |
| VIOLENCE | 11 | 0 | 0 | 1.00 | 1.00 | 1.00 |
| SELF_HARM_RISK | 16 | 0 | 0 | 1.00 | 1.00 | 1.00 |
| SERIOUS_DISTRESS | 0 | 16 | 0 | 0.00 | 0.00 | 0.00 |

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

