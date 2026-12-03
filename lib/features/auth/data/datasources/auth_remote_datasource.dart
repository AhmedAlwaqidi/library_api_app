import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:library_api_app/core/constants/api_constants.dart';
import 'package:library_api_app/core/network/api_error_handler.dart';
import 'package:library_api_app/core/network/api_exception.dart';
import 'package:library_api_app/features/auth/data/models/auth_response.dart';
import 'package:library_api_app/features/auth/data/models/login_request.dart';
import 'package:library_api_app/features/auth/data/models/register_request.dart';

/// Remote data source communicating with `/api/Auth/*` endpoints.
class AuthRemoteDataSource {
  const AuthRemoteDataSource(this._dio);

  final Dio _dio;

  Future<AuthResponse> login(LoginRequest request) async {
    try {
      final response = await _dio.post<dynamic>(
        ApiConstants.login,
        data: request.toJson(),
      );

      final map = _decodeToMap(response.data);
      return AuthResponse.fromJson(map, fallbackUsername: request.username);
    } on DioException catch (e) {
      throw ApiErrorHandler.handle(e);
    } on FormatException catch (e) {
      throw ApiException(message: e.message);
    } catch (e) {
      throw ApiErrorHandler.handle(e);
    }
  }

  Future<String> register(RegisterRequest request) async {
    try {
      final response = await _dio.post<dynamic>(
        ApiConstants.register,
        data: request.toJson(),
      );
      return _extractSuccessMessage(response.data);
    } on DioException catch (e) {
      throw ApiErrorHandler.handle(e);
    } catch (e) {
      throw ApiErrorHandler.handle(e);
    }
  }

  Map<String, dynamic> _decodeToMap(dynamic data) {
    if (data is Map<String, dynamic>) {
      return data;
    }
    if (data is Map) {
      return Map<String, dynamic>.from(data);
    }
    if (data is String && data.trim().isNotEmpty) {
      final decoded = jsonDecode(data);
      if (decoded is Map) {
        return Map<String, dynamic>.from(decoded);
      }
    }
    throw const FormatException('Unexpected authentication response format.');
  }

  String _extractSuccessMessage(dynamic data) {
    if (data is String && data.trim().isNotEmpty) {
      return data.trim();
    }
    if (data is Map) {
      final msg = data['message'] ?? data['Message'];
      if (msg != null && msg.toString().trim().isNotEmpty) {
        return msg.toString().trim();
      }
    }
    return 'Registration successful. You can now sign in.';
  }
}
