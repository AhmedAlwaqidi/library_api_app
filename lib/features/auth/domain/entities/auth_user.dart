/// Authenticated user domain entity backed by JWT session metadata.
class AuthUser {
  const AuthUser({
    required this.username,
    required this.token,
    this.expiration,
  });

  final String username;
  final String token;
  final DateTime? expiration;

  bool get isExpired {
    if (expiration == null) return false;
    return DateTime.now().toUtc().isAfter(expiration!.toUtc());
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AuthUser &&
        other.username == username &&
        other.token == token &&
        other.expiration == expiration;
  }

  @override
  int get hashCode => Object.hash(username, token, expiration);
}
