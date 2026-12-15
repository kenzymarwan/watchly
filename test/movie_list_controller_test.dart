import 'package:flutter_test/flutter_test.dart';
import 'package:watchly/core/app_exception.dart';
import 'package:watchly/models/movie.dart';
import 'package:watchly/providers/movie_list_controller.dart';
import 'package:watchly/providers/movie_search_controller.dart';
import 'package:watchly/services/tmdb_service.dart';

/// Scripted fake: each call pops the next result (a MoviePage or an error).
class _FakeTmdb extends TmdbService {
  _FakeTmdb(this.script) : super(apiKey: 'fake');

  final List<Object> script;
  int calls = 0;

  Future<MoviePage> _next() async {
    calls++;
    final next = script.removeAt(0);
    if (next is AppException) throw next;
    return next as MoviePage;
  }

  @override
  Future<MoviePage> fetchList(MovieCategory category, {int page = 1}) => _next();

  @override
  Future<MoviePage> search(String query, {int page = 1}) => _next();
}

MoviePage _page(List<int> ids, {int page = 1, int total = 1}) => MoviePage(
      results: [for (final id in ids) Movie(id: id, title: 'Movie $id')],
      page: page,
      totalPages: total,
    );

const _offline = AppException(AppErrorType.offline, 'offline');

void main() {
  group('MovieListController', () {
    test('loading -> loaded', () async {
      final c = MovieListController(
        _FakeTmdb([_page([1, 2])]),
        MovieCategory.popular,
      );
      expect(c.state, LoadState.loading);
      await c.load();
      expect(c.state, LoadState.loaded);
      expect(c.items.length, 2);
    });

    test('empty response -> empty state', () async {
      final c = MovieListController(_FakeTmdb([_page([])]), MovieCategory.popular);
      await c.load();
      expect(c.state, LoadState.empty);
    });

    test('error then Retry succeeds', () async {
      final c = MovieListController(
        _FakeTmdb([_offline, _page([7])]),
        MovieCategory.popular,
      );
      await c.load();
      expect(c.state, LoadState.error);
      expect(c.error?.type, AppErrorType.offline);

      await c.load(); // user taps Retry
      expect(c.state, LoadState.loaded);
      expect(c.items.single.id, 7);
    });

    test('loadMore appends the next page without duplicates', () async {
      final c = MovieListController(
        _FakeTmdb([
          _page([1, 2], total: 2),
          _page([2, 3], page: 2, total: 2),
        ]),
        MovieCategory.popular,
      );
      await c.load();
      await c.loadMore();
      expect(c.items.map((m) => m.id), [1, 2, 3]);
      expect(c.hasMore, isFalse);
    });

    test('loadMore failure keeps items and exposes retry', () async {
      final c = MovieListController(
        _FakeTmdb([
          _page([1], total: 2),
          _offline,
          _page([2], page: 2, total: 2),
        ]),
        MovieCategory.popular,
      );
      await c.load();
      await c.loadMore();
      expect(c.loadMoreFailed, isTrue);
      expect(c.items.length, 1);
      expect(c.state, LoadState.loaded);

      c.retryLoadMore();
      await Future<void>.delayed(Duration.zero);
      expect(c.items.length, 2);
      expect(c.loadMoreFailed, isFalse);
    });

    test('failed refresh keeps showing existing items', () async {
      final c = MovieListController(
        _FakeTmdb([_page([1]), _offline]),
        MovieCategory.popular,
      );
      await c.load();
      await c.refresh();
      expect(c.state, LoadState.loaded);
      expect(c.items.length, 1);
    });
  });

  group('MovieSearchController', () {
    test('empty query returns to idle without calling the API', () async {
      final fake = _FakeTmdb([]);
      final c = MovieSearchController(fake, debounce: Duration.zero);
      c.onQueryChanged('   ');
      expect(c.state, SearchState.idle);
      expect(fake.calls, 0);
    });

    test('debounces and returns results', () async {
      final fake = _FakeTmdb([_page([1, 2])]);
      final c = MovieSearchController(
        fake,
        debounce: const Duration(milliseconds: 10),
      );
      c.onQueryChanged('m');
      c.onQueryChanged('ma');
      c.onQueryChanged('mat');
      expect(c.state, SearchState.loading);

      await Future<void>.delayed(const Duration(milliseconds: 60));
      expect(fake.calls, 1);
      expect(c.state, SearchState.loaded);
      expect(c.results.length, 2);
    });

    test('no results -> empty; failure -> error + retry', () async {
      final fake = _FakeTmdb([_page([]), _offline, _page([5])]);
      final c = MovieSearchController(fake, debounce: Duration.zero);

      c.onQueryChanged('zzzz');
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(c.state, SearchState.empty);

      c.onQueryChanged('matrix');
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(c.state, SearchState.error);

      await c.retry();
      expect(c.state, SearchState.loaded);
      expect(c.results.single.id, 5);
    });
  });
}
