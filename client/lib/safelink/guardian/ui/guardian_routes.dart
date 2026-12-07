// SPDX-FileCopyrightText: 2026 SafeLink contributors
// SPDX-License-Identifier: AGPL-3.0-or-later

import 'dart:async';

import 'package:fluffychat/config/routes.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../safelink_config.dart';
import 'guardian_demo_page.dart';
import 'guardian_lab_page.dart';
import 'guardian_page.dart';
import 'parental_demo_page.dart';

/// Routes SafeLink, ajoutées sous /rooms/settings.
List<RouteBase> safeLinkGuardianRoutes(
  FutureOr<String?> Function(BuildContext, GoRouterState) redirect,
) => [
  GoRoute(
    path: 'guardian',
    pageBuilder: (context, state) =>
        AppRoutes.defaultPageBuilder(context, state, const GuardianPage()),
    redirect: redirect,
    routes: [
      GoRoute(
        path: 'demo',
        pageBuilder: (context, state) => AppRoutes.defaultPageBuilder(
          context,
          state,
          const GuardianDemoPage(),
        ),
        redirect: redirect,
      ),
      if (SafeLinkConfig.devTools)
        GoRoute(
          path: 'lab',
          pageBuilder: (context, state) => AppRoutes.defaultPageBuilder(
            context,
            state,
            const GuardianLabPage(),
          ),
          redirect: redirect,
        ),
      GoRoute(
        path: 'parental',
        pageBuilder: (context, state) => AppRoutes.defaultPageBuilder(
          context,
          state,
          const ParentalDemoPage(),
        ),
        redirect: redirect,
      ),
    ],
  ),
];
