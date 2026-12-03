/// Request DTO matching `LoginDto` in the backend Swagger schema.
class LoginRequest {
  const LoginRequest({required this.username, required this.password});

  final String username;
  final String password;

  Map<String, dynamic> toJson() {
    return {'username': username.trim(), 'password': password};
  }
}
