# Confidentialité — SafeLink v0.2.0 (version expérimentale)

## En bref

- Vos messages sont **chiffrés de bout en bout**. Le serveur ne peut pas les
  lire : c'est vérifié par un test automatique sur la base du serveur.
- **Guardian** est désactivé par défaut. En v0.2, il ne fonctionne qu'en
  **mode démonstration**, avec des comptes fictifs.
- Quand Guardian fonctionne, il analyse les messages **uniquement sur votre
  appareil**. Il n'envoie, ne stocke et ne journalise **aucun** message.
- **Personne d'autre**, ni un parent, ni l'administrateur du serveur, ne
  peut lire vos conversations grâce à SafeLink.
- L'absence d'alerte ne prouve pas l'absence de danger.

## Données traitées

| Donnée | Où | Qui y a accès |
|---|---|---|
| Contenu des messages | Chiffré en transit et sur le serveur ; en clair seulement sur les appareils des participants | Les participants |
| Clés de chiffrement | Sur vos appareils (stockage chiffré), sauvegarde chiffrée optionnelle sur le serveur | Vous seul (phrase de récupération) |
| Métadonnées (membres, horaires) | Serveur privé | L'administrateur du serveur |
| Verdicts Guardian | Mémoire de l'application, jamais écrits sur disque | Vous, sur l'écran |
| Réglages Guardian | Préférences locales de l'application | Vous |
| Identifiants d'expéditeur pour Guardian | Hachage salé, local | Personne (le sel ne quitte pas l'appareil) |
| Alertes de démonstration | Mémoire de l'application | Écran de démonstration seulement |

## Ce que SafeLink n'envoie plus (par rapport à FluffyChat)

- Liste de serveurs publics téléchargée depuis GitHub.
- Passerelle de notifications push de FluffyChat (par défaut).
- Vérification automatique des mises à jour.
- Interrogation des serveurs de clés de matrix.org (côté serveur).

## Espace « adulte de confiance » (démonstration)

L'adulte de confiance ne voit **jamais** les messages, les contacts, les
fichiers ou les clés. Il ne pourrait recevoir que des alertes minimisées :
catégorie, gravité, heure arrondie, statut. Il faut pour cela que
l'utilisateur protégé l'ait autorisé, et la détresse exige son accord au
moment de l'alerte. L'utilisateur protégé peut contester une alerte et
révoquer l'association. En v0.2, aucune alerte n'est envoyée.

## Limites

Voir `THREAT_MODEL.md` : notifications système affichant le texte, journaux
du SDK en mémoire, appareil compromis, autres clients Matrix.
