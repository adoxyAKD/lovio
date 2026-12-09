import 'dart:async';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import '../../firebase_options.dart';

/// Ensures Firebase is initialized at most once without blocking startup frames.
///
/// On Android, `FirebaseInitProvider` initializes `[DEFAULT]` natively before the
/// Flutter engine starts, so `Firebase.apps.isNotEmpty` is already true and this
/// resolves immediately in 0ms without triggering a duplicate-app exception.
class FirebaseBootstrap {
  FirebaseBootstrap._();

  static Future<bool>? _initFuture;

  /// Triggers background Firebase initialization if not already initialized.
  static Future<bool> ensureInitialized() {
    if (Firebase.apps.isNotEmpty) {
      return Future<bool>.value(true);
    }
    return _initFuture ??= _initializeInternal();
  }

  static Future<bool> _initializeInternal() async {
    try {
      if (Firebase.apps.isNotEmpty) return true;
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      return true;
    } catch (e) {
      final message = e.toString();
      if (message.contains('duplicate-app')) {
        return true;
      }
      debugPrint('Firebase initialization warning: $e');
      return Firebase.apps.isNotEmpty;
    }
  }
}
