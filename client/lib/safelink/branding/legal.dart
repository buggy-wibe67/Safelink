// SPDX-FileCopyrightText: 2026 SafeLink contributors
// SPDX-License-Identifier: AGPL-3.0-or-later

// Mentions légales et licences : obligations AGPL (source, notices) et
// crédits des composants réutilisés.

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher_string.dart';

import '../safelink_config.dart';
import 'safelink_strings.dart';

bool _registered = false;

/// Ajoute à la page « Licences » de Flutter les notices SafeLink, en plus de
/// celles générées automatiquement pour chaque dépendance.
void registerSafeLinkLicenses() {
  if (_registered) return;
  _registered = true;
  LicenseRegistry.addLicense(() async* {
    yield const LicenseEntryWithLineBreaks(
      ['SafeLink'],
      '''
SafeLink — dérivé de FluffyChat ${SafeLinkConfig.upstreamVersion}.
Copyright (C) 2019-Present Christian Kußowski and Contributors to FluffyChat.
Copyright (C) 2026 SafeLink contributors (modifications).

This program is free software: you can redistribute it and/or modify it under
the terms of the GNU Affero General Public License as published by the Free
Software Foundation, either version 3 of the License, or (at your option) any
later version. This program is distributed in the hope that it will be useful,
but WITHOUT ANY WARRANTY; without even the implied warranty of MERCHANTABILITY
or FITNESS FOR A PARTICULAR PURPOSE. See the GNU Affero General Public License
for more details: https://www.gnu.org/licenses/agpl-3.0.html

Source code: ${SafeLinkConfig.sourceCodeUrl}
Upstream: ${SafeLinkConfig.upstreamSourceCodeUrl}
List of modifications: ${SafeLinkConfig.docsUrl}/UPSTREAM.md''',
    );
    yield const LicenseEntryWithLineBreaks(
      ['guardian_ia'],
      '''
Guardian IA (moteur d'analyse locale de SafeLink)
Copyright 2026 SafeLink contributors
Licensed under the Apache License, Version 2.0:
https://www.apache.org/licenses/LICENSE-2.0''',
    );
    yield const LicenseEntryWithLineBreaks(
      ['FluffyChat assets'],
      '''
Sons de notification : Pixabay, CC-BY-4.0.
assets/sas-emoji.json : Matrix Foundation, Apache-2.0.
Le logo et la mascotte FluffyChat ne sont pas utilisés par SafeLink.''',
    );
  });
}

/// Éléments ajoutés à la boîte « À propos ».
List<Widget> safeLinkAboutChildren(BuildContext context) {
  final s = SafeLinkStrings.of(context);
  return [
    Text(s.experimental, style: const TextStyle(fontWeight: FontWeight.bold)),
    const SizedBox(height: 8),
    Text(s.legal, style: const TextStyle(fontSize: 12)),
    TextButton.icon(
      onPressed: () => launchUrlString(SafeLinkConfig.sourceCodeUrl),
      icon: const Icon(Icons.source_outlined),
      label: Text(s.sourceSafeLink),
    ),
    TextButton.icon(
      onPressed: () => launchUrlString(SafeLinkConfig.upstreamSourceCodeUrl),
      icon: const Icon(Icons.favorite_outline),
      label: Text('${s.sourceUpstream} (${SafeLinkConfig.upstreamVersion})'),
    ),
  ];
}
