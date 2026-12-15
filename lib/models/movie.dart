/// A movie as returned by TMDB list/search endpoints.
class Movie {
  const Movie({
    required this.id,
    required this.title,
    this.overview = '',
    this.posterPath,
    this.backdropPath,
    this.voteAverage = 0,
    this.releaseDate,
  });

  factory Movie.fromJson(Map<String, dynamic> json) {
    return Movie(
      id: json['id'] as int,
      title: (json['title'] ?? json['name'] ?? '') as String,
      overview: (json['overview'] ?? '') as String,
      posterPath: json['poster_path'] as String?,
      backdropPath: json['backdrop_path'] as String?,
      voteAverage: (json['vote_average'] as num?)?.toDouble() ?? 0,
      releaseDate: json['release_date'] as String?,
    );
  }

  final int id;
  final String title;
  final String overview;
  final String? posterPath;
  final String? backdropPath;
  final double voteAverage;
  final String? releaseDate;

  String get year {
    final date = releaseDate;
    if (date == null || date.length < 4) return '—';
    return date.substring(0, 4);
  }
}

/// One page of paginated TMDB results.
class MoviePage {
  const MoviePage({
    required this.results,
    required this.page,
    required this.totalPages,
  });

  factory MoviePage.fromJson(Map<String, dynamic> json) {
    final list = (json['results'] as List<dynamic>? ?? const [])
        .map((e) => Movie.fromJson(e as Map<String, dynamic>))
        .toList();
    return MoviePage(
      results: list,
      page: json['page'] as int? ?? 1,
      totalPages: json['total_pages'] as int? ?? 1,
    );
  }

  final List<Movie> results;
  final int page;
  final int totalPages;

  bool get hasMore => page < totalPages;
}
