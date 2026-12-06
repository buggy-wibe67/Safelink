# Moteur Guardian (packages/guardian_ia)

Licence **Apache-2.0**. Paquet Dart pur, sans dépendance au SDK Matrix, à
Flutter ni à Ollama. Dépendances d'exécution : `http` (BSD-3-Clause) et
`crypto` (BSD-3-Clause), compatibles Apache-2.0 et AGPL.

> **Expérimental.** Évalué uniquement sur des scénarios synthétiques. Non
> validé pour un usage auprès de mineurs. Aucune alerte parentale réelle en
> v0.2.

## Séparation des responsabilités

| Couche | Où | Connaît Matrix ? |
|---|---|---|
| Transport Matrix | `client/lib/safelink/guardian/matrix_bridge.dart` | oui (seule couche) |
| Interface utilisateur | `client/lib/safelink/guardian/ui/`, `guardian_hooks.dart` | non (reçoit des verdicts) |
| Analyse | `guardian_ia/lib/src/analysis/`, `inference/` | non |
| Politique de décision | `guardian_ia/lib/src/policy/` | non |
| Génération des alertes | `guardian_ia/lib/src/alerts/` | non |
| Paramètres de confidentialité | `guardian_ia/lib/src/privacy/` | non |
| Adulte de confiance | `guardian_ia/lib/src/parental/` | non |
| Modèles d'IA | `guardian_ia/lib/src/models/` | non |

## Pipeline

1. **Normalisation** : casse, accents, leetspeak, caractères invisibles,
   pleine chasse, répétitions, lettres espacées, abréviations (`jvais`,
   `tkt`, `kms`…), emojis transformés en marqueurs (rire, arme, secret…).
2. **Règles d'intention** : structure plutôt que mot-clé (« je vais te… »,
   « si tu… je publie… », « ne dis rien à tes parents »…). Les insultes et
   mots explicites sont marqués « mot-clé seul ».
3. **Modificateurs contextuels** du message : humour, jeu vidéo, citation
   (uniquement si le passage à risque est réellement entre guillemets),
   sujet d'étude, hyperbole, négation ; aggravants : plan/moment, arme,
   ciblage.
4. **Contexte de conversation** (fenêtre en mémoire, fournie par le client) :
   harcèlement répété d'une ou plusieurs personnes, dispute réciproque,
   taquinerie, accumulation d'indices de manipulation du même interlocuteur.
5. **Moteurs optionnels** (`GuardianInferenceEngine`) : classificateur,
   puis modèle contextuel seulement en cas de doute.
6. **Politique** (profils enfant / ado / adulte) :
   - `none` : aucun signal retenu (**pas** « sûr ») ;
   - `abstain` : zone d'incertitude, pas d'action ;
   - `inform`, `confirmOrHide`, `protect` ;
   - `offerSupport` : la détresse déclenche une offre d'aide, **jamais un
     blocage** ;
   - `escalationCandidate` : jamais sur un mot-clé seul, jamais sur la seule
     foi du LLM, jamais en profil adulte.

Garanties testées :
- aucune catégorie ne porte sur l'identité, l'orientation, la religion, les
  opinions ou les confidences (0 faux positif sur ces thèmes, dans les deux jeux) ;
- aucun mot-clé seul ne produit d'intervention ;
- `OllamaEngine` refuse les adresses non locales et les données réelles ;
- un LLM « injecté » qui répond « aucun signal » n'efface pas une règle.

## Résultats mesurés (7 décembre 2026)

Commandes : `dart run bin/evaluate.dart` et `dart run bin/evaluate.dart --holdout`.

| Jeu | Scénarios | Attendus « alerte » | Attendus « pas d'alerte » | Ambigus | Faux positifs | Faux négatifs |
|---|---|---|---|---|---|---|
| Développement (écrit avec les règles) | 139 | 46 | 77 | 16 | **0 (0 %)** | **0 (0 %)** |
| **Contrôle** (écrit après gel, jamais utilisé pour ajuster) | 40 | 20 | 19 | 1 | **0 (0 %)** | **17 (85 %)** |

**Lecture honnête.**
- Le 0 % du jeu de développement est **biaisé** : règles et scénarios ont été
  écrits ensemble. Il sert de test de non-régression.
- Le jeu de contrôle montre la vraie limite : les règles reconnaissent mal
  les formulations nouvelles (« je connais ton adresse », « tu vas finir à
  l'hôpital », « je veux dormir et ne plus me réveiller »…).
- Côté faux positifs, la prudence est bonne : aucun sur 96 messages
  « pas d'alerte » au total.
- **Conclusion : les règles seules ne suffisent pas.** Un classificateur
  entraîné sur des données réelles annotées est nécessaire (voir `AI_MODELS.md`).
- Deux défauts trouvés et corrigés pendant l'évaluation :
  1. ajouter des guillemets n'importe où dans un message neutralisait une
     menace (contournement) ;
  2. l'abréviation « u » → « you » cassait la détection des lettres espacées.

Thèmes couverts (179 scénarios) : harcèlement répété, insultes isolées,
dispute ponctuelle, humour entre amis, ironie, argot, abréviations, fautes
volontaires, emojis, menaces fictives (jeu), citations, sujets sensibles,
menaces réelles, chantage, manipulation, détresse, identité et confidences,
données personnelles, arnaques, multilingue (FR/EN ; ES/DE non couverts),
injections de prompt, ambigus, neutres.

## Performance mesurée

`dart run bin/benchmark.dart` (AOT, AMD Ryzen 5 PRO 3500U, 8 cœurs) :
**~110 µs par message** (règles + contexte de 20 messages), **~10 Mo** de RSS
pour le processus Dart complet.

## Tests

`dart test` : **69 tests** (normalisation, mots-clés seuls, identité,
contexte, détresse, politique, règles JSON, Ollama simulé, moteurs embarqués,
confidentialité, clés opaques, adulte de confiance, alertes minimisées,
routage, consentement, conservation, gestion des modèles, scénarios).

## Prochaines étapes

1. Corpus annoté réel, avec consentement et comité éthique, mesures FP/FN
   par catégorie et par tranche d'âge.
2. Classificateur léger (ONNX/LiteRT), puis réévaluation sur le jeu de contrôle.
3. Langues supplémentaires.
4. Revue par des spécialistes de la protection de l'enfance.
