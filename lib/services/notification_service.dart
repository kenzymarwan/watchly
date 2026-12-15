import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';

/// Firebase Cloud Messaging: permission, topic subscription per movie chat,
/// and an in-app banner for messages that arrive while the app is open.
/// The push itself is sent by the Cloud Function in functions/index.js.
class NotificationService {
  NotificationService({FirebaseMessaging? messaging})
      : _fm = messaging ?? FirebaseMessaging.instance;

  final FirebaseMessaging _fm;

  static String topicFor(int movieId) => 'movie_$movieId';

  /// Call once after Firebase.initializeApp. [currentUid] lets us hide the
  /// banner for the user's own messages.
  Future<void> init({
    required GlobalKey<ScaffoldMessengerState> messengerKey,
    required String? Function() currentUid,
  }) async {
    await _fm.requestPermission();
    FirebaseMessaging.onMessage.listen((message) {
      if (message.data['senderUid'] == currentUid()) return;
      final n = message.notification;
      if (n == null) return;
      messengerKey.currentState
        ?..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('${n.title ?? 'New message'}\n${n.body ?? ''}'),
            behavior: SnackBarBehavior.floating,
          ),
        );
    });
  }

  Future<void> subscribeToMovie(int movieId) => _fm.subscribeToTopic(topicFor(movieId));

  Future<void> unsubscribeFromMovie(int movieId) =>
      _fm.unsubscribeFromTopic(topicFor(movieId));
}

