# Politique d'alerte — SafeLink (v0.3 / v0.4, expérimental)

> **Aucune alerte réelle n'est envoyée** dans ces versions. Les alertes
> sont simulées entre comptes fictifs d'un serveur de démonstration
> (`AlertService.simulationOnly`). Aucune modération réelle de
> conversations de mineurs ne doit être activée sans validation humaine,
> juridique, technique et spécialisée.

## 1. Qui décide

1. Les moteurs d'analyse (règles, classificateur, LLM local) produisent des
   **signaux** : catégorie, gravité indicative, confiance, source.
2. Le **`DecisionEngine`** (déterministe, versionné `decision-1.0.0`)
   choisit une action. **L'IA ne peut jamais envoyer d'alerte.**
3. L'**`AlertService`** crée l'alerte seulement si l'action est
   `TRUSTED_ADULT_ALERT`, et seulement sous forme de `MinimalAlert`
   produite par le `GuardianPrivacyFilter`.

## 2. Actions

| Action | Sens | Exemple |
|---|---|---|
| `NONE` | aucun signal retenu (≠ « sûr ») | message banal |
| `ABSTAIN` | doute : pas d'action | humour + hostilité, signal faible |
| `PRIVATE_REFORMULATION` | rappel privé à l'auteur avant envoi | insulte ou donnée personnelle sortante |
| `PRIVATE_SUPPORT` | message de soutien privé à l'utilisateur | humiliation, pression, détresse modérée |
| `OFFER_HELP` | ressources d'aide proposées | menace, harcèlement répété, défi dangereux |
| `REQUEST_REVIEW` | l'utilisateur est invité à décider s'il veut prévenir un adulte | chantage, manipulation, harcèlement de groupe |
| `TRUSTED_ADULT_ALERT` | **proposition** d'alerte minimisée (simulée) | risque critique corroboré, profil enfant / jeune ado |
| `URGENT_SUPPORT` | aide immédiate mise en avant (3114, 112…) | détresse avec plan, menace critique |

## 3. Conditions d'une alerte à un adulte

Toutes ces conditions sont requises :
- catégorie d'exploitation (chantage, sollicitation sexuelle, manipulation
  d'un mineur) de gravité **critique** ;
- **corroboration** : au moins deux sources (règles et contexte, ou
  classificateur) ;
- profil **enfant** ou **jeune adolescent** ;
- un adulte de confiance **actif et non impliqué** ;
- aucun signal issu du seul LLM (plafonnement) ;
- incertitude ≤ 0,6.

**Détresse** : jamais d'alerte sans le **consentement** de l'utilisateur ;
à défaut, `URGENT_SUPPORT`.

**Adulte impliqué** : si l'expéditeur est un adulte associé, il n'est
jamais destinataire. L'alerte va à l'adulte alternatif ; s'il n'y en a pas,
aucune alerte n'est créée et l'aide humaine directe est proposée (`REQUEST_REVIEW`).

## 4. Contenu d'une alerte (liste blanche)

`id`, `createdAtHour` (heure arrondie), `severity`, `categories` (au plus 2),
`summary` et `recommendation` (**textes fixes**), `policyVersion`,
`engineVersion`, `taxonomyVersion`, `expiresAt`.

Jamais : message, extrait, pièce jointe, nom ou identifiant d'interlocuteur,
salon, clé, donnée médicale, raisonnement du modèle. `MinimalAlert.fromJson`
rejette tout champ inconnu et tout texte libre.

## 5. Cycle de vie

`CREATED → PENDING_REVIEW → DELIVERED → ACKNOWLEDGED → IN_PROGRESS → RESOLVED`,
plus `DISPUTED` (par l'utilisateur protégé seulement), `EXPIRED` et `DELETED`.
Les transitions sont contrôlées (`allowedTransitions`).

- Conservation : 1 à 90 jours (30 par défaut). Les alertes expirées sont
  ensuite supprimées.
- Suppression : définitive, l'alerte n'est plus récupérable.
- Révocation d'une association : ses alertes sont supprimées.
- Déduplication : même catégorie et même gravité sur 6 h, compteur d'occurrences.
- Limitation : au-delà de 5 alertes par 24 h, les suivantes attendent une revue.

## 6. Notifications

Contenu **toujours générique**, quel que soit le canal (interne, Matrix,
Android, iOS, bureau) : « Une notification de protection nécessite votre
attention. » Aucune catégorie n'apparaît sur un écran verrouillé.

## 7. Transport

Salon Matrix **chiffré** dédié (Megolm). Événement
`io.github.buggy_wibe67.safelink.alert`. Le transport refuse un salon non
chiffré et revérifie le filtre de confidentialité avant l'envoi. Vérifié de
bout en bout contre un vrai Synapse (`tools/e2ee/run_e2ee_check.sh`).

## 8. Ce que la politique interdit

Sanction automatique, exclusion automatique, lecture des conversations,
localisation, surveillance secrète, association cachée, alerte sur un
mot-clé seul, alerte sur une identité, une orientation, une religion, une
opinion ou une confidence.
