# Prochaines étapes recommandées

## Priorité 1 — Sûreté avant fonctionnalités
1. **Validation externe** (`BLOCKERS.md` B1) : juriste, spécialistes de la
   protection de l'enfance, audit de sécurité. Rien de réel avant.
2. **Pousser le dépôt** (B5), puis activer une CI : `dart test` (paquets),
   `flutter test`, `tools/e2ee/run_e2ee_check.sh`, build Linux et APK, `osv-scanner`.
3. Raccorder `identityVerified` (Family) à la **signature croisée Matrix
   réelle** du client.

## Priorité 2 — Qualité de détection
4. Corpus **annoté réel** (cadre éthique, consentement) ; réévaluer sur un
   jeu de test tenu à l'écart.
5. Remplacer le classificateur n-grammes par un classificateur multilingue
   distillé (ONNX via `flutter_onnxruntime` ou LiteRT via `flutter_litert`),
   mesuré avec `bin/benchmark_suite.dart`.
6. LLM local seulement en cas de doute, et seulement sur le matériel adapté
   (voir `BENCHMARKS.md` pour les mesures).

## Priorité 3 — Produit
7. Persistance chiffrée locale des données Family ; synchronisation via les
   salons Matrix chiffrés (le transport existe et est testé).
8. Traduction anglaise des écrans Guardian et Family.
9. Écran de gestion des modèles (consentement, taille, suppression) branché
   sur `ModelManager`.
10. Push auto-hébergé (Sygnal / UnifiedPush) avec contenu générique.
11. Compilations iOS, macOS et Windows sur les machines adéquates.
