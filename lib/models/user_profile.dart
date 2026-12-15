import 'package:cloud_firestore/cloud_firestore.dart';

/// Profile document stored in `users/{uid}`.
class UserProfile {
  const UserProfile({
    required this.uid,
    required this.displayName,
    required this.email,
    this.photoUrl,
  });

  factory UserProfile.fromMap(Map<String, dynamic> data) {
    return UserProfile(
      uid: data['uid'] as String,
      displayName: (data['displayName'] ?? '') as String,
      email: (data['email'] ?? '') as String,
      photoUrl: data['photoUrl'] as String?,
    );
  }

  final String uid;
  final String displayName;
  final String email;
  final String? photoUrl;

  Map<String, dynamic> toMap() => {
        'uid': uid,
        'displayName': displayName,
        'email': email,
        'photoUrl': photoUrl,
        'createdAt': Timestamp.now(),
      };
}
