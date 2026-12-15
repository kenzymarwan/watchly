enum AppErrorType { offline, timeout, unauthorized, notFound, server, config, unknown }

/// A user-presentable error. Services translate low-level failures
/// (Dio, sockets, parsing) into this type so the UI never sees raw exceptions.
class AppException implements Exception {
  const AppException(this.type, this.message);

  final AppErrorType type;
  final String message;

  /// Retrying makes no sense for configuration or credential problems.
  bool get canRetry =>
      type != AppErrorType.config && type != AppErrorType.unauthorized;

  @override
  String toString() => 'AppException($type): $message';
}
