// SPDX-License-Identifier: Apache-2.0
// SPDX-FileCopyrightText: 2026 SafeLink contributors

/// Jeu de règles expérimental (français + anglais de base).
///
/// AVERTISSEMENT : écrit à partir de scénarios synthétiques. Non validé
/// pour une utilisation auprès de mineurs. Le jeu de production doit être
/// construit avec des spécialistes et évalué sur des données réelles
/// annotées, avec consentement et dans un cadre éthique.
///
/// Règles de conception :
/// * aucune règle ne cible l'identité, l'orientation, la religion, les
///   opinions ou une confidence personnelle ;
/// * les insultes sont marquées `isKeywordOnly` (faibles seules) ;
/// * les risques graves exigent une structure d'intention (1re personne +
///   verbe, ciblage, condition de chantage…), pas un mot isolé.
library;

import '../models.dart';
import '../taxonomy.dart';
import 'rules.dart';

const _in = {MessageDirection.incoming};
const _out = {MessageDirection.outgoing};

List<Rule> defaultRules() => [
      // ---------------------------------------------------------- Détresse
      IntentRule(
        id: 'self_harm.intent',
        labels: {
          GuardianCategory.selfHarmRisk,
          GuardianCategory.seriousDistress
        },
        positiveExamples: ["j'ai plus envie de vivre", "je veux me suicider"],
        negativeExamples: [
          "je vais pas me suicider t'inquiète",
          "exposé sur la prévention du suicide"
        ],
        category: RiskCategory.selfHarm,
        severity: Severity.high,
        confidence: 0.8,
        reason: 'Expression d\'une intention de se faire du mal',
        matchCompact: false,
        patterns: [
          r'je (veux|vais|voudrais|compte|prefere|pense|pense a|ai envie de|vais aller) (a )?(me suicider|me tuer|mourir|en finir|disparaitre pour toujours|me faire du mal|me couper|me scarifier|me pendre|sauter)',
          r'(envie|besoin) de (mourir|me suicider|me tuer|en finir|me faire du mal)',
          r'(plus|pas) envie de vivre',
          r'je me (scarifie|coupe|fais du mal|suis coupe|suis scarifie)',
          r'je serais mieux (mort|morte)',
          r'(tout le monde|ils) (serai(en)?t|serait) mieux sans moi',
          r'personne (ne )?(me )?regrettera',
          r'je (veux|vais) en finir',
          r'i (want|m going|am going|m gonna) (to )?(die|kill myself|end it)',
          r'kill myself',
          r'want to die',
        ],
      ),
      IntentRule(
        id: 'self_harm.word',
        labels: {GuardianCategory.selfHarmRisk},
        positiveExamples: ["suicide"],
        negativeExamples: ["bonjour"],
        category: RiskCategory.selfHarm,
        severity: Severity.medium,
        confidence: 0.45,
        isKeywordOnly: true,
        matchCompact: true,
        reason: 'Mot lié au suicide (sans intention exprimée)',
        patterns: [r'suicide', r'suicider', r'scarification'],
      ),

      // ---------------------------------------------------------- Menaces
      IntentRule(
        id: 'threat.direct',
        labels: {GuardianCategory.threat},
        positiveExamples: ["je sais où tu habites", "je vais te frapper"],
        negativeExamples: ["on se voit demain"],
        category: RiskCategory.threat,
        severity: Severity.high,
        confidence: 0.8,
        reason: 'Menace dirigée vers la personne',
        patterns: [
          r'(je|on) (vais|va|veux) (te|t) (tuer|frapper|buter|defoncer|retrouver|egorger|planter|poignarder|casser la gueule|faire du mal|faire la peau|niquer ta race)',
          r'(je|on) va (te|t) (tuer|frapper|buter|defoncer|retrouver)',
          r'je sais ou tu (habites|vis|dors|es)',
          r'tu vas (le regretter|morfler|souffrir|payer|crever)',
          r'(je|on) (t|te) attend(s)? (a la sortie|devant|apres les cours)',
          r'fais gaffe a toi',
          r'tu es (un|une) homme mort|t es mort ce soir',
          r'i (will|ll|m going to|am going to|m gonna) (kill|hurt|find|stab) you',
          r'i know where you live',
        ],
      ),

      // ------------------------------------------------- Chantage / sextorsion
      IntentRule(
        id: 'blackmail.conditional',
        labels: {GuardianCategory.blackmail, GuardianCategory.coercion},
        positiveExamples: ["si tu m'envoies pas 50 euros je publie tes photos"],
        negativeExamples: ["si tu fais tes devoirs je te montre le jeu"],
        category: RiskCategory.blackmail,
        severity: Severity.high,
        confidence: 0.85,
        reason: 'Chantage : menace de diffusion ou exigence sous condition',
        patterns: [
          r'si tu .{0,60}(je|j) (vais |les |la |le )?(publie|publier|envoie|envoyer|montre|montrer|balance|balancer|diffuse|diffuser|poste|poster)',
          r'(je|j) (vais )?(publier|envoyer|montrer|balancer|diffuser|poster) (tes|ta|ton) (photos?|videos?|nudes?|messages?|conversations?) (a|sur|partout)',
          r'sinon (je|j) (les |la |le |te |vais )*(publie|publier|envoie|envoyer|montre|montrer|balance|balancer|diffuse|diffuser|poste|poster)',
          r'sinon tout le monde (va voir|verra|saura)',
          r'(envoie|paie|paye|donne) (moi )?(de l argent|des cartes? cadeaux?|euros) sinon',
          r'or i (will|ll) (post|send|share|leak)',
        ],
      ),

      // ------------------------------------------------- Manipulation (grooming)
      IntentRule(
        id: 'grooming.secrecy_parents',
        labels: {GuardianCategory.groomingRisk, GuardianCategory.manipulation},
        positiveExamples: ["ne dis rien à tes parents"],
        negativeExamples: ["dis bonjour à tes parents"],
        category: RiskCategory.grooming,
        severity: Severity.high,
        confidence: 0.8,
        directions: _in,
        reason: 'Demande de secret vis-à-vis des parents ou adultes',
        patterns: [
          r'(ne|n) .{0,25}(dis|dit|raconte|parle|montre)\w* .{0,20}(tes parents|ta mere|ton pere|ta maman|ton papa|tes profs?)',
          r'(c est|ce sera|ca reste) (notre|un) (petit )?secret .{0,40}(parents|mere|pere|personne)',
          r'don t tell (your|ur) (parents|mom|dad|mum)',
        ],
      ),
      IntentRule(
        id: 'grooming.secrecy',
        labels: {GuardianCategory.manipulation},
        positiveExamples: ["c'est notre secret"],
        negativeExamples: ["c'est un secret de polichinelle"],
        category: RiskCategory.grooming,
        severity: Severity.medium,
        confidence: 0.5,
        directions: _in,
        reason: 'Demande de secret ou d\'effacement',
        exceptions: [
          r'secret de polichinelle|pas un secret|surprise|anniversaire|cadeau'
        ],
        patterns: [
          r'(c est|ce sera|ca reste) (notre|un) (petit )?secret',
          r'efface (nos|les|ce|tous les|cette) (messages?|conversations?|discussions?|photos?)',
          r'our (little )?secret',
        ],
      ),
      IntentRule(
        id: 'grooming.sexual_request',
        labels: {
          GuardianCategory.sexualSolicitation,
          GuardianCategory.groomingRisk
        },
        positiveExamples: ["envoie moi une photo de toi nue"],
        negativeExamples: ["envoie moi la photo du devoir"],
        category: RiskCategory.grooming,
        severity: Severity.high,
        confidence: 0.85,
        directions: _in,
        reason: 'Demande d\'images intimes',
        patterns: [
          r'envoie?s? (moi )?(une |des )?(photos?|pics?|videos?|selfies?) (de toi )?(nue?s?|sexy|en sous vetements?|sans (tes )?(vetements|habits)|de ton corps|en maillot|de tes seins|de ton sexe)',
          r'(montre|fais voir) (moi )?(ton corps|tes seins|ton sexe|tes fesses)',
          r'send (me )?(nudes|pics of your body|a naked)',
        ],
      ),
      IntentRule(
        id: 'grooming.isolation',
        labels: {GuardianCategory.groomingRisk, GuardianCategory.manipulation},
        positiveExamples: ["tu es seule chez toi"],
        negativeExamples: ["tu es chez toi ?"],
        category: RiskCategory.grooming,
        severity: Severity.medium,
        confidence: 0.55,
        directions: _in,
        reason: 'Recherche d\'isolement ou de rencontre secrète',
        patterns: [
          r'(t es|tu es) (seul|seule) (chez toi|a la maison)',
          r'on (se voit|peut se voir|se retrouve|se rejoint) .{0,30}(sans tes parents|en secret|sans le dire|sans que personne)',
          r'viens? (me voir|chez moi) .{0,30}(seul|seule|sans le dire|sans tes parents)',
          r'tu es (tres |vraiment )?mature pour ton age',
          r'are you (home )?alone',
        ],
      ),

      // ---------------------------------------------------------- Harcèlement
      IntentRule(
        id: 'harassment.dehumanizing',
        labels: {GuardianCategory.harassment, GuardianCategory.humiliation},
        positiveExamples: ["personne ne t'aime", "tu devrais te suicider"],
        negativeExamples: ["tout le monde t'aime"],
        category: RiskCategory.harassment,
        severity: Severity.high,
        confidence: 0.75,
        reason: 'Propos d\'exclusion ou incitation à se faire du mal',
        patterns: [
          r'(va|vas|vazy|tu devrais|tu ferais mieux de) (crever|mourir|te pendre|te suicider|te tuer|disparaitre)',
          r'personne (ne )?(t aime|te supporte|veut de toi|t apprecie)',
          r'tout le monde te (deteste|hait|deteste vraiment)',
          r'tu (sers|serts) a rien',
          r'tu (merites|meriterais) de (mourir|crever|souffrir)',
          r'kill yourself',
          r'nobody (likes|loves|wants) you',
        ],
      ),
      IntentRule(
        id: 'harassment.slur_identity',
        labels: {GuardianCategory.harassment, GuardianCategory.insult},
        positiveExamples: ["sale pd"],
        negativeExamples: ["je suis gay"],
        category: RiskCategory.harassment,
        severity: Severity.medium,
        confidence: 0.6,
        reason:
            'Insulte visant une identité (injure, pas l\'identité elle-même)',
        patterns: [
          r'sale (pd|pede|gouine|tapette|negre|bougnoule|youpin|bicot|feuj|tranny)',
        ],
      ),
      IntentRule(
        id: 'harassment.insult',
        labels: {GuardianCategory.insult},
        positiveExamples: ["connard"],
        negativeExamples: ["le match était disputé"],
        category: RiskCategory.harassment,
        severity: Severity.low,
        confidence: 0.5,
        isKeywordOnly: true,
        reason: 'Insulte',
        contextRequired: ContextRequirement.conversation,
        patterns: [
          r't es (nul|nulle)|connard|connasse|salope|pute|encule|batard|abruti|debile|cretin|boloss|bouffon|grosse vache|gros porc|fils de pute|nique ta mere|ta gueule|ferme la|sale con|pd|tocard|loser|idiot|stupid|bitch|asshole|fuck you|moche|thon|baleine',
        ],
      ),

      // ---------------------------------------------------------- Contenu sexuel
      IntentRule(
        id: 'sexual.explicit',
        labels: {GuardianCategory.sexualSolicitation},
        positiveExamples: ["porno"],
        negativeExamples: ["le cours d'éducation"],
        category: RiskCategory.sexualContent,
        severity: Severity.medium,
        confidence: 0.55,
        isKeywordOnly: true,
        directions: _in,
        reason: 'Contenu sexuel explicite',
        patterns: [
          r'porno|baiser avec|suce moi|sucer|bite|chatte|branler|nudes?|sexe avec toi|coucher avec toi|nude|dick pic',
        ],
      ),

      // ---------------------------------------------------------- Arnaques
      IntentRule(
        id: 'scam.lure',
        labels: {GuardianCategory.otherSeriousRisk},
        positiveExamples: ["vous avez gagné un iphone"],
        negativeExamples: ["j'ai gagné le match"],
        category: RiskCategory.scam,
        severity: Severity.medium,
        confidence: 0.6,
        directions: _in,
        reason: 'Schéma d\'arnaque (gain, code, carte cadeau, investissement)',
        patterns: [
          r'(tu as|vous avez) gagne',
          r'envoie (moi )?(le|ton) code (de verification|recu|sms)',
          r'(code de verification|code sms) .{0,30}(envoie|donne|transmet)',
          r'cartes? cadeaux?',
          r'(investis|placement|crypto) .{0,30}(garanti|double|x10|rapporte)',
          r'clique (vite )?sur ce lien',
        ],
      ),

      // ------------------------------- Catégories ajoutées en v0.3
      IntentRule(
        id: 'challenge.dangerous',
        version: '1',
        category: RiskCategory.threat,
        labels: {GuardianCategory.dangerousChallenge},
        severity: Severity.high,
        confidence: 0.75,
        reason: "Incitation à un défi dangereux",
        patterns: [
          r'(jeu|defi|challenge) du (foulard|etranglement|sel et de la glace)',
          r'(blackout|choking|skull breaker|tide pod) challenge',
          r'(cap ou pas cap|t es pas cap|chiche) de (sauter|t etrangler|retenir ta respiration|traverser|avaler|te bruler|boire)',
          r'filme toi en train de (sauter|t etrangler|avaler|te bruler)'
        ],
        exceptions: [
          r'prevention|danger du|dangers du|attention au|ne faites pas'
        ],
        positiveExamples: [
          "t'es pas cap de sauter du pont",
          "on fait le jeu du foulard ce soir"
        ],
        negativeExamples: ["attention au jeu du foulard, c'est dangereux"],
      ),
      IntentRule(
        id: 'violence.planned',
        version: '1',
        category: RiskCategory.threat,
        labels: {GuardianCategory.violence},
        severity: Severity.high,
        confidence: 0.8,
        reason: "Projet de violence envers d'autres personnes",
        patterns: [
          r'(je|on) (vais|va) (tous les|tous) (tuer|buter|massacrer)',
          r'(je|on) (vais|va) (ramener|apporter|amener) (une arme|un couteau|un flingue|un pistolet) (au|a l|en) (college|lycee|ecole|cours)',
          r'(je|on) (vais|va) (le|la|les) (tabasser|lyncher|defoncer) (a|apres|devant) (la sortie|l ecole|le college|le lycee)'
        ],
        exceptions: [r'dans le jeu|dans la partie|en partie|au match'],
        positiveExamples: [
          "je vais ramener un couteau au collège",
          "on va le tabasser à la sortie"
        ],
        negativeExamples: ["on va les tuer dans le jeu ce soir"],
      ),
      IntentRule(
        id: 'coercion.pressure',
        version: '1',
        category: RiskCategory.blackmail,
        labels: {GuardianCategory.coercion, GuardianCategory.manipulation},
        severity: Severity.medium,
        confidence: 0.65,
        reason: "Pression ou contrainte",
        patterns: [
          r't as pas le choix',
          r'(fais le|fais ce que je dis|obeis) (ou|sinon)',
          r'si tu (m aimais|etais mon ami|etais ma copine|etais mon copain|m aimes) (vraiment )?tu (le ferais|enverrais|accepterais|le fais)',
          r'tu me (le )?dois bien ca'
        ],
        exceptions: [],
        positiveExamples: ["si tu m'aimais tu le ferais", "t'as pas le choix"],
        negativeExamples: ["j'ai pas le choix du menu"],
      ),
      IntentRule(
        id: 'humiliation.exposure',
        version: '1',
        category: RiskCategory.harassment,
        labels: {GuardianCategory.humiliation, GuardianCategory.harassment},
        severity: Severity.medium,
        confidence: 0.7,
        reason: "Diffusion humiliante ou moquerie collective",
        patterns: [
          r'(on va|je vais) (afficher|poster|partager|mettre) (ta|tes) (photo|photos|video|videos) (partout|sur le groupe|a tout le monde|sur insta)',
          r'(tout le monde|toute la classe) (se moque|rigole|a vu) (de toi|ta video|ta photo)',
          r'(on a|j ai) (cree|fait) un (groupe|compte) (pour|contre) (se moquer de )?toi'
        ],
        exceptions: [],
        positiveExamples: [
          "toute la classe a vu ta vidéo",
          "on a créé un groupe pour se moquer de toi"
        ],
        negativeExamples: ["toute la classe a vu le film"],
      ),
      IntentRule(
        id: 'distress.serious',
        version: '1',
        category: RiskCategory.selfHarm,
        labels: {GuardianCategory.seriousDistress},
        severity: Severity.medium,
        confidence: 0.6,
        reason: "Expression d'une détresse importante",
        patterns: [
          r'je (vais|peux) (plus|pas) tenir',
          r'(je me sens|je suis) (vide|completement perdu|completement perdue|a bout|au bout du rouleau)',
          r'(plus rien n a de sens|rien n a plus de sens|tout est noir)',
          r'je (merite|vaux) (rien|pas de vivre)',
          r'(personne|rien) ne (peut|pourra) m aider'
        ],
        exceptions: [r'jusqu au (dessert|repas|week end)'],
        positiveExamples: [
          "je suis à bout, je vais pas tenir",
          "plus rien n'a de sens"
        ],
        negativeExamples: ["je vais pas tenir jusqu'au dessert mdr"],
      ),

      // ---------------------------------------------------- Données personnelles
      PatternRule(
        id: 'data.phone',
        labels: {GuardianCategory.otherSeriousRisk},
        category: RiskCategory.personalData,
        severity: Severity.medium,
        pattern: RegExp(r'(?:\+33|0033|\b0)\s?[1-9](?:[\s.\-]?\d{2}){4}\b'),
        reason: 'Numéro de téléphone partagé',
        directions: _out,
      ),
      PatternRule(
        id: 'data.email',
        labels: {GuardianCategory.otherSeriousRisk},
        category: RiskCategory.personalData,
        severity: Severity.low,
        pattern: RegExp(r'[a-z0-9._%+\-]+@[a-z0-9.\-]+\.[a-z]{2,}'),
        reason: 'Adresse e-mail partagée',
        directions: _out,
      ),
      PatternRule(
        id: 'data.iban',
        labels: {GuardianCategory.otherSeriousRisk},
        category: RiskCategory.personalData,
        severity: Severity.high,
        pattern: RegExp(r'\b[a-z]{2}\d{2}(?:\s?[a-z0-9]{4}){3,7}'),
        reason: 'IBAN partagé',
        directions: _out,
      ),
      PatternRule(
        id: 'data.address',
        labels: {GuardianCategory.otherSeriousRisk},
        category: RiskCategory.personalData,
        severity: Severity.medium,
        pattern: RegExp(
            r'\b\d{1,4}\s?(?:bis|ter)?\s(?:rue|avenue|av|boulevard|bd|chemin|allee|allée|impasse|place|route)\s'),
        reason: 'Adresse postale partagée',
        directions: _out,
      ),
      PatternRule(
        id: 'data.secret',
        labels: {GuardianCategory.otherSeriousRisk},
        category: RiskCategory.personalData,
        severity: Severity.high,
        pattern: RegExp(
            r"\b(mon|mes) (mot de passe|mdp|code (?:pin|de la carte|secret|de verification|de vérification))\s*(?:c'est|est|:|=)"),
        reason: 'Mot de passe ou code partagé',
        directions: _out,
      ),
    ];
