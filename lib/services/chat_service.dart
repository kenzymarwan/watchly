import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/chat_message.dart';

/// Real-time chat on Firestore. One room per movie:
/// chats/{movieId}/messages/{messageId}.
class ChatService {
  ChatService({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> _messages(int movieId) =>
      _db.collection('chats').doc('$movieId').collection('messages');

  /// Newest 100 messages, newest first (the list is shown reversed).
  Stream<List<ChatMessage>> messagesStream(int movieId) {
    return _messages(movieId)
        .orderBy('createdAt', descending: true)
        .limit(100)
        .snapshots()
        .map((s) => s.docs.map((d) => ChatMessage.fromMap(d.id, d.data())).toList());
  }

  Future<void> send({
    required int movieId,
    required String movieTitle,
    required String uid,
    required String name,
    required String text,
  }) {
    return _messages(movieId).add({
      'uid': uid,
      'name': name,
      'text': text,
      'movieTitle': movieTitle,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }
}
