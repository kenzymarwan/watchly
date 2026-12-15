import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/app_exception.dart';
import '../models/movie.dart';
import '../services/tmdb_service.dart';

enum SearchState { idle, loading, loaded, empty, error }

/// Debounced movie search with pagination. Stale responses are discarded.
class MovieSearchController extends ChangeNotifier {
  MovieSearchController(
    this._service, {
    this.debounce = const Duration(milliseconds: 500),
  });

  final TmdbService _service;
  final Duration debounce;

  SearchState state = SearchState.idle;
  final List<Movie> results = [];
  AppException? error;
  String query = '';
  bool loadingMore = false;
  bool loadMoreFailed = false;

  Timer? _timer;
  int _token = 0;
  int _page = 0;
  bool _hasMore = false;
  bool _disposed = false;

  void onQueryChanged(String text) {
    _timer?.cancel();
    query = text.trim();
    _token++;
    if (query.isEmpty) {
      results.clear();
      state = SearchState.idle;
      error = null;
      _notify();
      return;
    }
    state = SearchState.loading;
    _notify();
    final current = query;
    _timer = Timer(debounce, () => _run(current));
  }

  Future<void> retry() {
    if (query.isEmpty) return Future.value();
    state = SearchState.loading;
    error = null;
    _notify();
    return _run(query);
  }

  Future<void> _run(String q) async {
    final token = ++_token;
    try {
      final page = await _service.search(q);
      if (token != _token) return;
      results
        ..clear()
        ..addAll(page.results);
      _page = page.page;
      _hasMore = page.hasMore;
      loadMoreFailed = false;
      state = results.isEmpty ? SearchState.empty : SearchState.loaded;
    } on AppException catch (e) {
      if (token != _token) return;
      error = e;
      state = SearchState.error;
    }
    _notify();
  }

  Future<void> loadMore() async {
    if (loadingMore || !_hasMore || loadMoreFailed || state != SearchState.loaded) {
      return;
    }
    final token = _token;
    loadingMore = true;
    _notify();
    try {
      final next = await _service.search(query, page: _page + 1);
      if (token != _token) return;
      final known = results.map((m) => m.id).toSet();
      results.addAll(next.results.where((m) => !known.contains(m.id)));
      _page = next.page;
      _hasMore = next.hasMore;
    } on AppException {
      if (token != _token) return;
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
    _timer?.cancel();
    super.dispose();
  }
}
