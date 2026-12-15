import 'package:flutter/foundation.dart';

import '../core/app_exception.dart';
import '../models/movie.dart';
import '../services/tmdb_service.dart';

enum LoadState { loading, loaded, empty, error }

/// Paginated list of movies for one [MovieCategory]
/// (loading / empty / error / infinite-scroll / pull-to-refresh).
class MovieListController extends ChangeNotifier {
  MovieListController(this._service, this.category);

  final TmdbService _service;
  final MovieCategory category;

  LoadState state = LoadState.loading;
  final List<Movie> items = [];
  AppException? error;
  bool loadingMore = false;
  bool loadMoreFailed = false;

  int _page = 0;
  bool _hasMore = true;
  bool _disposed = false;

  bool get hasMore => _hasMore;

  /// First load / retry from the error state.
  Future<void> load() async {
    if (state != LoadState.loading) {
      state = LoadState.loading;
      error = null;
      _notify();
    }
    await _fetchFirstPage();
  }

  /// Pull-to-refresh: keeps showing the current items while fetching.
  Future<void> refresh() => _fetchFirstPage();

  Future<void> _fetchFirstPage() async {
    try {
      final page = await _service.fetchList(category, page: 1);
      items
        ..clear()
        ..addAll(page.results);
      _page = 1;
      _hasMore = page.hasMore;
      loadMoreFailed = false;
      error = null;
      state = items.isEmpty ? LoadState.empty : LoadState.loaded;
    } on AppException catch (e) {
      // Keep existing content on a failed refresh; show an error otherwise.
      if (items.isEmpty) {
        error = e;
        state = LoadState.error;
      }
    }
    _notify();
  }

  Future<void> loadMore() async {
    if (loadingMore || !_hasMore || loadMoreFailed || state != LoadState.loaded) {
      return;
    }
    loadingMore = true;
    _notify();
    try {
      final next = await _service.fetchList(category, page: _page + 1);
      final known = items.map((m) => m.id).toSet();
      items.addAll(next.results.where((m) => !known.contains(m.id)));
      _page = next.page;
      _hasMore = next.hasMore;
    } on AppException {
      loadMoreFailed = true;
    }
    loadingMore = false;
    _notify();
  }

  void retryLoadMore() {
    loadMoreFailed = false;
    loadMore();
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
