import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_storage/get_storage.dart';
import 'package:library_api_app/core/constants/api_constants.dart';
import 'package:library_api_app/core/constants/storage_keys.dart';
import 'package:library_api_app/core/network/api_error_handler.dart';
import 'package:library_api_app/core/network/api_exception.dart';
import 'package:library_api_app/core/network/auth_interceptor.dart';
import 'package:library_api_app/core/storage/token_storage_service.dart';
import 'package:mocktail/mocktail.dart';

class _MockGetStorage extends Mock implements GetStorage {}

class _FakeHttpClientAdapter implements HttpClientAdapter {
  _FakeHttpClientAdapter(this.handler);

  final Future<ResponseBody> Function(RequestOptions options) handler;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) => handler(options);

  @override
  void close({bool force = false}) {}
}

void main() {
  group('TokenStorageService', () {
    late _MockGetStorage mockBox;
    late Map<String, dynamic> store;
    late TokenStorageService storage;

    setUp(() {
      mockBox = _MockGetStorage();
      store = {};

      when(() => mockBox.write(any(), any())).thenAnswer((inv) async {
        store[inv.positionalArguments[0] as String] =
            inv.positionalArguments[1];
      });
      when(() => mockBox.remove(any())).thenAnswer((inv) async {
        store.remove(inv.positionalArguments[0] as String);
      });
      when(() => mockBox.read<String>(any())).thenAnswer((inv) {
        final value = store[inv.positionalArguments[0] as String];
        return value is String ? value : null;
      });

      storage = TokenStorageService(storage: mockBox);
    });

    test(
      'saves and reads session metadata without storing passwords',
      () async {
        final expiry = DateTime.now().toUtc().add(const Duration(hours: 2));
        await storage.saveSession(
          accessToken: 'jwt-123',
          username: 'ahmed',
          expiration: expiry,
        );

        expect(storage.accessToken, 'jwt-123');
        expect(storage.username, 'ahmed');
        expect(storage.hasToken, isTrue);
        expect(storage.isTokenExpired, isFalse);
        expect(store.containsKey('password'), isFalse);
      },
    );

    test('detects expired token and clears session completely', () async {
      final past = DateTime.now().toUtc().subtract(const Duration(minutes: 5));
      await storage.saveSession(
        accessToken: 'jwt-old',
        username: 'ahmed',
        expiration: past,
      );

      expect(storage.isTokenExpired, isTrue);

      await storage.clearSession();
      expect(storage.hasToken, isFalse);
      expect(storage.accessToken, isNull);
      expect(storage.username, isNull);
      expect(storage.tokenExpiration, isNull);
    });
  });

  group('AuthInterceptor', () {
    late _MockGetStorage mockBox;
    late Map<String, dynamic> store;
    late TokenStorageService storage;

    setUp(() {
      mockBox = _MockGetStorage();
      store = {StorageKeys.accessToken: 'jwt-secret-token'};

      when(() => mockBox.remove(any())).thenAnswer((inv) async {
        store.remove(inv.positionalArguments[0] as String);
      });
      when(() => mockBox.read<String>(any())).thenAnswer((inv) {
        final value = store[inv.positionalArguments[0] as String];
        return value is String ? value : null;
      });

      storage = TokenStorageService(storage: mockBox);
    });

    test('injects Bearer token on protected endpoints', () async {
      String? capturedAuthHeader;
      final dio = Dio(BaseOptions(baseUrl: ApiConstants.baseUrl));
      dio.httpClientAdapter = _FakeHttpClientAdapter((options) async {
        capturedAuthHeader = options.headers['Authorization'] as String?;
        return ResponseBody.fromString('[]', 200);
      });
      dio.interceptors.add(AuthInterceptor(tokenStorage: storage));

      await dio.get<dynamic>(ApiConstants.books);
      expect(capturedAuthHeader, 'Bearer jwt-secret-token');
    });

    test(
      'does not attach Authorization header on public auth routes',
      () async {
        String? capturedAuthHeader;
        final dio = Dio(BaseOptions(baseUrl: ApiConstants.baseUrl));
        dio.httpClientAdapter = _FakeHttpClientAdapter((options) async {
          capturedAuthHeader = options.headers['Authorization'] as String?;
          return ResponseBody.fromString('{"token":"t"}', 200);
        });
        dio.interceptors.add(AuthInterceptor(tokenStorage: storage));

        await dio.post<dynamic>(
          ApiConstants.login,
          data: {'username': 'u', 'password': 'p'},
        );
        expect(capturedAuthHeader, isNull);
      },
    );

    test(
      'does not attach Authorization header when token is missing',
      () async {
        store.clear();
        String? capturedAuthHeader;
        final dio = Dio(BaseOptions(baseUrl: ApiConstants.baseUrl));
        dio.httpClientAdapter = _FakeHttpClientAdapter((options) async {
          capturedAuthHeader = options.headers['Authorization'] as String?;
          return ResponseBody.fromString('', 401);
        });
        dio.interceptors.add(AuthInterceptor(tokenStorage: storage));

        await expectLater(
          () => dio.get<dynamic>(ApiConstants.books),
          throwsA(isA<DioException>()),
        );
        expect(capturedAuthHeader, isNull);
      },
    );

    test(
      'handles 401 on protected endpoint once even on concurrent requests',
      () async {
        int unauthorizedCalls = 0;
        final dio = Dio(BaseOptions(baseUrl: ApiConstants.baseUrl));
        dio.httpClientAdapter = _FakeHttpClientAdapter((options) async {
          await Future<void>.delayed(const Duration(milliseconds: 10));
          return ResponseBody.fromString('', 401);
        });
        dio.interceptors.add(
          AuthInterceptor(
            tokenStorage: storage,
            onUnauthorized: () async {
              unauthorizedCalls++;
              await Future<void>.delayed(const Duration(milliseconds: 20));
            },
          ),
        );

        await Future.wait([
          expectLater(
            dio.get<dynamic>(ApiConstants.books),
            throwsA(isA<DioException>()),
          ),
          expectLater(
            dio.get<dynamic>(ApiConstants.books),
            throwsA(isA<DioException>()),
          ),
        ]);

        expect(storage.hasToken, isFalse);
        expect(unauthorizedCalls, 1);
      },
    );

    test(
      'does not trigger session clear on 401 from /api/Auth/login',
      () async {
        int unauthorizedCalls = 0;
        final dio = Dio(BaseOptions(baseUrl: ApiConstants.baseUrl));
        dio.httpClientAdapter = _FakeHttpClientAdapter(
          (options) async =>
              ResponseBody.fromString('Invalid username or password.', 401),
        );
        dio.interceptors.add(
          AuthInterceptor(
            tokenStorage: storage,
            onUnauthorized: () async => unauthorizedCalls++,
          ),
        );

        await expectLater(
          () => dio.post<dynamic>(
            ApiConstants.login,
            data: {'username': 'u', 'password': 'bad'},
          ),
          throwsA(isA<DioException>()),
        );

        expect(storage.hasToken, isTrue);
        expect(unauthorizedCalls, 0);
      },
    );
  });

  group('ApiErrorHandler', () {
    RequestOptions req() => RequestOptions(path: '/api/test');

    test('handles timeout and connection errors', () {
      final timeout = ApiErrorHandler.handle(
        DioException(
          requestOptions: req(),
          type: DioExceptionType.connectionTimeout,
        ),
      );
      final conn = ApiErrorHandler.handle(
        DioException(
          requestOptions: req(),
          type: DioExceptionType.connectionError,
        ),
      );

      expect(timeout.isNetworkError, isTrue);
      expect(timeout.message, contains('timed out'));
      expect(conn.isNetworkError, isTrue);
      expect(conn.message, contains('Unable to reach'));
    });

    test('parses ASP.NET ProblemDetails with validation errors', () {
      final ex = ApiErrorHandler.handle(
        DioException(
          requestOptions: req(),
          type: DioExceptionType.badResponse,
          response: Response<dynamic>(
            requestOptions: req(),
            statusCode: 400,
            data: {
              'title': 'One or more validation errors occurred.',
              'status': 400,
              'errors': {
                'Title': ['The Title field is required.'],
                'Author': ['The Author field is required.'],
              },
            },
          ),
        ),
      );

      expect(ex, isA<ApiException>());
      expect(ex.statusCode, 400);
      expect(ex.validationErrors, hasLength(2));
      expect(ex.message, contains('The Title field is required.'));
    });

    test('parses ASP.NET Identity error arrays from /api/Auth/register', () {
      final payload = jsonDecode(
        '[{"code":"InvalidUserName","description":"Username is invalid."},'
        '{"code":"InvalidEmail","description":"Email is invalid."}]',
      );
      final ex = ApiErrorHandler.handle(
        DioException(
          requestOptions: req(),
          type: DioExceptionType.badResponse,
          response: Response<dynamic>(
            requestOptions: req(),
            statusCode: 400,
            data: payload,
          ),
        ),
      );

      expect(ex.statusCode, 400);
      expect(ex.validationErrors, [
        'Username is invalid.',
        'Email is invalid.',
      ]);
      expect(ex.message, contains('Username is invalid.'));
    });

    test('parses plain-text 401 from /api/Auth/login', () {
      final ex = ApiErrorHandler.handle(
        DioException(
          requestOptions: req(),
          type: DioExceptionType.badResponse,
          response: Response<dynamic>(
            requestOptions: req(),
            statusCode: 401,
            data: 'Invalid username or password.',
          ),
        ),
      );

      expect(ex.isUnauthorized, isTrue);
      expect(ex.message, 'Invalid username or password.');
    });

    test('provides fallback message for empty 401', () {
      final ex = ApiErrorHandler.handle(
        DioException(
          requestOptions: req(),
          type: DioExceptionType.badResponse,
          response: Response<dynamic>(
            requestOptions: req(),
            statusCode: 401,
            data: '',
          ),
        ),
      );

      expect(ex.isUnauthorized, isTrue);
      expect(ex.message, contains('session has expired'));
    });
  });
}
