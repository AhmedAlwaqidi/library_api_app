import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:library_api_app/core/network/api_exception.dart';

/// Translates [DioException] and backend payloads into user-friendly [ApiException]s.
abstract final class ApiErrorHandler {
  static ApiException handle(Object error) {
    if (error is ApiException) {
      return error;
    }
    if (error is DioException) {
      return _fromDioException(error);
    }
    return const ApiException(
      message: 'An unexpected error occurred. Please try again.',
    );
  }

  static ApiException _fromDioException(DioException error) {
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.transformTimeout:
        return const ApiException(
          message:
              'Connection timed out. Please check your internet and retry.',
          isNetworkError: true,
        );
      case DioExceptionType.connectionError:
        return const ApiException(
          message:
              'Unable to reach the server. Check your internet connection.',
          isNetworkError: true,
        );
      case DioExceptionType.badCertificate:
        return const ApiException(
          message: 'Secure connection to the server failed.',
          isNetworkError: true,
        );
      case DioExceptionType.cancel:
        return const ApiException(message: 'Request was cancelled.');
      case DioExceptionType.badResponse:
        return _fromResponse(error.response);
      case DioExceptionType.unknown:
        return const ApiException(
          message: 'Network error occurred. Please try again.',
          isNetworkError: true,
        );
    }
  }

  static ApiException _fromResponse(Response<dynamic>? response) {
    final statusCode = response?.statusCode;
    final parsed = _parsePayload(response?.data);

    if (parsed.message != null && parsed.message!.isNotEmpty) {
      return ApiException(
        message: parsed.message!,
        statusCode: statusCode,
        validationErrors: parsed.errors,
      );
    }

    return ApiException(
      message: _defaultMessageForStatus(statusCode),
      statusCode: statusCode,
      validationErrors: parsed.errors,
    );
  }

  static ({String? message, List<String> errors}) _parsePayload(dynamic data) {
    if (data == null) {
      return (message: null, errors: const []);
    }

    if (data is String) {
      final trimmed = data.trim();
      if (trimmed.isEmpty) {
        return (message: null, errors: const []);
      }
      // Attempt JSON decode in case server returned text/plain JSON.
      if (trimmed.startsWith('{') || trimmed.startsWith('[')) {
        try {
          return _parsePayload(jsonDecode(trimmed));
        } catch (_) {
          // Fall through and return raw plain-text message safely.
        }
      }
      return (message: trimmed, errors: const []);
    }

    // ASP.NET Identity error array: [{"code": "...", "description": "..."}]
    if (data is List) {
      final messages = <String>[];
      for (final item in data) {
        if (item is Map) {
          final desc =
              item['description'] ?? item['Description'] ?? item['message'];
          if (desc != null && desc.toString().trim().isNotEmpty) {
            messages.add(desc.toString().trim());
          }
        } else if (item != null && item.toString().trim().isNotEmpty) {
          messages.add(item.toString().trim());
        }
      }
      if (messages.isNotEmpty) {
        return (message: messages.join('\n'), errors: messages);
      }
      return (message: null, errors: const []);
    }

    if (data is Map) {
      final errors = _extractProblemDetailsErrors(data);
      final detail = _readString(data, ['detail', 'Detail']);
      final title = _readString(data, ['title', 'Title']);
      final message = _readString(data, [
        'message',
        'Message',
        'error',
        'Error',
      ]);

      if (errors.isNotEmpty) {
        return (message: errors.join('\n'), errors: errors);
      }
      if (detail != null) {
        return (message: detail, errors: const []);
      }
      if (message != null) {
        return (message: message, errors: const []);
      }
      if (title != null) {
        return (message: title, errors: const []);
      }
    }

    return (message: null, errors: const []);
  }

  static List<String> _extractProblemDetailsErrors(Map<dynamic, dynamic> data) {
    final rawErrors = data['errors'] ?? data['Errors'];
    final collected = <String>[];

    if (rawErrors is Map) {
      for (final value in rawErrors.values) {
        if (value is List) {
          for (final entry in value) {
            final text = entry?.toString().trim();
            if (text != null && text.isNotEmpty) {
              collected.add(text);
            }
          }
        } else if (value != null && value.toString().trim().isNotEmpty) {
          collected.add(value.toString().trim());
        }
      }
    } else if (rawErrors is List) {
      for (final entry in rawErrors) {
        final text = entry?.toString().trim();
        if (text != null && text.isNotEmpty) {
          collected.add(text);
        }
      }
    }

    return collected;
  }

  static String? _readString(Map<dynamic, dynamic> map, List<String> keys) {
    for (final key in keys) {
      final value = map[key];
      if (value is String && value.trim().isNotEmpty) {
        return value.trim();
      }
    }
    return null;
  }

  static String _defaultMessageForStatus(int? statusCode) {
    switch (statusCode) {
      case 400:
        return 'Invalid request. Please check your input.';
      case 401:
        return 'Your session has expired. Please sign in again.';
      case 403:
        return 'You do not have permission to perform this action.';
      case 404:
        return 'The requested resource was not found.';
      case 409:
        return 'A conflict occurred while processing your request.';
      case 422:
        return 'Validation failed. Please review your input.';
      case 500:
      case 502:
      case 503:
        return 'Server error. Please try again later.';
      default:
        return 'Request failed${statusCode != null ? ' (HTTP $statusCode)' : ''}.';
    }
  }
}
