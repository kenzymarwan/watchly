import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:watchly/core/app_exception.dart';
import 'package:watchly/services/tmdb_service.dart';

class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter(this.handler);

  final Future<ResponseBody> Function(RequestOptions options) handler;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) =>
      handler(options);

  @override
  void close({bool force = false}) {}
}

ResponseBody _json(String body, int status) => ResponseBody.fromString(
      body,
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );

TmdbService _service(
  Future<ResponseBody> Function(RequestOptions) handler, {
  String key = 'test-key',
}) {
  final dio = Dio(BaseOptions(baseUrl: 'https://example.test/3'))
    ..httpClientAdapter = _FakeAdapter(handler);
  return TmdbService(dio: dio, apiKey: key);
}

Future<AppException> _expectFailure(Future<Object?> future) async {
  try {
    await future;
  } on AppException catch (e) {
    return e;
  }
  fail('Expected an AppException');
}

void main() {
  test('parses a successful list response and sends the api key', () async {
    late RequestOptions seen;
    final service = _service((o) async {
      seen = o;
      return _json(
        '{"page":1,"total_pages":3,"results":[{"id":1,"title":"A"}]}',
        200,
      );
    });

    final page = await service.fetchList(MovieCategory.popular);

    expect(page.results.single.title, 'A');
    expect(page.hasMore, isTrue);
    expect(seen.path, '/movie/popular');
    expect(seen.queryParameters['api_key'], 'test-key');
  });

  test('search sends the query text', () async {
    late RequestOptions seen;
    final service = _service((o) async {
      seen = o;
      return _json('{"page":1,"total_pages":1,"results":[]}', 200);
    });

    final page = await service.search('matrix');

    expect(page.results, isEmpty);
    expect(seen.path, '/search/movie');
    expect(seen.queryParameters['query'], 'matrix');
  });

  test('missing API key -> config error, no network call', () async {
    var called = false;
    final service = _service((o) async {
      called = true;
      return _json('{}', 200);
    }, key: '');

    final error = await _expectFailure(service.fetchList(MovieCategory.trending));

    expect(error.type, AppErrorType.config);
    expect(error.canRetry, isFalse);
    expect(called, isFalse);
  });

  test('401 -> unauthorized', () async {
    final service = _service((o) async => _json('{}', 401));
    final error = await _expectFailure(service.fetchList(MovieCategory.popular));
    expect(error.type, AppErrorType.unauthorized);
  });

  test('404 -> notFound', () async {
    final service = _service((o) async => _json('{}', 404));
    final error = await _expectFailure(service.details(999));
    expect(error.type, AppErrorType.notFound);
  });

  test('500 -> server error that can be retried', () async {
    final service = _service((o) async => _json('{}', 500));
    final error = await _expectFailure(service.fetchList(MovieCategory.popular));
    expect(error.type, AppErrorType.server);
    expect(error.canRetry, isTrue);
  });

  test('timeout -> timeout error', () async {
    final service = _service((o) async {
      throw DioException(
        requestOptions: o,
        type: DioExceptionType.receiveTimeout,
      );
    });
    final error = await _expectFailure(service.fetchList(MovieCategory.popular));
    expect(error.type, AppErrorType.timeout);
  });

  test('no connection -> offline error', () async {
    final service = _service((o) async {
      throw DioException(
        requestOptions: o,
        type: DioExceptionType.connectionError,
      );
    });
    final error = await _expectFailure(service.fetchList(MovieCategory.popular));
    expect(error.type, AppErrorType.offline);
  });

  test('malformed JSON shape -> unknown error instead of a crash', () async {
    final service = _service((o) async => _json('{"results":[{"id":"x"}]}', 200));
    final error = await _expectFailure(service.fetchList(MovieCategory.popular));
    expect(error.type, AppErrorType.unknown);
  });
}
