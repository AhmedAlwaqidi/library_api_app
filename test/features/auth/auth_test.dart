import 'package:flutter_test/flutter_test.dart';
import 'package:get_storage/get_storage.dart';
import 'package:library_api_app/core/network/api_exception.dart';
import 'package:library_api_app/core/storage/token_storage_service.dart';
import 'package:library_api_app/features/auth/data/datasources/auth_remote_datasource.dart';
import 'package:library_api_app/features/auth/data/models/auth_response.dart';
import 'package:library_api_app/features/auth/data/models/login_request.dart';
import 'package:library_api_app/features/auth/data/models/register_request.dart';
import 'package:library_api_app/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:library_api_app/features/auth/domain/entities/auth_user.dart';
import 'package:library_api_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:library_api_app/features/auth/domain/usecases/get_current_user_usecase.dart';
import 'package:library_api_app/features/auth/domain/usecases/login_usecase.dart';
import 'package:library_api_app/features/auth/domain/usecases/logout_usecase.dart';
import 'package:library_api_app/features/auth/domain/usecases/register_usecase.dart';
import 'package:library_api_app/features/auth/presentation/controllers/auth_controller.dart';
import 'package:mocktail/mocktail.dart';

class _MockAuthRemoteDataSource extends Mock implements AuthRemoteDataSource {}

class _MockGetStorage extends Mock implements GetStorage {}

