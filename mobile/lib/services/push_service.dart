import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import 'backend/backend.dart';
import 'database_service.dart';

/// Notifications on the phone, through Firebase. Does nothing until the
/// Firebase project is set up.
abstract final class PushService {
  // Public values from the Firebase project. Pass them with --dart-define.
  static const _options = FirebaseOptions(
    apiKey: String.fromEnvironment('FIREBASE_API_KEY'),
    appId: String.fromEnvironment('FIREBASE_APP_ID'),
    messagingSenderId: String.fromEnvironment('FIREBASE_SENDER_ID'),
    projectId: String.fromEnvironment('FIREBASE_PROJECT_ID'),
  );

  /// Opens the screen that belongs to a tapped notification.
  static void Function(Map<String, dynamic> data)? onOpen;

  static final bool _enabled =
      !kIsWeb && Backend.client != null && _options.projectId.isNotEmpty;
  static String? _token;
  static bool _listening = false;

  static Future<void> start() async {
    if (!_enabled) return;
    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp(options: _options);
      }
      final messaging = FirebaseMessaging.instance;
      await messaging.requestPermission();
      // The replacement needs a different kind of address on the server.
      // ignore: deprecated_member_use
      await _register(await messaging.getToken());
      if (_listening) return;
      _listening = true;
      // ignore: deprecated_member_use
      messaging.onTokenRefresh.listen(_register);
      FirebaseMessaging.onMessageOpenedApp.listen((m) => onOpen?.call(m.data));
      final first = await messaging.getInitialMessage();
      if (first != null) onOpen?.call(first.data);
    } catch (e) {
      debugPrint('Push notifications are off: $e');
    }
  }

  static Future<void> _register(String? token) async {
    if (token == null) return;
    _token = token;
    await DatabaseService.instance.remote?.registerDevice(token);
  }

  /// This phone stops hearing about the account that signs out.
  static Future<void> stop() async {
    final token = _token;
    _token = null;
    if (token == null) return;
    try {
      await DatabaseService.instance.remote?.unregisterDevice(token);
    } catch (e) {
      debugPrint('Could not switch notifications off: $e');
    }
  }
}
