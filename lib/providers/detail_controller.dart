import 'package:flutter/foundation.dart';

import '../core/app_exception.dart';
import '../models/movie_detail.dart';
import '../services/tmdb_service.dart';

enum DetailState { loading, loaded, error }

/// Loads full details (genres, runtime, cast, trailer) for one movie.
class DetailController extends ChangeNotifier {
  DetailController(this._service, this.movieId);

  final TmdbService _service;
  final int movieId;

  DetailState state = DetailState.loading;
  MovieDetail? detail;
  AppException? error;
  bool _disposed = false;

  Future<void> load() async {
    if (state != DetailState.loading) {
      state = DetailState.loading;
      error = null;
      _notify();
    }
    try {
      detail = await _service.details(movieId);
      state = DetailState.loaded;
    } on AppException catch (e) {
      error = e;
      state = DetailState.error;
    }
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
