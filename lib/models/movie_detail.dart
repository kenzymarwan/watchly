import 'movie.dart';

class CastMember {
  const CastMember({
    required this.id,
    required this.name,
    this.character,
    this.profilePath,
  });

  factory CastMember.fromJson(Map<String, dynamic> json) {
    return CastMember(
      id: json['id'] as int,
      name: (json['name'] ?? '') as String,
      character: json['character'] as String?,
      profilePath: json['profile_path'] as String?,
    );
  }

  final int id;
  final String name;
  final String? character;
  final String? profilePath;
}

/// Full movie details, fetched with `append_to_response=credits,videos`.
class MovieDetail {
  const MovieDetail({
    required this.movie,
    this.runtime,
    this.tagline,
    this.genres = const [],
    this.cast = const [],
    this.trailerKey,
  });

  factory MovieDetail.fromJson(Map<String, dynamic> json) {
    final genres = (json['genres'] as List<dynamic>? ?? const [])
        .map((g) => (g as Map<String, dynamic>)['name'] as String)
        .toList();

    final credits = json['credits'] as Map<String, dynamic>?;
    final cast = ((credits?['cast'] as List<dynamic>?) ?? const [])
        .take(15)
        .map((c) => CastMember.fromJson(c as Map<String, dynamic>))
        .toList();

    final videos = ((json['videos'] as Map<String, dynamic>?)?['results']
            as List<dynamic>?) ??
        const [];
    String? trailer;
    for (final v in videos) {
      final video = v as Map<String, dynamic>;
      if (video['site'] == 'YouTube' && video['type'] == 'Trailer') {
        trailer = video['key'] as String?;
        break;
      }
    }

    final tagline = json['tagline'] as String?;
    return MovieDetail(
      movie: Movie.fromJson(json),
      runtime: json['runtime'] as int?,
      tagline: (tagline == null || tagline.isEmpty) ? null : tagline,
      genres: genres,
      cast: cast,
      trailerKey: trailer,
    );
  }

  final Movie movie;
  final int? runtime;
  final String? tagline;
  final List<String> genres;
  final List<CastMember> cast;
  final String? trailerKey;

  String? get runtimeLabel {
    final r = runtime;
    if (r == null || r <= 0) return null;
    final h = r ~/ 60;
    final m = r % 60;
    return h > 0 ? '${h}h ${m}m' : '${m}m';
  }
}
