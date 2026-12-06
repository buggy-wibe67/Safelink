# Modèle de menace — SafeLink v0.2.0

Périmètre : client SafeLink (fork de FluffyChat v2.11.6), Synapse privé,
moteur Guardian, espace « adulte de confiance » (démonstration).

## Actifs à protéger

1. Contenu des conversations (texte, médias), en clair uniquement sur les
   appareils des participants.
2. Clés cryptographiques (Olm/Megolm, signature croisée, sauvegarde SSSS).
3. Métadonnées : qui parle à qui, quand, appartenance aux salons.
4. Alertes de protection et leur historique.
5. Comptes des utilisateurs protégés et des adultes de confiance.
6. Intégrité du client, du moteur Guardian et des modèles d'IA.

## Principes non négociables

- Chiffrement de bout en bout standard Matrix (vodozemac), **non modifié**.
- Pas de séquestre de clés, pas d'appareil fantôme, pas de porte dérobée.
- Guardian analyse **sur l'appareil**, après déchiffrement légitime, sans
  transmettre ni conserver les messages.
- Aucun parent ne peut déchiffrer les conversations. L'espace parental n'a
  aucune permission sur les messages, contacts, fichiers ou clés (garanti par
  la liste fermée `ParentalPermission`, testée).
- Pas de surveillance cachée : l'indicateur de protection est toujours visible.

## Menaces et mesures

| # | Menace | Mesures v0.2 | Reste à faire / limite |
|---|---|---|---|
| T1 | **Serveur compromis ou curieux** lisant les messages | E2EE activé par défaut pour tout salon ; **vérifié** : 7 événements chiffrés, 0 en clair, marqueur absent de la base (`docs/reports/e2ee-verification.md`) | Le serveur voit les **métadonnées** (membres, horaires, tailles). La désactivation de la fédération **ne protège pas** contre un administrateur malveillant. |
| T2 | Exposition accidentelle des services | Synapse écoute sur 127.0.0.1 ; ressource `federation` absente ; `federation_domain_whitelist: []` ; port 8448 non publié ; inscription fermée ; mots de passe ≥ 12 caractères | TLS (proxy inverse) à configurer par l'hébergeur ; pare-feu ; pas de supervision ni de sauvegarde automatisée |
| T3 | Fuites dans les **journaux** | Guardian n'écrit aucun texte de message dans les journaux | Le SDK Matrix garde des journaux en mémoire (`Logs()`), visibles dans « Journaux » ; à revoir (niveau en production) |
| T4 | Fuites dans les **rapports de crash** | Envoi automatique désactivé par défaut (amont) ; liens redirigés vers le dépôt SafeLink | Le bouton « Signaler » pré-remplit une issue GitHub avec la pile d'appels : risque si une exception contient du texte. À désactiver ou filtrer en v0.3. |
| T5 | Fuites dans les **notifications** | Passerelle push FluffyChat retirée par défaut (aucun tiers) | Les notifications locales **affichent le texte déchiffré** (écran verrouillé). À ajouter : option « masquer le contenu », activée par défaut pour les mineurs. |
| T6 | Fuites dans les **sauvegardes** | Android : `allowBackup=false` (amont) ; base locale chiffrée (SQLCipher) ; secrets dans le trousseau du système | Sauvegardes de bureau (dossier personnel) hors de notre contrôle ; iOS non vérifié |
| T7 | Accès non autorisé aux **alertes** | Alertes minimisées (catégorie, gravité, heure arrondie), visibles seulement par l'association destinataire avec la permission adéquate ; révocation qui efface les alertes ; conservation bornée à 90 jours | En v0.2, alertes **en mémoire, démonstration seulement**. Transport réel à concevoir : message Matrix chiffré vers un salon vérifié. |
| T8 | **Détournement du compte parental** | Association = double confirmation + code + appareils vérifiés (signature croisée) ; révocable par l'enfant ; aucune donnée sensible exposée même en cas de détournement | Pas encore relié à la vérification Matrix réelle ; anti-abus (limiter les ré-associations) à concevoir |
| T9 | **Adulte lié impliqué** (ex. auteur des messages) | Routage : un adulte dont la clé correspond à l'expéditeur n'est jamais destinataire ; repli vers l'adulte alternatif, sinon aucune alerte et aide directe ; la détresse exige le consentement de l'utilisateur | Implication indirecte (complice, autre compte) non détectable |
| T10 | **Compromission du moteur IA** / modèle modifié | Modèles : consentement explicite, SHA-256, liste blanche de licences, HTTPS ; signaux LLM seuls plafonnés, sans escalade | Manifeste signé à ajouter ; isolation du moteur natif (processus séparé) à étudier |
| T11 | **Injection de prompt** via un message | Délimiteurs, consigne explicite, sortie JSON validée ; le LLM ne peut pas effacer une règle ; Ollama limité aux données synthétiques ; 4 scénarios d'injection testés | Un message peut contenir des marqueurs de citation (« il a dit… ») pour atténuer une règle : contournement résiduel connu |
| T12 | Contournement des **règles** (fautes, emojis, langues) | Normalisation (leetspeak, invisibles, espacement, abréviations) | 85 % de faux négatifs sur le jeu de contrôle ; langues hors FR/EN non couvertes |
| T13 | Contournement des **autorisations** (activer Guardian sur de vrais comptes, forcer des alertes) | Mode démo exigé **et** compte sur un serveur de démonstration ; `AlertGenerator` refuse hors démo ; `OllamaEngine` refuse les données réelles | Ces garde-fous sont dans le client : un client modifié peut les retirer (voir T14) |
| T14 | **Client Matrix tiers** ou client modifié | — | Guardian n'existe que dans SafeLink. Avec Element ou un fork, aucune protection : c'est une limite assumée. On ne la compense pas par de la surveillance côté serveur ou une cryptographie non standard. |
| T15 | **Appareil compromis** (logiciel espion, root) | Stockage chiffré du SDK | Aucune protection possible contre un appareil compromis : l'attaquant voit ce que voit l'utilisateur. |
| T16 | **Mise à jour malveillante** | Dépendances épinglées (`pubspec.lock`), version Synapse épinglée, fusion amont par tag (`UPSTREAM.md`) | Pas encore de signature des versions SafeLink, de builds reproductibles ni de SBOM |
| T17 | Fuite de l'adresse IP / métadonnées vers des tiers | Retirés : liste de serveurs publics (GitHub), passerelle push FluffyChat, vérification de mise à jour, `trusted_key_servers` matrix.org | Aperçus de cartes (OpenStreetMap), avatars Gravatar éventuels, LiveKit : à auditer |
| T18 | Faux positifs nuisibles (stigmatisation, censure) | Aucune catégorie sur l'identité ; jamais d'alerte sur un mot-clé seul ; abstention ; contestation ; détresse = aide, jamais blocage | Validation par des spécialistes et sur des données réelles indispensable |

## Hors périmètre v0.2

iOS, macOS et Windows : non compilés, non testés. Appels audio/vidéo
(LiveKit/Element Call) non audités. Analyse des images et des sons absente.
