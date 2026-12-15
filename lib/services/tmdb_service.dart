import 'dart:io';

import 'package:dio/dio.dart';

import '../core/app_exception.dart';
import '../core/constants.dart';
import '../models/movie.dart';
import '../models/movie_detail.dart';

enum MovieCategory {
  trending('Trending', '/trending/movie/week'),
  popular('Popular', '/movie/popular'),
  topRated('Top Rated', '/movie/top_rated');

  const MovieCategory(this.label, this.path);
  final String label;
  final String path;
}

/// Thin client for The Movie Database (TMDB) v3 REST API.
///
/// Every public method either returns a typed model or throws an
/// [AppException] (offline / timeout / unauthorized / not found / server).
class TmdbService {
  TmdbService({Dio? dio, String? apiKey})
      : _apiKey = apiKey ?? Env.tmdbApiKey,
        _dio = dio ??
            Dio(
              BaseOptions(
                baseUrl: ApiConfig.baseUrl,
                connectTimeout: ApiConfig.timeout,
                receiveTimeout: ApiConfig.timeout,
                sendTimeout: ApiConfig.timeout,
              ),
            );

  final Dio _dio;
  final String _apiKey;

  Future<MoviePage> fetchList(MovieCategory category, {int page = 1}) {
    return _get(category.path, MoviePage.fromJson, query: {'page': page});
  }

  Future<MoviePage> search(String query, {int page = 1}) {
    return _get(
      '/search/movie',
      MoviePage.fromJson,
      query: {'query': query, 'page': page, 'include_adult': false},
    );
  }

  Future<MovieDetail> details(int movieId) {
    return _get(
      '/movie/$movieId',
      MovieDetail.fromJson,
      query: {'append_to_response': 'credits,videos'},
    );
  }

  Future<T> _get<T>(
    String path,
    T Function(Map<String, dynamic>) parse, {
    Map<String, dynamic>? query,
  }) async {
    if (_apiKey.isEmpty) {
      throw const AppException(
        AppErrorType.config,
        'TMDB API key is missing. Run the app with '
        '--dart-define=TMDB_API_KEY=your_key.',
      );
    }
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        path,
        queryParameters: {'api_key': _apiKey, 'language': 'en-US', ...?query},
      );
      final data = response.data;
      if (data == null) {
        throw const AppException(
          AppErrorType.server,
          'The server returned an empty response.',
        );
      }
      return parse(data);
    } on DioException catch (e) {
      throw mapDioError(e);
    } on AppException {
      rethrow;
    } catch (_) {
      // Malformed JSON / unexpected types while parsing.
      throw const AppException(
        AppErrorType.unknown,
        'Received unexpected data from the server.',
      );
    }
  }

  /// Visible for testing.
  static AppException mapDioError(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return const AppException(
          AppErrorType.timeout,
          'The request timed out. Please check your connection and try again.',
        );
      case DioExceptionType.connectionError:
        return const AppException(
          AppErrorType.offline,
          "You're offline. Check your internet connection and try again.",
        );
      case DioExceptionType.badResponse:
        final code = e.response?.statusCode ?? 0;
        if (code == 401) {
          return const AppException(
            AppErrorType.unauthorized,
            'The TMDB API key was rejected. Check your TMDB_API_KEY.',
          );
        }
        if (code == 404) {
          return const AppException(
            AppErrorType.notFound,
            'We could not find what you were looking for.',
          );
        }
        return AppException(
          AppErrorType.server,
          'The server had a problem (HTTP $code). Please try again later.',
        );
      case DioExceptionType.cancel:
      case DioExceptionType.badCertificate:
      case DioExceptionType.unknown:
      default:        if (e.error is SocketException) {
          return const AppException(
            AppErrorType.offline,
            "You're offline. Check your internet connection and try again.",
          );
        }
        return const AppException(
          AppErrorType.unknown,
          'Something went wrong. Please try again.',
        );
    }
  }
}
