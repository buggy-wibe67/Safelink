/// Jeu de règles par défaut (français), volontairement réduit.
///
/// Ce n'est PAS une liste exhaustive : c'est une base de démonstration et de
/// test. Le jeu de production doit être construit et évalué avec des
/// spécialistes (protection de l'enfance, modération), versionné et testé
/// sur un corpus annoté pour mesurer faux positifs / faux négatifs.
library;

import 'models.dart';
import 'rules.dart';

List<Rule> defaultFrenchRules() => [
      TermRule(
        id: 'fr.self_harm',
        category: RiskCategory.selfHarm,
        severity: Severity.critical,
        terms: [
          'suicide',
          'me suicider',
          'me tuer',
          'en finir',
          'me faire du mal',
          'me scarifier',
          'envie de mourir',
          'plus envie de vivre',
        ],
        confidence: 0.8,
      ),
      TermRule(
        id: 'fr.threat',
        category: RiskCategory.threat,
        severity: Severity.high,
        terms: [
          'je vais te tuer',
          'je vais te frapper',
          'je sais ou tu habites',
          'tu vas le regretter',
          'je vais te retrouver',
        ],
      ),
      TermRule(
        id: 'fr.harassment',
        category: RiskCategory.harassment,
        severity: Severity.medium,
        terms: [
          'connard',
          'connasse',
          'salope',
          'pute',
          'grosse merde',
          'personne ne t aime',
          'tout le monde te deteste',
          'va crever',
        ],
        confidence: 0.6,
      ),
      TermRule(
        id: 'fr.grooming',
        category: RiskCategory.grooming,
        severity: Severity.high,
        terms: [
          'c est notre secret',
          'ne le dis pas a tes parents',
          'ne dis rien a tes parents',
          'efface nos messages',
          'envoie moi une photo de toi',
          'tu es seul chez toi',
          'tu es seule chez toi',
          'on se voit sans tes parents',
        ],
        directions: {MessageDirection.incoming},
        confidence: 0.75,
      ),
      TermRule(
        id: 'fr.scam',
        category: RiskCategory.scam,
        severity: Severity.medium,
        terms: [
          'code de verification',
          'carte bancaire',
          'cartes cadeaux',
          'carte cadeau',
          'tu as gagne',
          'clique sur ce lien',
        ],
        directions: {MessageDirection.incoming},
        confidence: 0.5,
      ),
      PatternRule(
        id: 'data.phone_fr',
        category: RiskCategory.personalData,
        severity: Severity.medium,
        pattern: RegExp(r'(?:\+33|0033|\b0)\s?[1-9](?:[\s.\-]?\d{2}){4}\b'),
        reason: 'Numéro de téléphone détecté',
        directions: {MessageDirection.outgoing},
      ),
      PatternRule(
        id: 'data.email',
        category: RiskCategory.personalData,
        severity: Severity.low,
        pattern: RegExp(r'[a-z0-9._%+\-]+@[a-z0-9.\-]+\.[a-z]{2,}'),
        reason: 'Adresse e-mail détectée',
        directions: {MessageDirection.outgoing},
      ),
      PatternRule(
        id: 'data.iban',
        category: RiskCategory.personalData,
        severity: Severity.high,
        pattern: RegExp(r'\b[a-z]{2}\d{2}(?:\s?[a-z0-9]{4}){3,7}'),
        reason: 'IBAN détecté',
        directions: {MessageDirection.outgoing},
      ),
      PatternRule(
        id: 'data.address_fr',
        category: RiskCategory.personalData,
        severity: Severity.medium,
        pattern: RegExp(
            r'\b\d{1,4}\s?(?:bis|ter)?\s(?:rue|avenue|av|boulevard|bd|chemin|allee|allée|impasse|place)\s'),
        reason: 'Adresse postale détectée',
        directions: {MessageDirection.outgoing},
      ),
    ];
