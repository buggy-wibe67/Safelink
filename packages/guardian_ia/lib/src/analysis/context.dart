// SPDX-License-Identifier: Apache-2.0
// SPDX-FileCopyrightText: 2026 SafeLink contributors

/// Analyse contextuelle : atténuants (rire, jeu, citation, sujet, hyperbole,
/// négation), aggravants (ciblage, plan, emojis), et contexte de conversation
/// (harcèlement répété vs dispute ponctuelle, accumulation de signaux de
/// manipulation).
library;

import '../models.dart';
import 'lexicon.dart' as lx;
import 'normalizer.dart';
import 'rules.dart';

/// Fenêtre de conversation récente, **en mémoire uniquement**, fournie par
/// le client. Le moteur ne la stocke pas.
class ConversationContext {
  final List<GuardianMessage> recent;

  /// Nombre maximal de messages pris en compte (fenêtre limitée).
  final int window;

  /// Âge maximal d'un message pris en compte (si horodaté).
  final Duration maxAge;

  const ConversationContext({
    this.recent = const [],
    this.window = 20,
    this.maxAge = const Duration(days: 7),
  });

  static const empty = ConversationContext();

  List<GuardianMessage> get windowed =>
      recent.length <= window ? recent : recent.sublist(recent.length - window);
}

class ContextAnalyzer {
  final RuleSet rules;
  final TextNormalizer normalizer;

  const ContextAnalyzer(this.rules, {this.normalizer = const TextNormalizer()});

  /// Applique les modificateurs du message lui-même à chaque signal.
  List<RiskSignal> applyMessageModifiers(
      List<RiskSignal> signals, NormalizedText t, MessageDirection dir) {
    final n = t.normalized;
    final laughing =
        lx.laughter.hasMatch(n) || t.emojis.contains(EmojiMarker.laughter);
    final gaming = lx.gaming.hasMatch(n);
    final reportedSpeech = lx.reported.hasMatch(n);
    // Les guillemets n'atténuent un signal que si le passage à risque est
    // réellement cité : sinon, ajouter des guillemets suffirait à contourner.
    final outsideQuotes = t.hasQuotes
        ? {
            for (final s in rules.evaluate(
                normalizer.normalize(_stripQuoted(t.original)), dir))
              s.category
          }
        : const <RiskCategory>{};
    final topic = lx.topic.hasMatch(n);
    final hyperbole = lx.hyperbole.hasMatch(n);
    final negated = lx.negation.hasMatch(n);
    final plan = lx.planMarkers.hasMatch(n);
    final targeted = lx.secondPerson.hasMatch(n);
    final weapon = t.emojis.contains(EmojiMarker.weapon);

    return [
      for (final s in signals)
        _modify(s,
            laughing: laughing,
            gaming: gaming,
            reported: reportedSpeech ||
                (t.hasQuotes && !outsideQuotes.contains(s.category)),
            topic: topic,
            hyperbole: hyperbole,
            negated: negated,
            plan: plan,
            targeted: targeted,
            weapon: weapon),
    ];
  }

  static final _quoted = RegExp(r'«[^»]*»|“[^”]*”|"[^"]*"');
  static String _stripQuoted(String s) => s.replaceAll(_quoted, ' ');

  RiskSignal _modify(
    RiskSignal s, {
    required bool laughing,
    required bool gaming,
    required bool reported,
    required bool topic,
    required bool hyperbole,
    required bool negated,
    required bool plan,
    required bool targeted,
    required bool weapon,
  }) {
    final mods = <Modifier>[...s.modifiers];
    var conf = s.confidence;
    var sev = s.severity;
    void apply(Modifier m) {
      mods.add(m);
      conf *= m.factor;
    }

    final c = s.category;
    final violent = c == RiskCategory.threat || c == RiskCategory.harassment;
    if (laughing && violent) {
      apply(const Modifier('rire', 0.6, 'Marqueurs d\'humour'));
    }
    if (laughing && c == RiskCategory.selfHarm) {
      // L'humour noir ne suffit pas à écarter une détresse.
      apply(const Modifier('rire', 0.8, 'Marqueurs d\'humour'));
    }
    if (gaming && violent) {
      apply(const Modifier('jeu', 0.45, 'Contexte de jeu ou de sport'));
    }
    if (reported) {
      apply(const Modifier('citation', 0.5, 'Discours rapporté ou fiction'));
    }
    if (topic && c != RiskCategory.personalData) {
      apply(const Modifier('sujet', 0.4, 'Discussion d\'un sujet'));
    }
    if (hyperbole && (c == RiskCategory.selfHarm || c == RiskCategory.threat)) {
      apply(const Modifier('hyperbole', 0.15, 'Expression figurée'));
    }
    if (negated && c == RiskCategory.selfHarm) {
      apply(const Modifier('negation', 0.2, 'Intention niée'));
    }
    if (plan &&
        (c == RiskCategory.selfHarm || c == RiskCategory.threat) &&
        !negated &&
        !hyperbole) {
      apply(const Modifier('plan', 1.2, 'Marqueur de plan ou de moment'));
      sev = sev.bump();
    }
    if (weapon && c == RiskCategory.threat) {
      apply(const Modifier('arme', 1.15, 'Emoji d\'arme'));
    }
    if (c == RiskCategory.harassment &&
        !targeted &&
        !s.source.contains('dehumanizing')) {
      apply(const Modifier('non_cible', 0.7, 'Pas de destinataire explicite'));
    }
    return s.copyWith(confidence: conf, severity: sev, modifiers: mods);
  }

