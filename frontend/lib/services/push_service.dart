import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import 'notification_service.dart';
import 'push_config_stub.dart'
    if (dart.library.js_interop) 'push_config_web.dart';

class PushService {
  PushService({NotificationService? service})
    : _service = service ?? NotificationService();

  static final instance = PushService();
  final NotificationService _service;
  StreamSubscription<String>? _refresh;
  StreamSubscription<RemoteMessage>? _messages;
  String? _token;
  int? _user;
  int _session = 0;
  VoidCallback? _onMessage;

  Future<void> start(int userId, VoidCallback onMessage) async {
    _onMessage = onMessage;
    if (_user == userId) return;
    final session = ++_session;
    _user = userId;
    try {
      await _refresh?.cancel();
      await _messages?.cancel();
      if (session != _session) return;
      final config = webConfig();
      if (kIsWeb) {
        if ([
          'apiKey',
          'appId',
          'messagingSenderId',
          'projectId',
          'vapidKey',
        ].any((key) => (config[key] ?? '').trim().isEmpty)) {
          return;
        }
        await Firebase.initializeApp(
          options: FirebaseOptions(
            apiKey: config['apiKey']!,
            appId: config['appId']!,
            messagingSenderId: config['messagingSenderId']!,
            projectId: config['projectId']!,
          ),
        );
      } else {
        if (!const bool.fromEnvironment('ENABLE_FIREBASE') ||
            ![
              TargetPlatform.android,
              TargetPlatform.iOS,
            ].contains(defaultTargetPlatform)) {
          return;
        }
        await Firebase.initializeApp();
      }
      final fcm = FirebaseMessaging.instance;
      if (!await fcm.isSupported() || session != _session) return;
      final permission = await fcm.requestPermission();
      if (session != _session ||
          ![
            AuthorizationStatus.authorized,
            AuthorizationStatus.provisional,
          ].contains(permission.authorizationStatus)) {
        return;
      }
      _messages = FirebaseMessaging.onMessage.listen((_) {
        if (session == _session) _onMessage?.call();
      }, onError: _fallback);
      // N01/N02 attendent un jeton FCM. Une FID exige une migration serveur.
      // ignore: deprecated_member_use
      _refresh = fcm.onTokenRefresh.listen((token) {
        unawaited(_register(token, session));
      }, onError: _fallback);
      // ignore: deprecated_member_use
      final token = await fcm.getToken(vapidKey: config['vapidKey']);
      if (token != null) await _register(token, session);
    } catch (error) {
      _fallback(error);
    }
  }

  Future<void> _register(String token, int session) async {
    if (session != _session || token == _token) return;
    final old = _token;
    final platform = kIsWeb ? 'web' : defaultTargetPlatform.name;
    try {
      await _service
          .registerDevice(token, platform)
          .timeout(const Duration(seconds: 5));
      if (session != _session) return;
      _token = token;
      if (old != null) await _service.unregisterDevice(old);
    } catch (error) {
      _fallback(error);
    }
  }

  Future<void> stop() async {
    ++_session;
    final token = _token;
    _token = null;
    _user = null;
    _onMessage = null;
    try {
      await _refresh?.cancel();
      await _messages?.cancel();
      if (token != null) {
        await _service
            .unregisterDevice(token)
            .timeout(const Duration(seconds: 4));
      }
    } catch (error) {
      _fallback(error);
    }
  }

  void _fallback(Object error) {
    debugPrint('Push indisponible, notifications internes actives.');
  }
}
