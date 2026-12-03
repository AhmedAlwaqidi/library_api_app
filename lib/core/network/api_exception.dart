/// Typed application exception representing an API or network failure.
class ApiException implements Exception {
  const ApiException({
    required this.message,
    this.statusCode,
    this.validationErrors = const [],
    this.isNetworkError = false,
  });

  final String message;
  final int? statusCode;
  final List<String> validationErrors;
  final bool isNetworkError;

  bool get isUnauthorized => statusCode == 401;
  bool get isForbidden => statusCode == 403;
  bool get isNotFound => statusCode == 404;

  @override
  String toString() => message;
}
