/// Request DTO matching `RegisterDto` in the backend Swagger schema.
class RegisterRequest {
  const RegisterRequest({
    required this.username,
    required this.email,
    required this.password,
  });

  final String username;
  final String email;
  final String password;

  Map<String, dynamic> toJson() {
    return {
      'username': username.trim(),
      'email': email.trim(),
      'password': password,
    };
  }
}