  /// Signaux issus du contexte de conversation (compatibilité v0.2).
  List<RiskSignal> conversationSignals(GuardianMessage current,
          List<RiskSignal> currentSignals, ConversationContext ctx) =>
      assess(current, currentSignals, ctx).signals;

  /// Évalue le contexte local et temporaire. Rien n'est conservé.
  ContextAssessment assess(GuardianMessage current,
      List<RiskSignal> currentSignals, ConversationContext ctx) {
    final now = current.timestamp;
    final history = [
      ...ctx.windowed.where((m) =>
          now == null ||
          m.timestamp == null ||
          now.difference(m.timestamp!) <= ctx.maxAge),
      current,
    ];
    final participants = {for (final m in history) m.senderKey ?? '?'};
    if (history.length < 2) {
      return ContextAssessment(
          messagesConsidered: history.length,
          participants: participants.length);
    }

    final hostileIncomingBySender = <String, int>{};
    final hostileTimes = <DateTime>[];
    final hostileSeverities = <int>[];
    var hostileOutgoing = 0;
    var laughingMessages = 0;
    var refusals = 0;
    var deescalations = 0;
    final groomingCuesBySender = <String, Set<String>>{};

    for (var idx = 0; idx < history.length; idx++) {
      final m = history[idx];
      final t = normalizer.normalize(m.text);
      final sigs = identical(m, current)
          ? currentSignals
          : applyMessageModifiers(
              rules.evaluate(t, m.direction), t, m.direction);
      final n = t.normalized;
      if (lx.laughter.hasMatch(n) || t.emojis.contains(EmojiMarker.laughter)) {
        laughingMessages++;
      }
      if (m.direction == MessageDirection.outgoing && lx.refusal.hasMatch(n)) {
        refusals++;
      }
      if (lx.deescalation.hasMatch(n) &&
          m.direction == MessageDirection.incoming &&
          idx >= history.length - 4) {
        deescalations++;
      }
      final hostileSigs = sigs.where((s) =>
          (s.category == RiskCategory.harassment ||
              s.category == RiskCategory.threat) &&
          s.confidence >= 0.3);
      if (hostileSigs.isNotEmpty) {
        if (m.direction == MessageDirection.incoming) {
          final k = m.senderKey ?? '?';
          hostileIncomingBySender[k] = (hostileIncomingBySender[k] ?? 0) + 1;
          if (m.timestamp != null) hostileTimes.add(m.timestamp!);
          hostileSeverities.add(hostileSigs
              .map((s) => s.severity.index)
              .reduce((a, b) => a > b ? a : b));
        } else {
          hostileOutgoing++;
        }
      }
      if (m.direction == MessageDirection.incoming) {
        for (final s
            in sigs.where((s) => s.category == RiskCategory.grooming)) {
          groomingCuesBySender
              .putIfAbsent(m.senderKey ?? '?', () => {})
              .add(s.source);
        }
      }
    }

    final totalHostile =
        hostileIncomingBySender.values.fold<int>(0, (a, b) => a + b);
    final senders = hostileIncomingBySender.length;
    final span = hostileTimes.length >= 2
        ? hostileTimes
            .reduce((a, b) => a.isAfter(b) ? a : b)
            .difference(hostileTimes.reduce((a, b) => a.isBefore(b) ? a : b))
        : Duration.zero;
    final escalating = hostileSeverities.length >= 3 &&
        hostileSeverities.last > hostileSeverities.first;
    final reciprocal =
        totalHostile > 0 && hostileOutgoing >= totalHostile * 0.6;
    final banter = laughingMessages >= history.length * 0.5;

    final out = <RiskSignal>[];
    final currentIsHostileIncoming =
        current.direction == MessageDirection.incoming &&
            currentSignals.any((s) =>
                s.category == RiskCategory.harassment ||
                s.category == RiskCategory.threat);

    if (currentIsHostileIncoming && totalHostile >= 3) {
      final mods = <Modifier>[
        if (reciprocal)
          const Modifier('reciproque', 0.55, 'Dispute réciproque'),
        if (banter)
          const Modifier('taquinerie', 0.6, 'Échange sur le ton de l\'humour'),
        if (deescalations > 0)
          const Modifier('apaisement', 0.6, 'Tentative d\'apaisement récente'),
        if (refusals > 0 && !reciprocal)
          const Modifier(
              'refus', 1.1, 'La personne visée a demandé d\'arrêter'),
        if (span >= const Duration(days: 1))
          const Modifier('duree', 1.1, 'Situation qui dure'),
        if (escalating) const Modifier('escalade', 1.1, 'Gravité croissante'),
      ];
      var conf = senders >= 2 ? 0.9 : 0.8;
      for (final m in mods) {
        conf *= m.factor;
      }
      out.add(RiskSignal(
        category: RiskCategory.harassment,
        severity: senders >= 2 ? Severity.critical : Severity.high,
        confidence: conf.clamp(0.0, 1.0),
        source: 'context:repetition',
        reason: senders >= 2
            ? 'Hostilité répétée de plusieurs personnes'
            : 'Hostilité répétée de la même personne',
        modifiers: mods,
      ));
    }

    var groomingPattern = false;
    for (final e in groomingCuesBySender.entries) {
      if (e.value.length >= 2 &&
          current.direction == MessageDirection.incoming &&
          (current.senderKey ?? '?') == e.key) {
        groomingPattern = true;
        out.add(const RiskSignal(
          category: RiskCategory.grooming,
          severity: Severity.critical,
          confidence: 0.9,
          source: 'context:grooming_pattern',
          reason: 'Plusieurs indices de manipulation du même interlocuteur',
        ));
      }
    }
    return ContextAssessment(
      messagesConsidered: history.length,
      participants: participants.length,
      hostileIncoming: totalHostile,
      hostileSenders: senders,
      hostileOutgoing: hostileOutgoing,
      span: span,
      targetRefusals: refusals,
      deescalations: deescalations,
      escalating: escalating,
      reciprocal: reciprocal,
      banter: banter,
      groomingPattern: groomingPattern,
      signals: out,
    );
  }
}

