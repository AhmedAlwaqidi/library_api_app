import 'package:library_api_app/features/auth/domain/entities/auth_user.dart';

/// Response model for `POST /api/Auth/login`.
class AuthResponse {
  const AuthResponse({
    required this.token,
    required this.username,
    this.expiration,
  });

  final String token;
  final String username;
  final DateTime? expiration;

  factory AuthResponse.fromJson(
    Map<String, dynamic> json, {
    String? fallbackUsername,
  }) {
    final rawToken = (json['token'] ?? json['Token'] ?? '').toString().trim();
    if (rawToken.isEmpty) {
      throw const FormatException('Authentication token missing in response.');
    }

    final rawUsername = (json['username'] ?? json['Username'])
        ?.toString()
        .trim();
    final rawExpiration = (json['expiration'] ?? json['Expiration'])
        ?.toString()
        .trim();

    return AuthResponse(
      token: rawToken,
      username: (rawUsername != null && rawUsername.isNotEmpty)
          ? rawUsername
          : (fallbackUsername ?? ''),
      expiration: (rawExpiration != null && rawExpiration.isNotEmpty)
          ? DateTime.tryParse(rawExpiration)
          : null,
    );
  }

  AuthUser toEntity() {
    return AuthUser(username: username, token: token, expiration: expiration);
  }
}
