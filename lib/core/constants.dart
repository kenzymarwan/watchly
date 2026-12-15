/// Build-time configuration.
///
/// The TMDB key is injected at build time and is never committed:
///   flutter run --dart-define=TMDB_API_KEY=your_key
class Env {
  const Env._();

  static const String tmdbApiKey = String.fromEnvironment('TMDB_API_KEY');

  /// Agora App ID for video calls (--dart-define=AGORA_APP_ID=...).
  static const String agoraAppId = String.fromEnvironment('AGORA_APP_ID');
}

class ApiConfig {
  const ApiConfig._();

  static const String baseUrl = 'https://api.themoviedb.org/3';
  static const String imageBase = 'https://image.tmdb.org/t/p/';
  static const Duration timeout = Duration(seconds: 12);
}

/// Builds a full TMDB image URL, or null when the movie has no image.
String? tmdbImageUrl(String? path, {String size = 'w500'}) {
  if (path == null || path.isEmpty) return null;
  return '${ApiConfig.imageBase}$size$path';
}
