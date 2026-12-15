import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/user_profile.dart';
import '../models/watchlist_item.dart';

/// Cloud Firestore access.
///
/// Schema:
///   users/{uid}                      -> profile
///   users/{uid}/watchlist/{movieId}  -> saved movies
class FirestoreService {
  FirestoreService({FirebaseFirestore? db})
      : _db = db ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  DocumentReference<Map<String, dynamic>> _userDoc(String uid) =>
      _db.collection('users').doc(uid);

  CollectionReference<Map<String, dynamic>> _watchlist(String uid) =>
      _userDoc(uid).collection('watchlist');

  // ---- Profile ----

  Future<void> saveProfile(UserProfile profile) {
    return _userDoc(profile.uid).set(profile.toMap(), SetOptions(merge: true));
  }

  Stream<UserProfile?> profileStream(String uid) {
    return _userDoc(uid).snapshots().map((snap) {
      final data = snap.data();
      return data == null ? null : UserProfile.fromMap(data);
    });
  }

  Future<void> updatePhotoUrl(String uid, String url) {
    return _userDoc(uid).update({'photoUrl': url});
  }

  // ---- Watchlist ----

  /// Real-time stream, newest first. Works offline from the local cache.
  Stream<List<WatchlistItem>> watchlistStream(String uid) {
    return _watchlist(uid)
        .orderBy('addedAt', descending: true)
        .snapshots()
        .map(
          (snap) =>
              snap.docs.map((d) => WatchlistItem.fromMap(d.data())).toList(),
        );
  }

  Future<void> addToWatchlist(String uid, WatchlistItem item) {
    return _watchlist(uid).doc('${item.movieId}').set(item.toMap());
  }

  Future<void> removeFromWatchlist(String uid, int movieId) {
    return _watchlist(uid).doc('$movieId').delete();
  }

  Future<void> updateStatus(String uid, int movieId, WatchStatus status) {
    return _watchlist(uid).doc('$movieId').update({'status': status.name});
  }

  Future<void> updateRating(String uid, int movieId, int? rating) {
    return _watchlist(uid).doc('$movieId').update({'rating': rating});
  }
}
