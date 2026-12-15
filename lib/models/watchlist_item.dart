import 'package:cloud_firestore/cloud_firestore.dart';

import 'movie.dart';

enum WatchStatus {
  toWatch('To watch'),
  watched('Watched');

  const WatchStatus(this.label);
  final String label;

  static WatchStatus parse(String? value) => WatchStatus.values.firstWhere(
        (s) => s.name == value,
        orElse: () => WatchStatus.toWatch,
      );
}

/// A movie saved in `users/{uid}/watchlist/{movieId}`.
class WatchlistItem {
  const WatchlistItem({
    required this.movieId,
    required this.title,
    required this.addedAt,
    this.posterPath,
    this.voteAverage = 0,
    this.releaseDate,
    this.status = WatchStatus.toWatch,
    this.rating,
  });

  factory WatchlistItem.fromMovie(Movie movie, {DateTime? now}) {
    return WatchlistItem(
      movieId: movie.id,
      title: movie.title,
      posterPath: movie.posterPath,
      voteAverage: movie.voteAverage,
      releaseDate: movie.releaseDate,
      addedAt: now ?? DateTime.now(),
    );
  }

  factory WatchlistItem.fromMap(Map<String, dynamic> data) {
    return WatchlistItem(
      movieId: (data['movieId'] as num).toInt(),
      title: (data['title'] ?? '') as String,
      posterPath: data['posterPath'] as String?,
      voteAverage: (data['voteAverage'] as num?)?.toDouble() ?? 0,
      releaseDate: data['releaseDate'] as String?,
      status: WatchStatus.parse(data['status'] as String?),
      rating: (data['rating'] as num?)?.toInt(),
      addedAt: (data['addedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  final int movieId;
  final String title;
  final String? posterPath;
  final double voteAverage;
  final String? releaseDate;
  final WatchStatus status;

  /// Personal rating from 1 to 5, or null when unrated.
  final int? rating;
  final DateTime addedAt;

  Map<String, dynamic> toMap() => {
        'movieId': movieId,
        'title': title,
        'posterPath': posterPath,
        'voteAverage': voteAverage,
        'releaseDate': releaseDate,
        'status': status.name,
        'rating': rating,
        'addedAt': Timestamp.fromDate(addedAt),
      };

  Movie toMovie() => Movie(
        id: movieId,
        title: title,
        posterPath: posterPath,
        voteAverage: voteAverage,
        releaseDate: releaseDate,
      );
}
