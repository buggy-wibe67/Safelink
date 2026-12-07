// SPDX-FileCopyrightText: 2026 SafeLink contributors
// SPDX-License-Identifier: AGPL-3.0-or-later

// Configuration propre à SafeLink, isolée du code FluffyChat.
//
// Priorité (la dernière l'emporte) :
//   1. valeurs par défaut ci-dessous ;
//   2. options de compilation : --dart-define=SAFELINK_HOMESERVER=...
//      --dart-define=SAFELINK_LOCK_HOMESERVER=true ;
//   3. fichier JSON local (bureau) :
//        Linux   : $XDG_CONFIG_HOME/safelink/config.json (~/.config/...)
//        macOS   : ~/Library/Application Support/SafeLink/config.json
//        Windows : %APPDATA%\SafeLink\config.json
//      Web : config.json servi à côté de l'application (mécanisme FluffyChat).
//      Mobile : configuration gérée (MDM), mécanisme FluffyChat.
//
// Les clés du JSON sont les noms de `AppSettings` (ex. "defaultHomeserver",
// "presetHomeserver", "applicationName").

import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

abstract class SafeLinkConfig {
  /// Serveur Matrix proposé par défaut. Pour l'environnement de test local,
  /// Synapse écoute sur http://localhost:8008 (voir infra/synapse).
  static const String homeserver = String.fromEnvironment(
    'SAFELINK_HOMESERVER',
    defaultValue: 'http://localhost:8008',
  );

  /// Si vrai, l'application est verrouillée sur [homeserver].
  static const bool lockHomeserver = bool.fromEnvironment(
    'SAFELINK_LOCK_HOMESERVER',
    defaultValue: false,
  );

  static const String presetHomeserver = lockHomeserver ? homeserver : '';

  /// Ne pas télécharger la liste de serveurs publics de FluffyChat
  /// (requête vers GitHub, serveurs tiers). SafeLink cible un serveur privé.
  static const bool disablePublicServerList = true;

  /// Outils de développement (Guardian Lab) : jamais dans une version de
  /// production ordinaire. Actifs en mode debug ou avec
  /// --dart-define=SAFELINK_DEV_TOOLS=true.
  static const bool devTools =
      kDebugMode || bool.fromEnvironment('SAFELINK_DEV_TOOLS');

  static const String applicationName = 'SafeLink';
  static const String sourceCodeUrl =
      'https://github.com/buggy-wibe67/Safelink';
  static const String upstreamSourceCodeUrl =
      'https://github.com/krille-chan/fluffychat';
  static const String upstreamVersion = 'v2.11.6 (6bad490e)';
  static const String docsUrl = '$sourceCodeUrl/blob/main';

  /// Noms de serveurs considérés comme « environnement de démonstration »
  /// (comptes fictifs). L'analyse Guardian n'est possible que sur ceux-ci
  /// en v0.2.
  static const Set<String> demoServerNames = {
    'safelink.localhost',
    'localhost',
  };

  static String? _configFilePath() {
    if (kIsWeb) return null;
    final env = Platform.environment;
    if (Platform.isLinux) {
      final base =
          env['XDG_CONFIG_HOME'] ??
          (env['HOME'] == null ? null : '${env['HOME']}/.config');
      return base == null ? null : '$base/safelink/config.json';
    }
    if (Platform.isMacOS) {
      final home = env['HOME'];
      return home == null
          ? null
          : '$home/Library/Application Support/SafeLink/config.json';
    }
    if (Platform.isWindows) {
      final appData = env['APPDATA'];
      return appData == null ? null : '$appData\\SafeLink\\config.json';
    }
    return null;
  }

  /// Charge le fichier de configuration local du bureau, s'il existe.
  static Map<String, Object?>? loadDesktopConfiguration() {
    final path = _configFilePath();
    if (path == null) return null;
    try {
      final file = File(path);
      if (!file.existsSync()) return null;
      final json = jsonDecode(file.readAsStringSync());
      return json is Map<String, Object?> ? json : null;
    } catch (e) {
      debugPrint('[SafeLink] Configuration illisible ($path) : $e');
      return null;
    }
  }
}

/// Signal interne : SafeLink ne propose que le serveur configuré.
class SafeLinkPrivateServerOnly implements Exception {
  const SafeLinkPrivateServerOnly();
}
