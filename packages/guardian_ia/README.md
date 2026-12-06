# guardian_ia

Moteur d'analyse locale de SafeLink. Paquet **Dart pur**, sans dépendance au
SDK Matrix ni à Flutter : il reçoit un texte déjà en clair sur l'appareil et
renvoie un verdict. Il ne stocke rien et ne contacte aucun serveur distant.

```dart
final engine = GuardianEngine(
  policy: const DecisionPolicy(PolicyThresholds.child),
  llm: OllamaAnalyzer(model: 'llama3.2:3b'), // optionnel, 127.0.0.1 uniquement
);
final v = await engine.evaluate(
  const GuardianMessage(text: '...', direction: MessageDirection.incoming),
);
switch (v.action) { /* allow | warn | confirmOrHide | block */ }
```

Pipeline : normalisation → règles (termes, motifs, JSON configurable) →
LLM local facultatif → politique de décision (profils enfant / ado / adulte).

## Commandes

```bash
dart test                                    # 25 tests
dart analyze
echo "c'est notre secret" | dart run bin/guardian_cli.dart
dart run bin/guardian_cli.dart --ollama --model llama3.2:3b   # nécessite Ollama local
```

Le jeu de règles par défaut est une **démonstration** : la version de
production doit être construite avec des spécialistes et évaluée sur un
corpus annoté. Voir `../../docs/02-architecture.md`.
