// SPDX-License-Identifier: Apache-2.0
// SPDX-FileCopyrightText: 2026 SafeLink contributors

/// Guardian IA — moteur d'analyse locale de SafeLink.
///
/// Indépendant du client Matrix et de tout moteur d'IA particulier. Il reçoit
/// du texte déjà déchiffré sur l'appareil et renvoie un verdict ; il ne
/// stocke rien et n'émet aucune requête hors de l'appareil.
///
/// Modules séparés :
/// * analyse (`analysis/`, `inference/`) ;
/// * politique de décision (`policy/`) ;
/// * génération d'alertes (`alerts/`) ;
/// * paramètres de confidentialité (`privacy/`) ;
/// * adulte de confiance (`parental/`) ;
/// * gestion des modèles (`models/`).
library;

export 'src/alerts/alerts.dart';
export 'src/analysis/context.dart' show ConversationContext, ContextAssessment;
export 'src/analysis/default_rules.dart';
export 'src/analysis/normalizer.dart';
export 'src/analysis/rules.dart';
export 'src/classifier/ngram_classifier.dart'
    show NgramModel, NgramTextClassifier, NgramClassifierEngine;
export 'src/classifier/ngram_model_data.dart';
export 'src/engine.dart';
export 'src/evaluation/lab_scenarios.dart';
export 'src/inference/embedded_engines.dart';
export 'src/inference/inference_engine.dart';
export 'src/inference/ollama_engine.dart';
export 'src/inference/openai_local_engine.dart';
export 'src/inference/rule_based_engine.dart';
export 'src/models.dart';
export 'src/models/model_manager.dart';
export 'src/parental/trusted_adult.dart';
export 'src/policy/decision_engine.dart';
export 'src/policy/policy.dart';
export 'src/privacy/privacy_filter.dart';
export 'src/privacy/privacy_settings.dart';
export 'src/taxonomy.dart';
