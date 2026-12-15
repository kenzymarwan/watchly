import 'package:flutter_test/flutter_test.dart';
import 'package:watchly/models/movie.dart';
import 'package:watchly/models/movie_detail.dart';
import 'package:watchly/models/watchlist_item.dart';

void main() {
  group('Movie.fromJson', () {
    test('parses a full TMDB movie', () {
      final movie = Movie.fromJson({
        'id': 603,
        'title': 'The Matrix',
        'overview': 'A hacker learns the truth.',
        'poster_path': '/poster.jpg',
        'backdrop_path': '/backdrop.jpg',
        'vote_average': 8.2,
        'release_date': '1999-03-30',
      });
      expect(movie.id, 603);
      expect(movie.title, 'The Matrix');
      expect(movie.posterPath, '/poster.jpg');
      expect(movie.voteAverage, 8.2);
      expect(movie.year, '1999');
    });

    test('tolerates missing optional fields and integer ratings', () {
      final movie = Movie.fromJson({'id': 1, 'title': 'X', 'vote_average': 7});
      expect(movie.posterPath, isNull);
      expect(movie.overview, '');
      expect(movie.voteAverage, 7.0);
      expect(movie.year, '—');
    });
  });

  group('MoviePage.fromJson', () {
    test('parses results and pagination', () {
      final page = MoviePage.fromJson({
        'page': 2,
        'total_pages': 5,
        'results': [
          {'id': 1, 'title': 'A'},
          {'id': 2, 'title': 'B'},
        ],
      });
      expect(page.results.length, 2);
      expect(page.page, 2);
      expect(page.hasMore, isTrue);
    });

    test('last page has no more', () {
      final page = MoviePage.fromJson(
        {'page': 5, 'total_pages': 5, 'results': const []},
      );
      expect(page.hasMore, isFalse);
      expect(page.results, isEmpty);
    });
  });

  group('MovieDetail.fromJson', () {
    final json = {
      'id': 603,
      'title': 'The Matrix',
      'runtime': 136,
      'tagline': 'Welcome to the Real World.',
      'genres': [
        {'id': 28, 'name': 'Action'},
        {'id': 878, 'name': 'Science Fiction'},
      ],
      'credits': {
        'cast': [
          {'id': 6384, 'name': 'Keanu Reeves', 'character': 'Neo'},
        ],
      },
      'videos': {
        'results': [
          {'site': 'Vimeo', 'type': 'Trailer', 'key': 'nope'},
          {'site': 'YouTube', 'type': 'Teaser', 'key': 'nope2'},
          {'site': 'YouTube', 'type': 'Trailer', 'key': 'abc123'},
        ],
      },
    };

    test('parses genres, cast, runtime and picks the YouTube trailer', () {
      final detail = MovieDetail.fromJson(json);
      expect(detail.genres, ['Action', 'Science Fiction']);
      expect(detail.cast.single.name, 'Keanu Reeves');
      expect(detail.runtimeLabel, '2h 16m');
      expect(detail.trailerKey, 'abc123');
      expect(detail.tagline, 'Welcome to the Real World.');
    });

    test('works without credits or videos', () {
      final detail = MovieDetail.fromJson({'id': 1, 'title': 'Bare'});
      expect(detail.cast, isEmpty);
      expect(detail.trailerKey, isNull);
      expect(detail.runtimeLabel, isNull);
    });
  });

  group('WatchlistItem', () {
    test('toMap / fromMap round trip', () {
      const movie = Movie(
        id: 10,
        title: 'Round Trip',
        posterPath: '/p.jpg',
        voteAverage: 6.5,
        releaseDate: '2020-01-01',
      );
      final item = WatchlistItem.fromMovie(movie, now: DateTime(2026, 12, 1));
      final map = item.toMap();
      expect(map['movieId'], 10);
      expect(map['status'], 'toWatch');
      expect(map['rating'], isNull);

      final back = WatchlistItem.fromMap(map);
      expect(back.movieId, 10);
      expect(back.title, 'Round Trip');
      expect(back.status, WatchStatus.toWatch);
      expect(back.addedAt, DateTime(2026, 12, 1));
      expect(back.toMovie().year, '2020');
    });

    test('unknown status falls back to toWatch', () {
      expect(WatchStatus.parse('???'), WatchStatus.toWatch);
      expect(WatchStatus.parse('watched'), WatchStatus.watched);
    });
  });
}
