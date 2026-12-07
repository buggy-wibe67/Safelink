# Architecture SafeLink Family (v0.4, expérimental)

```
 Appareil de l'utilisateur protégé              Appareil de l'adulte de confiance
┌──────────────────────────────────┐           ┌──────────────────────────────────┐
│ Messagerie (FluffyChat, E2EE)    │           │ SafeLink Family (vue adulte)     │
│        │ texte déchiffré         │           │  alertes minimisées uniquement   │
│        ▼                         │           │        ▲                         │
│ Guardian (règles/classif./LLM)   │           │        │ déchiffrement Megolm    │
│        │ signaux                 │           │        │                         │
│        ▼                         │  Matrix   │        │                         │
│ DecisionEngine (déterministe)    │  chiffré  │        │                         │
│        │ TRUSTED_ADULT_ALERT ?   │ ───────── │ MatrixAlertTransport (réception) │
│        ▼                         │  (salon   │                                  │
│ GuardianPrivacyFilter → Minimal  │  dédié)   │                                  │
│        ▼                         │           │                                  │
│ AlertService → MatrixAlertTransport ─────────┘                                  │
└──────────────────────────────────┘     Synapse : ne voit que m.room.encrypted
```

## Paquet `packages/safelink_family` (Dart pur, Apache-2.0)

| Module | Rôle |
|---|---|
| `roles.dart` | 5 rôles (`standardUser`, `minor`, `legalGuardian`, `trustedAdult`, `technicalAdmin`), permissions en moindre privilège. **Aucune** permission sur les conversations, clés, contacts, fichiers ou la localisation. |
| `association.dart` | Invitations temporaires (15 min), code à usage unique stocké haché, QR (`safelink://family/join?...`), verrouillage après 5 essais, 5 invitations par heure maximum, vérification des rôles, **identité vérifiée exigée**, double confirmation, révocation, plusieurs adultes, adulte préféré, historique technique. |
| `protection_profile.dart` | Profils enfant / jeune ado / ado / adulte / personnalisé ; **principes verrouillés** (`LockedPrinciple`). |
| `alert_service.dart` | Service d'alertes indépendant de Matrix ; transport injectable ; cycle de vie ; déduplication ; limitation ; expiration ; suppression ; isolation. |
| `notifications.dart` | `NotificationHub` multi-canaux ; textes génériques uniquement. |
| `admin_status.dart` | État technique agrégé, réservé à `technicalAdmin`. |

## Client (`client/lib/safelink/family/`)

| Fichier | Rôle |
|---|---|
| `family_demo_service.dart` | État de démonstration (comptes fictifs, mémoire seule) |
| `family_pages.dart` | Accueil adulte, alertes, gestion familiale, confidentialité, vue enfant/ado, vue admin |
| `matrix_alert_transport.dart` | Transport des alertes par salon Matrix chiffré |

Routes : `/rooms/settings/family`, `…/family/alerts`, `…/family/manage`,
`…/family/privacy`. Le sélecteur « Voir en tant que » permet de parcourir
la démonstration du point de vue de chaque compte fictif.

## Séparation messagerie / protection

- Family ne dépend pas du SDK Matrix, sauf l'adaptateur de transport côté client.
- Matrix ignore Family : un responsable légal n'est jamais administrateur
  Matrix, et un administrateur Matrix n'a aucun rôle Family.
- Les clés de chiffrement ne sont jamais partagées : un adulte ne reçoit que
  des événements d'alerte chiffrés pour **son** appareil.

## Choix techniques

- **Alertes par salons Matrix chiffrés** plutôt qu'un nouveau service et
  protocole : on réutilise l'authentification, le chiffrement Megolm, la
  vérification d'appareil et les notifications Matrix. Il n'y a ni base
  SQL ni API supplémentaire à sécuriser. L'injection SQL est donc sans
  objet pour Family ; Synapse utilise des requêtes paramétrées.
- **État en mémoire pour la démonstration** : aucune persistance des
  alertes côté client en v0.4. À concevoir : stockage local chiffré.

## Limites (v0.4)

- Association et alertes de démonstration en mémoire, sans persistance ni
  synchronisation entre appareils (sauf le transport Matrix, testé
  séparément).
- La vérification d'identité (`identityVerified`) est fournie par le
  client ; le raccordement à la signature croisée Matrix réelle reste à faire.
- Un client modifié peut ignorer les garde-fous locaux (voir `THREAT_MODEL.md`).
