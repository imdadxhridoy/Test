import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';

/// Firebase is optional: without google-services.json everything here is a no-op.
class Analytics {
  static bool _ready = false;

  static Future<void> init() async {
    try {
      await Firebase.initializeApp();
      _ready = true;
      FlutterError.onError = FirebaseCrashlytics.instance.recordFlutterFatalError;
      PlatformDispatcher.instance.onError = (e, s) {
        FirebaseCrashlytics.instance.recordError(e, s, fatal: true);
        return true;
      };
    } catch (e) {
      debugPrint('Firebase not configured: $e');
    }
  }

  static void log(String name, [Map<String, Object>? params]) {
    if (!_ready) return;
    FirebaseAnalytics.instance.logEvent(name: name, parameters: params);
  }
}
