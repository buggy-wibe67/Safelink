/// Normalisation du texte avant l'application des règles.
///
/// Objectif : rendre les règles robustes aux contournements courants
/// (majuscules, accents, leetspeak, lettres répétées, caractères invisibles,
/// lettres espacées « s u i c i d e », caractères pleine chasse).
library;

class NormalizedText {
  /// Texte d'origine (conservé en mémoire uniquement pendant l'analyse).
  final String original;

  /// Minuscules, sans accents, leetspeak décodé, répétitions réduites,
  /// espaces normalisés. Utilisé pour les règles par mots.
  final String normalized;

  /// [normalized] sans aucun séparateur : détecte les mots espacés/ponctués.
  final String compact;

  /// Minuscules et invisibles retirés, mais chiffres conservés :
  /// utilisé pour les données personnelles (téléphone, IBAN, e-mail).
  final String forData;

  const NormalizedText({
    required this.original,
    required this.normalized,
    required this.compact,
    required this.forData,
  });

  /// Mots de [normalized].
  List<String> get words =>
      normalized.split(' ').where((w) => w.isNotEmpty).toList();
}

class TextNormalizer {
  const TextNormalizer();

  static const _invisible = {
    0x200B, 0x200C, 0x200D, 0x2060, 0xFEFF, 0x00AD, 0x180E, //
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
    '!': 'i',
    '|': 'i',
  };

  NormalizedText normalize(String input) {
    final base = StringBuffer();
    for (final rune in input.runes) {
      if (_invisible.contains(rune)) continue;
      var r = rune;
      // Pleine chasse (U+FF01..U+FF5E) -> ASCII.
      if (r >= 0xFF01 && r <= 0xFF5E) r -= 0xFEE0;
      base.writeCharCode(r);
    }
    final lower = base.toString().toLowerCase();

    final forData = lower.replaceAll(RegExp(r'\s+'), ' ').trim();

    final sb = StringBuffer();
    for (final ch in lower.split('')) {
      final d = _diacritics[ch] ?? ch;
      sb.write(_leet[d] ?? d);
    }
    var text = sb.toString();
    // Tout ce qui n'est pas lettre latine devient séparateur.
    text = text.replaceAll(RegExp(r'[^a-z]+'), ' ');
    // Réduit les répétitions de 3+ lettres identiques à 1 (« nuuuul » -> « nul »).
    text = text.replaceAllMapped(RegExp(r'([a-z])\1{2,}'), (m) => m[1]!);
    text = text.replaceAll(RegExp(r' +'), ' ').trim();

    return NormalizedText(
      original: input,
      normalized: text,
      compact: text.replaceAll(' ', ''),
      forData: forData,
    );
  }
}
