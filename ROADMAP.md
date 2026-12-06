# Feuille de route

## v0.2.0 — Première application de test (cette version)
Fork FluffyChat, identité SafeLink, Synapse privé, E2EE vérifié côté
serveur, Guardian expérimental (règles), écrans de démonstration, fondations
de l'espace adulte de confiance et de la gestion des modèles.

## v0.3 — Fiabiliser la base
- Notifications : option « masquer le contenu », activée par défaut pour les profils enfant et ado.
- Désactiver ou filtrer le pré-remplissage des rapports d'erreur.
- Niveau de journalisation du SDK réduit en version de production.
- Traduction anglaise des écrans Guardian.
- TLS de bout en bout pour l'instance (proxy inverse documenté et testé), sauvegardes PostgreSQL.
- Passerelle push auto-hébergée (Sygnal) ou UnifiedPush, documentée.
- CI : `dart test`, `flutter test`, `run_e2ee_check.sh`, `osv-scanner`, build Linux et APK.
- Vérifier et signer les binaires ; SBOM.

## v0.4 — Guardian : classificateur léger
- Corpus annoté réel avec consentement, cadre éthique, avis de spécialistes de la protection de l'enfance.
- Classificateur ONNX/LiteRT (≤ 150 Mo), mesures FP/FN par catégorie sur le jeu de contrôle.
- Écran de gestion des modèles (consentement, taille, suppression) ; manifeste signé.

## v0.5 — Adulte de confiance réel
- Association reliée à la vérification Matrix (signature croisée).
- Transport des alertes minimisées par message Matrix chiffré vers un salon dédié, avec consentement.
- Contestation transmise, conservation appliquée des deux côtés.

## Plus tard
- Modèle contextuel optionnel (llamadart : llama.cpp / LiteRT-LM) sur le matériel adapté.
- Compilation et tests iOS, macOS et Windows (identifiants préparés, non vérifiés).
- Appels : audit LiveKit / Element Call.
- Évaluation externe de sécurité.
