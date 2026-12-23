import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../network/api_client.dart';

/// Push notifications, Android only for now (web and iOS have no Firebase
/// app configured). A failure here never stops the app from starting.
class PushService {
  static Future<void> initialize() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      await Firebase.initializeApp();
      await FirebaseMessaging.instance.requestPermission();
      FirebaseMessaging.instance.onTokenRefresh.listen(_register);
      ApiClient.auth.onAuthStateChange.listen((state) {
        if (state.event == AuthChangeEvent.signedIn ||
            state.event == AuthChangeEvent.initialSession) {
          unawaited(_registerCurrent());
        }
      });
    } catch (e) {
      debugPrint('Push indisponível: $e');
    }
  }

  static Future<void> _registerCurrent() async {
    try {
      final token = await FirebaseMessaging.instance.getToken();
      if (token != null) await _register(token);
    } catch (e) {
      debugPrint('Token push: $e');
    }
  }

  static Future<void> _register(String token) async {
    if (ApiClient.auth.currentUser == null) return;
    try {
      await ApiClient.client.rpc(
        'register_device_token',
        params: {'p_token': token, 'p_platform': 'android'},
      );
    } catch (e) {
      debugPrint('Registo push: $e');
    }
  }

  /// Call before signing out, so this phone stops receiving the account's alerts.
  static Future<void> unregister() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      final token = await FirebaseMessaging.instance.getToken();
      if (token != null) {
        await ApiClient.client.rpc(
          'unregister_device_token',
          params: {'p_token': token},
        );
      }
    } catch (e) {
      debugPrint('Remover push: $e');
    }
  }
}