class _MockAuthRepository extends Mock implements AuthRepository {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    registerFallbackValue(const LoginRequest(username: '', password: ''));
    registerFallbackValue(
      const RegisterRequest(username: '', email: '', password: ''),
    );
  });

  group('AuthResponse', () {
    test('parses camelCase and PascalCase keys', () {
      final camel = AuthResponse.fromJson({
        'token': 'jwt-1',
        'username': 'alice',
        'expiration': '2030-01-01T00:00:00Z',
      });
      final pascal = AuthResponse.fromJson({
        'Token': 'jwt-2',
        'Username': 'bob',
        'Expiration': '2030-01-01T00:00:00Z',
      });

      expect(camel.token, 'jwt-1');
      expect(camel.username, 'alice');
      expect(pascal.token, 'jwt-2');
      expect(pascal.username, 'bob');
    });
  });

  group('AuthRepositoryImpl', () {
    late _MockAuthRemoteDataSource remote;
    late _MockGetStorage box;
    late Map<String, dynamic> store;
    late TokenStorageService tokenStorage;
    late AuthRepositoryImpl repository;

    setUp(() {
      remote = _MockAuthRemoteDataSource();
      box = _MockGetStorage();
      store = {};

      when(() => box.write(any(), any())).thenAnswer((inv) async {
        store[inv.positionalArguments[0] as String] =
            inv.positionalArguments[1];
      });
      when(() => box.remove(any())).thenAnswer((inv) async {
        store.remove(inv.positionalArguments[0] as String);
      });
      when(() => box.read<String>(any())).thenAnswer((inv) {
        final v = store[inv.positionalArguments[0] as String];
        return v is String ? v : null;
      });

      tokenStorage = TokenStorageService(storage: box);
      repository = AuthRepositoryImpl(
        remoteDataSource: remote,
        tokenStorage: tokenStorage,
      );
    });

    test('login persists token and returns AuthUser', () async {
      final expiry = DateTime.now().toUtc().add(const Duration(hours: 1));
      when(() => remote.login(any())).thenAnswer(
        (_) async => AuthResponse(
          token: 'jwt-valid',
          username: 'ahmed',
          expiration: expiry,
        ),
      );

      final user = await repository.login(
        username: 'ahmed',
        password: 'secret',
      );

      expect(user.username, 'ahmed');
      expect(user.token, 'jwt-valid');
      expect(tokenStorage.accessToken, 'jwt-valid');
      expect(tokenStorage.username, 'ahmed');
    });

    test('register returns message without saving a token', () async {
      when(() => remote.register(any()))
          .thenAnswer((_) async => 'User created successfully!');

      final message = await repository.register(
        username: 'ahmed',
        email: 'ahmed@example.com',
        password: 'Password1!',
      );

      expect(message, 'User created successfully!');
      expect(tokenStorage.hasToken, isFalse);
    });

    test(
      'getCurrentUser restores valid session and clears expired session',
      () async {
        final future = DateTime.now().toUtc().add(const Duration(hours: 1));
        await tokenStorage.saveSession(
          accessToken: 'jwt-live',
          username: 'ahmed',
          expiration: future,
        );
        final restored = await repository.getCurrentUser();
        expect(restored?.token, 'jwt-live');

        final past = DateTime.now().toUtc().subtract(
          const Duration(minutes: 1),
        );
        await tokenStorage.saveSession(
          accessToken: 'jwt-expired',
          username: 'ahmed',
          expiration: past,
        );
        final expired = await repository.getCurrentUser();
        expect(expired, isNull);
        expect(tokenStorage.hasToken, isFalse);
      },
    );

    test('logout clears persisted session', () async {
      await tokenStorage.saveSession(
        accessToken: 'jwt-live',
        username: 'ahmed',
      );
      await repository.logout();
      expect(tokenStorage.hasToken, isFalse);
    });
  });

  group('AuthController', () {
    late _MockAuthRepository repo;
    late AuthController controller;

    setUp(() {
      repo = _MockAuthRepository();
      controller = AuthController(
        loginUseCase: LoginUseCase(repo),
        registerUseCase: RegisterUseCase(repo),
        logoutUseCase: LogoutUseCase(repo),
        getCurrentUserUseCase: GetCurrentUserUseCase(repo),
      );
    });

    test(
      'login sets currentUser on success and errorMessage on failure',
      () async {
        when(() => repo.login(username: 'ahmed', password: 'good')).thenAnswer(
          (_) async => const AuthUser(username: 'ahmed', token: 'jwt-1'),
        );

        final ok = await controller.login(username: 'ahmed', password: 'good');
        expect(ok, isTrue);
        expect(controller.isAuthenticated, isTrue);
        expect(controller.errorMessage.value, isNull);

        when(() => repo.login(username: 'ahmed', password: 'bad')).thenThrow(
          const ApiException(
            message: 'Invalid username or password.',
            statusCode: 401,
          ),
        );

        final fail = await controller.login(username: 'ahmed', password: 'bad');
        expect(fail, isFalse);
        expect(controller.errorMessage.value, 'Invalid username or password.');
      },
    );

    test('register handles success and API validation errors', () async {
      when(
        () => repo.register(
          username: 'ahmed',
          email: 'ahmed@example.com',
          password: 'Password1!',
        ),
      ).thenAnswer((_) async => 'Registered!');

      final ok = await controller.register(
        username: 'ahmed',
        email: 'ahmed@example.com',
        password: 'Password1!',
      );
      expect(ok, isTrue);
      expect(controller.successMessage.value, 'Registered!');

      when(() => repo.register(username: 'bad', email: 'bad', password: '123'))
          .thenThrow(
            const ApiException(message: 'Email is invalid.', statusCode: 400),
          );

      final fail = await controller.register(
        username: 'bad',
        email: 'bad',
        password: '123',
      );
      expect(fail, isFalse);
      expect(controller.errorMessage.value, 'Email is invalid.');
    });

    test(
      'logout and handleUnauthorizedSession clear authenticated state',
      () async {
        when(() => repo.logout()).thenAnswer((_) async {});
        controller.currentUser.value = const AuthUser(
          username: 'ahmed',
          token: 't',
        );

        await controller.logout();
        expect(controller.isAuthenticated, isFalse);

        controller.currentUser.value = const AuthUser(
          username: 'ahmed',
          token: 't',
        );
        await controller.handleUnauthorizedSession();
        expect(controller.isAuthenticated, isFalse);
        expect(controller.errorMessage.value, contains('session has expired'));
      },
    );
  });
}