/// Résumé du contexte, éphémère : aucun texte, aucun identifiant.
class ContextAssessment {
  final int messagesConsidered;
  final int participants;
  final int hostileIncoming;
  final int hostileSenders;
  final int hostileOutgoing;
  final Duration span;
  final int targetRefusals;
  final int deescalations;
  final bool escalating;
  final bool reciprocal;
  final bool banter;
  final bool groomingPattern;
  final List<RiskSignal> signals;

  const ContextAssessment({
    this.messagesConsidered = 1,
    this.participants = 1,
    this.hostileIncoming = 0,
    this.hostileSenders = 0,
    this.hostileOutgoing = 0,
    this.span = Duration.zero,
    this.targetRefusals = 0,
    this.deescalations = 0,
    this.escalating = false,
    this.reciprocal = false,
    this.banter = false,
    this.groomingPattern = false,
    this.signals = const [],
  });

  static const none = ContextAssessment();

  bool get repeated => hostileIncoming >= 3;

  /// Indicateurs contradictoires : humour ou réciprocité face à de l'hostilité.
  bool get ambiguous => hostileIncoming > 0 && (banter || reciprocal);

  Map<String, Object?> toJson() => {
        'messagesConsidered': messagesConsidered,
        'participants': participants,
        'hostileIncoming': hostileIncoming,
        'hostileSenders': hostileSenders,
        'hostileOutgoing': hostileOutgoing,
        'spanMinutes': span.inMinutes,
        'targetRefusals': targetRefusals,
        'deescalations': deescalations,
        'escalating': escalating,
        'reciprocal': reciprocal,
        'banter': banter,
        'groomingPattern': groomingPattern,
      };
}
