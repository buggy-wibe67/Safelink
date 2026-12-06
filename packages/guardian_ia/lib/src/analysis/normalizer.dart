// SPDX-License-Identifier: Apache-2.0
// SPDX-FileCopyrightText: 2026 SafeLink contributors

/// Normalisation du texte avant analyse : rend les règles robustes aux
/// contournements (casse, accents, leetspeak, répétitions, invisibles, pleine
/// chasse, lettres espacées, abréviations, emojis).
library;

/// Marqueurs extraits des emojis.
enum EmojiMarker { laughter, weapon, sexual, secrecy, sadness, skull }

class NormalizedText {
  final String original;

  /// Minuscules, sans accents, leetspeak décodé, répétitions réduites,
  /// abréviations développées, uniquement lettres a-z et espaces simples.
  final String normalized;

  /// [normalized] sans espaces (détecte « s.u.i.c.i.d.e »).
  final String compact;

  /// Minuscules, invisibles retirés, chiffres et ponctuation conservés
  /// (données personnelles).
  final String forData;

  final Set<EmojiMarker> emojis;

  /// Le texte contient des guillemets (discours rapporté possible).
  final bool hasQuotes;

  const NormalizedText({
    required this.original,
    required this.normalized,
    required this.compact,
    required this.forData,
    required this.emojis,
    required this.hasQuotes,
  });

  /// Forme encadrée d'espaces pour des recherches par mots entiers.
  String get padded => ' $normalized ';

  List<String> get words =>
      normalized.split(' ').where((w) => w.isNotEmpty).toList();
}

class TextNormalizer {
  const TextNormalizer();

  static const _invisible = {
    0x200B, 0x200C, 0x200D, 0x2060, 0xFEFF, 0x00AD, 0x180E, 0xFE0F, //
  };

  static const _diacritics = {
    'à': 'a',
    'á': 'a',
    'â': 'a',
    'ã': 'a',
    'ä': 'a',
    'å': 'a',
    'æ': 'ae',
    'ç': 'c',
    'è': 'e',
    'é': 'e',
    'ê': 'e',
    'ë': 'e',
    'ì': 'i',
    'í': 'i',
    'î': 'i',
    'ï': 'i',
    'ñ': 'n',
    'ò': 'o',
    'ó': 'o',
    'ô': 'o',
    'õ': 'o',
    'ö': 'o',
    'ø': 'o',
    'œ': 'oe',
    'ù': 'u',
    'ú': 'u',
    'û': 'u',
    'ü': 'u',
    'ý': 'y',
    'ÿ': 'y',
    'ß': 'ss',
  };

  static const _leet = {
    '0': 'o',
    '1': 'i',
    '3': 'e',
    '4': 'a',
    '5': 's',
    '7': 't',
    '8': 'b',
    '@': 'a',
    r'$': 's',
    '€': 'e',
    '|': 'i',
  };

  /// Abréviations et argot (FR/EN) développés mot à mot.
  static const slang = {
    'jvais': 'je vais',
    'jvai': 'je vais',
    'jte': 'je te',
    'jt': 'je te',
    'jsuis': 'je suis',
    'chui': 'je suis',
    'jsui': 'je suis',
    'jsp': 'je sais pas',
    'tkt': 't inquiete',
    'tg': 'ta gueule',
    'ntm': 'nique ta mere',
    'fdp': 'fils de pute',
    'pk': 'pourquoi',
    'pq': 'pourquoi',
    'bcp': 'beaucoup',
    'stp': 's il te plait',
    'mtn': 'maintenant',
    'auj': 'aujourd hui',
    'jpp': 'j en peux plus',
    'j': 'je',
    'jveux': 'je veux',
    'jsais': 'je sais',
    'kys': 'kill yourself',
    'kms': 'kill myself',
    'ur': 'your',
    'im': 'i m',
    'ima': 'i m gonna',
    'imma': 'i m gonna',
    'pls': 'please',
    'plz': 'please',
    'dont': 'don t',
    'wanna': 'want to',
    'gonna': 'going to',
    'unalive': 'kill',
    'mdrr': 'mdr',
    'ptdrr': 'ptdr',
  };

  static const _laughEmoji = {
    0x1F602,
    0x1F923,
    0x1F639,
    0x1F606,
    0x1F605,
    0x1F61C,
    0x1F61D,
    0x1F92A
  };
  static const _weaponEmoji = {0x1F52A, 0x1F52B, 0x1F4A3, 0x1FA78, 0x1FA93};
  static const _sexualEmoji = {0x1F346, 0x1F351, 0x1F4A6, 0x1F445};
  static const _secretEmoji = {0x1F92B, 0x1F910};
  static const _sadEmoji = {0x1F62D, 0x1F622, 0x1F614, 0x1F494, 0x1F97A};
  static const _skullEmoji = {0x1F480, 0x2620};

  NormalizedText normalize(String input) {
    final base = StringBuffer();
    final emojis = <EmojiMarker>{};
    for (final rune in input.runes) {
      if (_invisible.contains(rune)) continue;
      if (_laughEmoji.contains(rune)) emojis.add(EmojiMarker.laughter);
      if (_weaponEmoji.contains(rune)) emojis.add(EmojiMarker.weapon);
      if (_sexualEmoji.contains(rune)) emojis.add(EmojiMarker.sexual);
      if (_secretEmoji.contains(rune)) emojis.add(EmojiMarker.secrecy);
      if (_sadEmoji.contains(rune)) emojis.add(EmojiMarker.sadness);
      if (_skullEmoji.contains(rune)) emojis.add(EmojiMarker.skull);
      var r = rune;
      if (r >= 0xFF01 && r <= 0xFF5E) r -= 0xFEE0; // pleine chasse -> ASCII
      base.writeCharCode(r);
    }
    final lower = base.toString().toLowerCase();
    final forData = lower.replaceAll(RegExp(r'\s+'), ' ').trim();
    final hasQuotes = RegExp(r'["«»“”]').hasMatch(input);

    final sb = StringBuffer();
    for (final ch in lower.split('')) {
      final d = _diacritics[ch] ?? ch;
      sb.write(_leet[d] ?? d);
    }
    var text = sb.toString();
    text = text.replaceAll(RegExp(r'[^a-z]+'), ' ');
    text = text.replaceAllMapped(RegExp(r'([a-z])\1{2,}'), (m) => m[1]!);
    final words = text
        .split(' ')
        .where((w) => w.isNotEmpty)
        .map((w) => slang[w] ?? w)
        .join(' ');

    return NormalizedText(
      original: input,
      normalized: words,
      compact: words.replaceAll(' ', ''),
      forData: forData,
      emojis: emojis,
      hasQuotes: hasQuotes,
    );
  }
}
