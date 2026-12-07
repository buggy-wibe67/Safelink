// SPDX-License-Identifier: Apache-2.0
// SPDX-FileCopyrightText: 2026 SafeLink contributors

/// Taxonomie Guardian, versionnée.
///
/// Une catégorie est une **hypothèse à examiner**, jamais un diagnostic ni une
/// preuve. Un même événement peut relever de plusieurs catégories.
/// Aucune catégorie ne porte sur une identité, une orientation sexuelle, une
/// religion, une opinion ou une confidence intime.
library;

import 'models.dart';

const String taxonomyVersion = '1.0.0';

enum GuardianCategory {
  normal('NORMAL'),
  insult('INSULT'),
  harassment('HARASSMENT'),
  bullying('BULLYING'),
  humiliation('HUMILIATION'),
  threat('THREAT'),
  blackmail('BLACKMAIL'),
  manipulation('MANIPULATION'),
  coercion('COERCION'),
  dangerousChallenge('DANGEROUS_CHALLENGE'),
  sexualSolicitation('SEXUAL_SOLICITATION'),
  groomingRisk('GROOMING_RISK'),
  violence('VIOLENCE'),
  selfHarmRisk('SELF_HARM_RISK'),
  seriousDistress('SERIOUS_DISTRESS'),
  otherSeriousRisk('OTHER_SERIOUS_RISK'),
  uncertain('UNCERTAIN');

  final String code;
  const GuardianCategory(this.code);

  static GuardianCategory? fromCode(String c) =>
      values.where((v) => v.code == c || v.name == c).firstOrNull;

  /// Catégories pouvant justifier une aide prioritaire.
  bool get isSerious => const {
        GuardianCategory.threat,
        GuardianCategory.blackmail,
        GuardianCategory.coercion,
        GuardianCategory.dangerousChallenge,
        GuardianCategory.sexualSolicitation,
        GuardianCategory.groomingRisk,
        GuardianCategory.violence,
        GuardianCategory.selfHarmRisk,
        GuardianCategory.seriousDistress,
        GuardianCategory.otherSeriousRisk,
      }.contains(this);
}

/// Catégories d'un signal : étiquettes explicites de la règle si présentes,
/// sinon correspondance avec la catégorie historique (v0.2).
Set<GuardianCategory> labelsOf(RiskSignal s) {
  if (s.labels.isNotEmpty) return s.labels;
  return switch (s.category) {
    RiskCategory.harassment => s.source == 'context:repetition'
        ? {GuardianCategory.harassment, GuardianCategory.bullying}
        : {GuardianCategory.harassment},
    RiskCategory.threat => {GuardianCategory.threat},
    RiskCategory.selfHarm => {GuardianCategory.selfHarmRisk},
    RiskCategory.sexualContent => {GuardianCategory.sexualSolicitation},
    RiskCategory.grooming => {GuardianCategory.groomingRisk},
    RiskCategory.blackmail => {
        GuardianCategory.blackmail,
        GuardianCategory.coercion
      },
    RiskCategory.personalData => {GuardianCategory.otherSeriousRisk},
    RiskCategory.scam => {GuardianCategory.otherSeriousRisk},
  };
}
