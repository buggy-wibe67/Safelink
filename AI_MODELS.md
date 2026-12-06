# Moteurs d'IA embarqués et gestion des modèles

*Étude du 7 décembre 2026. Les licences, versions et plateformes déclarées
ont été vérifiées le jour même sur GitHub, pub.dev et PyPI. **Aucun modèle
n'a été téléchargé ni exécuté** sur cette machine : les chiffres de mémoire,
de taille et de vitesse ci-dessous sont des ordres de grandeur publics à
confirmer par des mesures (voir « Protocole de mesure »).*

## 1. Principe retenu : règles → classificateur léger → modèle contextuel

Guardian ne dépend d'aucun moteur. Le pipeline (`GuardianEngine`) enchaîne :

| Étape | Rôle | Implémentation v0.2 | Coût |
|---|---|---|---|
| 1. `RuleBasedEngine` | Détection déterministe, toujours présente, secours | **Fait** | ~110 µs/message, < 10 Mo (mesuré) |
| 2. `LightClassifierEngine` | Classificateur spécialisé (quelques dizaines de Mo) | Interface + adaptateur, **aucun modèle** | à mesurer |
| 3. Modèle contextuel | LLM local, consulté **seulement en cas de doute** | `OllamaEngine` (tests synthétiques) ; `EmbeddedLlmEngine` (interface) | à mesurer |

Pourquoi un classificateur avant un LLM : le jeu de contrôle montre **85 % de
faux négatifs** pour les règles seules (voir `GUARDIAN_ENGINE.md`). Le besoin
est de généraliser à des formulations nouvelles. Un classificateur
multilingue fin (famille BERT/MiniLM/XLM-R, distillé, quantifié en int8) est
le candidat naturel. Il est rapide, déterministe pour une entrée donnée et
mesurable par catégorie. Un LLM génératif est plus lourd, plus lent et plus
exposé à l'injection de prompt. Il n'apporte de valeur que pour le contexte
ambigu, et seulement sur le matériel qui le permet.

Règles de combinaison déjà en place dans la politique :
- le LLM ne peut pas annuler un signal des règles ;
- un signal issu **uniquement** du LLM est plafonné (0,6) et ne déclenche
  jamais d'escalade.

## 2. Bibliothèques étudiées

| Projet | Licence (vérifiée) | Activité | Plateformes déclarées | Formats | Remarques |
|---|---|---|---|---|---|
| **llama.cpp** (ggml-org) | MIT | dernier commit au 07/12/2026 | toutes (C/C++) ; CPU, Metal, Vulkan, CUDA | GGUF | Référence des LLM locaux ; nécessite une liaison Dart |
| **llamadart** (pub, leehack) | MIT | 0.25.1 publiée le 04/12/2026, poussé le 06/12 | Android, iOS, Linux, macOS, Windows, **Web** (WebGPU/wasm) | GGUF (llama.cpp), `.litertlm` (LiteRT-LM) | API Dart unique pour 2 moteurs ; iOS ≥ 16.4, macOS ≥ 14 ; projet récent, un mainteneur principal |
| llama_cpp_dart (pub) | MIT | 0.2.2 du 02/01/2026 | Android, iOS, Linux, macOS, Windows | GGUF | Moins actif que llamadart |
| **LiteRT-LM** (google-ai-edge) | Apache-2.0 | poussé le 06/12/2026 | Android, iOS, Linux, macOS, Windows (via llamadart) | `.litertlm` | Moteur LLM de Google pour l'appareil (Gemma, Qwen) |
| **flutter_litert** (pub, google-ai-edge) | Apache-2.0 | 4.3.0 du 03/12/2026 | Android, iOS, Linux, macOS, Windows, Web | `.tflite` | **Candidat pour le classificateur léger** |
| tflite_flutter (pub) | Apache-2.0 | 0.12.1 du 28/10/2025 | Android, iOS, Linux, macOS, Windows | `.tflite` | Remplacé de fait par flutter_litert |
| **ONNX Runtime** | MIT (PyPI 1.32.0) | **le dépôt GitHub `microsoft/onnxruntime` renvoie 404 le 07/12/2026** ; publications PyPI à jour | toutes | ONNX | À re-vérifier : déplacement du dépôt ? |
| **flutter_onnxruntime** (pub) | MIT | 1.10.0 du 29/11/2026 | Android, iOS, Linux, macOS, Windows, Web | ONNX (ORT 1.28.0) | **Candidat pour le classificateur léger** |
| onnxruntime (pub, gtbluesky) | MIT | 1.4.1 de mars 2024 | mobile + bureau | ONNX | Inactif : écarté |
| flutter_gemma | MIT | 1.11.4 du 05/10/2026 ; dépôt déplacé (« legacy ») | toutes | Gemma | Statut ambigu : écarté pour l'instant |
| mediapipe_genai | BSD-3-Clause | 0.0.1 de mai 2024 | Android, iOS, macOS | — | Inactif : écarté |
| fllama | MIT | 0.0.1 de nov. 2024 | Android, iOS | GGUF | Inactif : écarté |

