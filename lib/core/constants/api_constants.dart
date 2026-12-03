/// Centralized API endpoint definitions and network timeouts.
abstract final class ApiConstants {
  /// Development live API base URL (HTTPS is not supported by the host).
  static const String baseUrl = 'http://ahmedlibrary.runasp.net';

  static const Duration connectTimeout = Duration(seconds: 15);
  static const Duration receiveTimeout = Duration(seconds: 15);
  static const Duration sendTimeout = Duration(seconds: 15);

  // Authentication routes (public)
  static const String login = '/api/Auth/login';
  static const String register = '/api/Auth/register';

  // Books CRUD routes (Bearer JWT protected)
  static const String books = '/api/Books';
  static String bookById(int id) => '/api/Books/$id';

  static const Set<String> publicAuthPaths = {login, register};
}
