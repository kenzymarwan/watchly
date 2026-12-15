import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/movie.dart';
import '../models/watchlist_item.dart';
import '../services/firestore_service.dart';

/// Real-time watchlist for the signed-in user (Firestore snapshots).
/// Bound to the current user by a ChangeNotifierProxyProvider.
class WatchlistProvider extends ChangeNotifier {
  WatchlistProvider(this._firestore);

  final FirestoreService _firestore;

  StreamSubscription<List<WatchlistItem>>? _sub;
  String? _uid;
  List<WatchlistItem> items = const [];
  bool loading = false;
  String? streamError;
  bool _disposed = false;

  int get watchedCount =>
      items.where((i) => i.status == WatchStatus.watched).length;

  WatchlistItem? find(int movieId) {
    for (final item in items) {
      if (item.movieId == movieId) return item;
    }
    return null;
  }

  /// Called whenever the auth user changes.
  void bindUser(String? uid) {
    if (uid == _uid) return;
    _uid = uid;
    _sub?.cancel();
    _sub = null;
    items = const [];
    streamError = null;
    loading = uid != null;
    if (uid != null) {
      _sub = _firestore.watchlistStream(uid).listen(
        (list) {
          items = list;
          loading = false;
          streamError = null;
          _notify();
        },
        onError: (Object _) {
          loading = false;
          streamError = 'Could not load your watchlist.';
          _notify();
        },
      );
    }
    // bindUser runs while the widget tree is building.
    scheduleMicrotask(_notify);
  }

  // Each action returns null on success, or an error message.

  Future<String?> add(Movie movie) => _run(
        (uid) => _firestore.addToWatchlist(uid, WatchlistItem.fromMovie(movie)),
        'Could not add to your watchlist.',
      );

  Future<String?> remove(int movieId) => _run(
        (uid) => _firestore.removeFromWatchlist(uid, movieId),
        'Could not remove the movie.',
      );

  Future<String?> setStatus(int movieId, WatchStatus status) => _run(
        (uid) => _firestore.updateStatus(uid, movieId, status),
        'Could not update the status.',
      );

  Future<String?> setRating(int movieId, int? rating) => _run(
        (uid) => _firestore.updateRating(uid, movieId, rating),
        'Could not save your rating.',
      );

  Future<String?> _run(
    Future<void> Function(String uid) action,
    String failure,
  ) async {
    final uid = _uid;
    if (uid == null) return 'You are signed out.';
    try {
      // With offline persistence the write is queued locally and synced later;
      // timeout so the UI never hangs waiting for the server ack.
      await action(uid).timeout(const Duration(seconds: 8));
      return null;
    } on TimeoutException {
      // The write is still queued by Firestore and will sync when online.
      return null;
    } catch (_) {
      return failure;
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
