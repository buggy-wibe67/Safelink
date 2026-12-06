# guardian_ia

Moteur d'analyse locale de SafeLink — **Apache-2.0** (voir `LICENSE`).

Paquet **Dart pur**, sans dépendance au SDK Matrix, à Flutter ni à Ollama. Il
reçoit un texte déjà en clair sur l'appareil et renvoie un verdict ; il ne
stocke rien et ne contacte aucun serveur distant.

> **Statut expérimental.** Évalué uniquement sur des scénarios synthétiques.
> Non validé pour une utilisation auprès de mineurs. Voir
> `../../GUARDIAN_ENGINE.md` pour les résultats et les limites.

```dart
final engine = GuardianEngine(policyConfig: PolicyConfig.child);
final v = await engine.evaluate(
  const GuardianMessage(text: '...', direction: MessageDirection.incoming),
  context: ConversationContext(recent: derniersMessages), // mémoire seule
);
// v.action : none | abstain | inform | confirmOrHide | protect
// v.offerSupport, v.escalationCandidate, v.uncertainty, v.mode
```

| Module | Rôle |
|---|---|
| `analysis/` | normalisation, lexique, règles, analyse contextuelle |
| `inference/` | `GuardianInferenceEngine` : `RuleBasedEngine`, `LightClassifierEngine`, `OllamaEngine`, `EmbeddedLlmEngine` |
| `policy/` | décision (profils enfant / ado / adulte, abstention) |
| `alerts/` | alertes minimisées, démonstration uniquement |
| `privacy/` | paramètres de confidentialité |
| `parental/` | association adulte de confiance, permissions, conservation |
| `models/` | gestion des modèles (profils matériels, consentement, SHA-256, licences) |

```bash
dart test                                  # 68 tests
dart run bin/evaluate.dart                 # jeu de développement (139 scénarios)
dart run bin/evaluate.dart --holdout       # jeu de contrôle (40 scénarios)
dart run bin/benchmark.dart                # latence
echo "je sais où tu habites" | dart run bin/guardian_cli.dart --profile child
```