« Plateformes déclarées » signifie les plateformes annoncées sur pub.dev,
pas une vérification fonctionnelle. Aucune de ces bibliothèques n'a été
compilée dans SafeLink en v0.2.

## 3. Ordres de grandeur (à confirmer par mesure)

| Type de modèle | Taille sur disque | RAM en inférence | Latence par message | Énergie |
|---|---|---|---|---|
| Règles Guardian (mesuré) | < 100 Ko | ~10 Mo (processus Dart entier) | ~0,11 ms (Ryzen 5 3500U) | négligeable |
| Classificateur distillé int8 (~20–100 M paramètres) | 20–120 Mo | 50–300 Mo | ~5–50 ms CPU mobile | faible si ponctuel |
| LLM 0,5–1,5 B paramètres, quantifié 4 bits | 0,4–1,2 Go | 0,6–2 Go | 0,3–3 s pour un court verdict | élevée : à réserver au doute |
| LLM 3–4 B, 4 bits | 2–2,5 Go | 2,5–4 Go | plusieurs secondes sur mobile | trop coûteux sur mobile |

## 4. Profils matériels (implémentés dans `ModelManager`)

| Profil | Détection | Moteurs autorisés | Budget disque cumulé |
|---|---|---|---|
| Téléphone ancien / entrée de gamme | mobile, < 4 Go RAM ou < 6 cœurs | règles seules | 0 |
| Smartphone milieu de gamme | mobile, 4–8 Go | règles + classificateur | 150 Mo |
| Smartphone haut de gamme | mobile, ≥ 8 Go | + petit LLM | 1,5 Go |
| Ordinateur sans GPU | bureau | + LLM | 2,5 Go |
| Ordinateur avec GPU | bureau, GPU dédié, ≥ 8 Go | + LLM | 5 Go |

## 5. Gestion des modèles (fondation implémentée et testée)

`packages/guardian_ia/lib/src/models/model_manager.dart` :
- **aucun téléchargement automatique** : `install()` exige un
  `DownloadConsent` lié à l'identifiant **et à la taille exacte** du modèle ;
- vérification **SHA-256** après téléchargement ; un fichier modifié est
  rejeté et n'est pas écrit ;
- **liste blanche de licences** (Apache-2.0, MIT, BSD) ; les licences à
  conditions (Gemma, Llama, Qwen) sont refusées tant que le projet ne les a
  pas validées explicitement ;
- source HTTPS obligatoire, budget par profil, RAM minimale ;
- suppression d'un modèle ;
- le module ne fait **aucune requête lui-même** : le téléchargement est
  délégué à un `ModelFetcher` fourni par l'application. Il n'y a donc ni
  télémétrie, ni requête cachée, et le fonctionnement hors ligne est
  garanti une fois le modèle installé.

À ajouter avant toute diffusion :
- manifeste de modèles **signé** (clé de publication SafeLink) ;
- reprise des téléchargements et Wi-Fi uniquement ;
- écran de gestion (installer, voir la taille, supprimer).

## 6. Recommandation

1. **v0.3 : classificateur léger** via `flutter_onnxruntime` ou
   `flutter_litert`, entraîné ou affiné sur un corpus annoté dans un cadre
   éthique, en français d'abord. Objectif : réduire les faux négatifs du jeu
   de contrôle sans augmenter les faux positifs.
2. **v0.4 : modèle contextuel optionnel** via `llamadart` (llama.cpp +
   LiteRT-LM derrière une seule API, Web compris), réservé aux profils haut
   de gamme et au doute.
3. Ollama reste un **outil de laboratoire** (données synthétiques
   uniquement, adresse locale imposée).

## 7. Protocole de mesure (à exécuter avant de choisir un modèle)

Sur chaque profil matériel cible : taille sur disque ; RSS au repos et en
pic ; latence p50/p95 sur les 179 scénarios ; consommation (Android Battery
Historian / `powermetrics` macOS) pour 1 000 messages ; FP/FN sur le jeu de
contrôle ; comportement hors ligne (mode avion).
