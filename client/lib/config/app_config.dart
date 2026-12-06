// SPDX-FileCopyrightText: 2019-Present Christian Kußowski
// SPDX-FileCopyrightText: 2019-Present Contributors to FluffyChat
//
// SPDX-License-Identifier: AGPL-3.0-or-later

import 'dart:ui';

import 'package:fluffychat/safelink/safelink_config.dart';

abstract class AppConfig {
  // SafeLink : couleur principale (sarcelle profonde).
  static const Color primaryColor = Color(0xFF0E7C86);

  static const Color chatColor = primaryColor;
  static const double messageFontSize = 16.0;
  static const bool allowOtherHomeservers = true;
  static const bool enableRegistration =
      false; // SafeLink : comptes créés par l'administrateur
  static const bool hideTypingUsernames = false;

  static const String inviteLinkPrefix = 'https://matrix.to/#/';
  static const String deepLinkPrefix = 'safelink://chat/';
  static const String schemePrefix = 'matrix:';
  static const String pushNotificationsChannelId = 'safelink_push';
  static const String pushNotificationsAppId =
      'io.github.buggy_wibe67.safelink';
  static const double borderRadius = 18.0;
  static const double spaceBorderRadius = 11.0;
  static const double columnWidth = 360.0;

  static const String enablePushTutorial =
      'https://ko-fi.com/post/How-can-I-get-Push-Notifications-without-Google-N7Q825URG6?fromEditor=true';
  static const String encryptionTutorial =
      'https://ko-fi.com/post/How-to-use-end-to-end-encryption-in-FluffyChat-A5O725WDR5';
  static const String howDoIGetStickersTutorial =
      'https://ko-fi.com/post/How-to-add-a-sticker-pack-to-FluffyChat-N4N01OXATI';
  static const String appId = 'io.github.buggy_wibe67.safelink';
  static const String appOpenUrlScheme = 'safelink';
  static const String appSsoUrlScheme = 'safelink.auth';
  // Identifies the notification activation callback on Windows. Never change!
  static const String windowsNotificationGuid =
      '4894dfda-c70a-4ebc-b139-acae55f3988d';

  static const String sourceCodeUrl = SafeLinkConfig.sourceCodeUrl;
  static const String supportUrl = '${SafeLinkConfig.sourceCodeUrl}/issues';
  static const String changelogUrl = '${SafeLinkConfig.docsUrl}/CHANGELOG.md';
  static const String latestReleaseApiUrl =
      'https://api.github.com/repos/buggy-wibe67/Safelink/releases/latest';
  static const String helpUrl = '${SafeLinkConfig.docsUrl}/README.md';

  static const Set<String> defaultReactions = {'👍', '❤️', '😂', '😮', '😢'};

  static final Uri newIssueUrl = Uri(
    scheme: 'https',
    host: 'github.com',
    path: '/buggy-wibe67/Safelink/issues/new',
  );

  static final Uri homeserverList = Uri(
    scheme: 'https',
    host: 'raw.githubusercontent.com',
    path: 'krille-chan/fluffychat/refs/heads/main/recommended_homeservers.json',
  );

  static final Uri crashReportEndpoint = Uri(
    scheme: 'https',
    host: 'crash.fluffy.chat',
  );

  static const String mainIsolatePortName = 'main_isolate';
  static const String pushIsolatePortName = 'push_isolate';
  static const String pushHelperCrashReportKey = 'push_helper_crash_report';

  static const String vodozemacVersion = '0.9.0';
}
