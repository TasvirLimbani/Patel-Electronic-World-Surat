enum ApiErrorType {
  network,
  timeout,
  notFound,
  validation,
  blocked,
  server,
  parse,
  unknown,
}

/// A failure from the API, with a message that is safe to show to the user.
class ApiException implements Exception {
  const ApiException(this.message, {this.type = ApiErrorType.unknown, this.statusCode});

  final String message;
  final ApiErrorType type;
  final int? statusCode;

  bool get isNetwork => type == ApiErrorType.network || type == ApiErrorType.timeout;

  static String describe(Object error) {
    if (error is ApiException) return error.message;
    return 'Something went wrong. Please try again.';
  }

  @override
  String toString() => 'ApiException($type, $statusCode): $message';
}
