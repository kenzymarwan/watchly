import 'dart:io';

import 'package:firebase_storage/firebase_storage.dart';

/// Firebase Storage access (profile pictures).
class StorageService {
  StorageService({FirebaseStorage? storage})
      : _storage = storage ?? FirebaseStorage.instance;

  final FirebaseStorage _storage;

  /// Uploads to `avatars/{uid}/profile.jpg` and returns the download URL.
  Future<String> uploadAvatar(String uid, File file) async {
    final ref = _storage.ref('avatars/$uid/profile.jpg');
    await ref.putFile(file, SettableMetadata(contentType: 'image/jpeg'));
    return ref.getDownloadURL();
  }
}
