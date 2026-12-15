import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart' show TargetPlatform, defaultTargetPlatform, kIsWeb;

/// Firebase configuration for the `fashar-78140` project (Android only).
class DefaultFirebaseOptions {
  const DefaultFirebaseOptions._();

  static FirebaseOptions get currentPlatform {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return android;
    }
    throw UnsupportedError(
      'DefaultFirebaseOptions are only configured for Android.',
    );
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyA9sHqiaF5y3SL4NuPYPvbZkwq8GBBcg18',
    appId: '1:158187314275:android:a0afe6b4bdf9a0c3592c56',
    messagingSenderId: '158187314275',
    projectId: 'fashar-78140',
    storageBucket: 'fashar-78140.firebasestorage.app',
  );
}
