import 'package:cloud_firestore/cloud_firestore.dart';

/// One message in a movie discussion room: chats/{movieId}/messages/{id}.
class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.uid,
    required this.name,
    required this.text,
    required this.createdAt,
  });

  final String id;
  final String uid;
  final String name;
  final String text;

  /// Null for a moment while the server timestamp is still pending (our own
  /// message just written, possibly offline).
  final DateTime? createdAt;

  factory ChatMessage.fromMap(String id, Map<String, dynamic> map) {
    final ts = map['createdAt'];
    return ChatMessage(
      id: id,
      uid: (map['uid'] as String?) ?? '',
      name: (map['name'] as String?) ?? 'Movie fan',
      text: (map['text'] as String?) ?? '',
      createdAt: ts is Timestamp ? ts.toDate() : null,
    );
  }
}
