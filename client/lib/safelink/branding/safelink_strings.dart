// SPDX-FileCopyrightText: 2026 SafeLink contributors
// SPDX-License-Identifier: AGPL-3.0-or-later

// Textes propres à SafeLink (français et anglais), séparés des traductions
// FluffyChat pour éviter les conflits lors des mises à jour amont.

import 'package:flutter/widgets.dart';

class SafeLinkStrings {
  final bool fr;
  const SafeLinkStrings._(this.fr);

  static SafeLinkStrings of(BuildContext context) => SafeLinkStrings._(
    Localizations.maybeLocaleOf(context)?.languageCode != 'en',
  );

  String _t(String f, String e) => fr ? f : e;

  String get tagline => _t(
    'Messagerie chiffrée, pensée pour protéger',
    'Encrypted messaging, built to protect',
  );
  String get description => _t(
    'Vos conversations sont chiffrées de bout en bout sur un serveur privé. '
        'Guardian, l\'assistant de protection, fonctionne uniquement sur votre appareil.',
    'Your conversations are end-to-end encrypted on a private server. '
        'Guardian, the protection assistant, runs only on your device.',
  );
  String get basedOn => _t('Basé sur FluffyChat', 'Based on FluffyChat');
  String get legal => _t(
    'SafeLink est un logiciel libre dérivé de FluffyChat '
        '(© 2019-présent Christian Kußowski et contributeurs FluffyChat), '
        'distribué sous licence GNU AGPL v3 ou ultérieure. Le moteur Guardian '
        'est distribué sous licence Apache-2.0. Le code source complet '
        'correspondant à cette version est disponible publiquement.',
    'SafeLink is free software derived from FluffyChat '
        '(© 2019-present Christian Kußowski and FluffyChat contributors), '
        'licensed under the GNU AGPL v3 or later. The Guardian engine is '
        'licensed under Apache-2.0. The complete corresponding source code '
        'of this version is publicly available.',
  );
  String get sourceSafeLink =>
      _t('Code source SafeLink', 'SafeLink source code');
  String get sourceUpstream =>
      _t('Projet d\'origine FluffyChat', 'Upstream FluffyChat project');
  String get experimental =>
      _t('Version expérimentale de test', 'Experimental test version');
}
