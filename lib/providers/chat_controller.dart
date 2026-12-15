import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/chat_message.dart';
import '../services/chat_service.dart';

/// State for one chat room: live messages plus sending.
class ChatController extends ChangeNotifier {
  ChatController(
    this._service, {
    required this.movieId,
    required this.movieTitle,
    required this.uid,
    required this.name,
  }) {
    _sub = _service.messagesStream(movieId).listen(
      (m) {
        messages = m;
        error = null;
        loading = false;
        _notify();
      },
      onError: (Object e) {
        error = 'Could not load the chat. Check your connection.';
        loading = false;
        _notify();
      },
    );
  }

  final ChatService _service;
  final int movieId;
  final String movieTitle;
  final String uid;
  final String name;

  StreamSubscription<List<ChatMessage>>? _sub;
  List<ChatMessage> messages = const [];
  bool loading = true;
  String? error;
  bool _disposed = false;

  /// Returns null on success or an error message.
  Future<String?> send(String text) async {
    final clean = text.trim();
    if (clean.isEmpty) return null;
    try {
      // With offline persistence the write is queued, so we do not wait long.
      await _service
          .send(
            movieId: movieId,
            movieTitle: movieTitle,
            uid: uid,
            name: name,
            text: clean.length > 500 ? clean.substring(0, 500) : clean,
          )
          .timeout(const Duration(seconds: 8));
      return null;
       } on TimeoutException {
      return null; // queued offline, will sync later
    } catch (e) {
      return 'Send failed: $e';
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _sub?.cancel();
    super.dispose();
  }
}

