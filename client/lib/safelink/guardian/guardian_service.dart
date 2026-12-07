// SPDX-FileCopyrightText: 2026 SafeLink contributors
// SPDX-License-Identifier: AGPL-3.0-or-later

// Service Guardian côté client : relie le moteur (packages/guardian_ia), les
// paramètres de confidentialité et l'état de démonstration.
//
// Garde-fous v0.2 :
// * analyse UNIQUEMENT si l'utilisateur l'a activée, en mode démonstration,
//   et sur un compte d'un serveur de démonstration (comptes fictifs) ;
// * aucun moteur distant ; Ollama n'est jamais utilisé sur des messages réels ;
// * verdicts gardés en mémoire seulement (jamais écrits sur disque) ;
// * alertes : démonstration en mémoire, jamais envoyées.

import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:fluffychat/config/setting_keys.dart';
import 'package:flutter/foundation.dart';
import 'package:guardian_ia/guardian_ia.dart';
import 'package:matrix/matrix.dart';

import '../safelink_config.dart';
import 'matrix_bridge.dart';

class GuardianService extends ChangeNotifier {
  GuardianService._();
  static final GuardianService instance = GuardianService._();

  static const _kSettings = 'safelink.guardian.privacy';
  static const _kProfile = 'safelink.guardian.profile';
  static const _kSalt = 'safelink.guardian.salt';

  bool _loaded = false;
  PrivacySettings _settings = const PrivacySettings();
  ProtectionProfile _profile = ProtectionProfile.teen;
  late MatrixGuardianBridge bridge;
  late GuardianEngine _engine;

  /// Verdicts en mémoire (identifiant d'événement -> verdict), bornés.
  final Map<String, Future<GuardianVerdict?>> _cache = {};

  /// Contestations faites par l'utilisateur (mémoire seulement).
  final Set<String> contested = {};

  // État de démonstration (mémoire seulement).
  final PairingService demoPairing = PairingService();
  final AlertGenerator demoAlertGenerator = AlertGenerator();
  final DemoAlertStore demoAlerts = DemoAlertStore();
  RetentionPolicy demoRetention = RetentionPolicy();

  PrivacySettings get settings {
    _ensureLoaded();
    return _settings;
  }

  ProtectionProfile get profile {
    _ensureLoaded();
    return _profile;
  }

  GuardianEngine get engine {
    _ensureLoaded();
    return _engine;
  }

  void _ensureLoaded() {
    if (_loaded) return;
    _loaded = true;
    final store = AppSettings.store;
    var salt = store.getString(_kSalt);
    if (salt == null) {
      final r = Random.secure();
      salt = List.generate(
        16,
        (_) => r.nextInt(256).toRadixString(16).padLeft(2, '0'),
      ).join();
      store.setString(_kSalt, salt);
    }
    bridge = MatrixGuardianBridge(salt);
    final raw = store.getString(_kSettings);
    if (raw != null) {
      try {
        _settings = PrivacySettings.fromJson(
          Map<String, Object?>.from(_decode(raw)),
        );
      } catch (_) {}
    }
    _profile = ProtectionProfile.values.firstWhere(
      (p) => p.name == store.getString(_kProfile),
      orElse: () => ProtectionProfile.teen,
    );
    _engine = _buildEngine();
  }

  GuardianEngine _buildEngine() => GuardianEngine(
    policyConfig: PolicyConfig.forProfile(_profile),
    // v0.2 : aucun classificateur ni LLM embarqué n'est installé.
    classifier: const LightClassifierEngine(),
    contextual: const EmbeddedLlmEngine(backend: EmbeddedBackend.llamaCpp),
    contextualTrigger: _settings.allowLocalAi
        ? ContextualTrigger.whenUncertain
        : ContextualTrigger.never,
  );

  /// Rafraîchit les écrans abonnés.
  void refresh() => notifyListeners();

  Future<void> updateSettings(PrivacySettings s) async {
    _ensureLoaded();
    _settings = s;
    _engine = _buildEngine();
    _cache.clear();
    await AppSettings.store.setString(_kSettings, _encode(s.toJson()));
    notifyListeners();
  }

  Future<void> updateProfile(ProtectionProfile p) async {
    _ensureLoaded();
    _profile = p;
    _engine = _buildEngine();
    _cache.clear();
    await AppSettings.store.setString(_kProfile, p.name);
    notifyListeners();
  }

  /// Le compte appartient-il à un serveur de démonstration (comptes fictifs) ?
  static bool isDemoAccount(Client? client) => SafeLinkConfig.demoServerNames
      .contains(MatrixGuardianBridge.serverName(client?.userID));

  /// Analyse permise pour ce client et ce sens ?
  bool isActiveFor(Client? client, MessageDirection d) =>
      settings.demoMode && isDemoAccount(client) && settings.shouldAnalyze(d);

  bool isActive(Client? client) =>
      isActiveFor(client, MessageDirection.incoming) ||
      isActiveFor(client, MessageDirection.outgoing);

  /// Analyse d'un message entrant/sortant déjà affiché (mémoire seulement).
  Future<GuardianVerdict?> analyzeEvent(Event event, Timeline? timeline) {
    final client = event.room.client;
    if (!MatrixGuardianBridge.isAnalyzable(event)) return Future.value(null);
    final msg = bridge.toMessage(event);
    if (!isActiveFor(client, msg.direction)) return Future.value(null);
    if (_cache.length > 500) _cache.remove(_cache.keys.first);
    return _cache.putIfAbsent(
      event.eventId,
      () => engine.evaluate(
        msg,
        context: bridge.contextBefore(event, timeline),
        scope: DataScope.synthetic, // comptes et conversations fictifs (v0.2)
      ),
    );
  }

  /// Analyse avant envoi.
  Future<GuardianVerdict?> analyzeOutgoing(
    String text,
    Client client,
    Timeline? timeline,
  ) async {
    if (!isActiveFor(client, MessageDirection.outgoing)) return null;
    return engine.evaluate(
      bridge.outgoing(text, client),
      context: bridge.contextForRoom(timeline),
      scope: DataScope.synthetic,
    );
  }

  /// Estimation du matériel (sans aucune donnée personnelle).
  static HardwareInfo detectHardware() {
    var ramMb = 0;
    try {
      if (!kIsWeb && (Platform.isLinux || Platform.isAndroid)) {
        final line = File(
          '/proc/meminfo',
        ).readAsLinesSync().firstWhere((l) => l.startsWith('MemTotal:'));
        ramMb = int.parse(RegExp(r'\d+').firstMatch(line)![0]!) ~/ 1024;
      }
    } catch (_) {}
    final mobile = !kIsWeb && (Platform.isAndroid || Platform.isIOS);
    return HardwareInfo(
      ramMb: ramMb,
      cpuCores: kIsWeb ? 1 : Platform.numberOfProcessors,
      isMobile: mobile,
    );
  }

  static String _encode(Map<String, Object?> m) => jsonEncode(m);
  static Map _decode(String s) => jsonDecode(s) as Map;
}
