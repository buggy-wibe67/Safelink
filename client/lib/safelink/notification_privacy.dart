// SPDX-FileCopyrightText: 2026 SafeLink contributors
// SPDX-License-Identifier: AGPL-3.0-or-later

// Confidentialité des notifications : par défaut, SafeLink n'affiche ni le
// texte déchiffré, ni le nom de l'expéditeur, ni le nom du salon (écran
// verrouillé). Réglable dans l'écran Guardian.

import 'package:fluffychat/config/setting_keys.dart';

abstract class SafeLinkNotificationPrivacy {
  static const _key = 'safelink.notifications.hide_content';

  static bool get hideContent {
    try {
      return AppSettings.store.getBool(_key) ?? true;
    } catch (_) {
      return true; // en cas de doute : masquer
    }
  }

  static Future<void> setHideContent(bool v) =>
      AppSettings.store.setBool(_key, v);

  static const genericTitle = 'SafeLink';

  static String body(String original, String generic) =>
      hideContent ? generic : original;

  static String title(String original) =>
      hideContent ? genericTitle : original;
}
