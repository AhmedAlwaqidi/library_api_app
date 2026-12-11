import 'dart:async';
import 'dart:typed_data';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_storage/get_storage.dart';
import 'package:library_api_app/core/constants/api_constants.dart';
import 'package:library_api_app/core/constants/storage_keys.dart';
import 'package:library_api_app/core/network/network_service.dart';
import 'package:library_api_app/core/storage/token_storage_service.dart';
import 'package:library_api_app/features/books/domain/entities/sync_result.dart';
import 'package:library_api_app/features/books/domain/repositories/books_repository.dart';
import 'package:library_api_app/features/books/domain/usecases/sync_books_usecase.dart';
import 'package:library_api_app/features/books/presentation/controllers/sync_service.dart';
import 'package:mocktail/mocktail.dart';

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

class _MockBooksRepository extends Mock implements BooksRepository {}

class _MockGetStorage extends Mock implements GetStorage {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('NetworkService', () {
    late StreamController<List<ConnectivityResult>> connectivityController;

    setUp(() {
      connectivityController =
          StreamController<List<ConnectivityResult>>.broadcast();
    });

    tearDown(() async {
      await connectivityController.close();
    });

    test('reports offline when no network interface is available', () async {
      bool probeCalled = false;
      final service = NetworkService(
        onConnectivityChanged: connectivityController.stream,
        checkConnectivity: () async => [ConnectivityResult.none],
        reachabilityProbe: () async {
          probeCalled = true;
          return true;
        },
      );

      await service.init();

      expect(service.isOnline.value, isFalse);
      expect(service.connectionState.value, NetworkConnectionState.offline);
      expect(probeCalled, isFalse);

      await service.disposeService();
    });

    test(
      'distinguishes network interface present with unreachable server',
      () async {
        final service = NetworkService(
          onConnectivityChanged: connectivityController.stream,
          checkConnectivity: () async => [ConnectivityResult.wifi],
          reachabilityProbe: () async => false,
        );

        await service.init();

        expect(service.isOnline.value, isFalse);
        expect(
          service.connectionState.value,
          NetworkConnectionState.serverUnreachable,
        );

        await service.disposeService();
      },
    );

    test(
      'reports online when server responds to HEAD and handles 405 fallback',
      () async {
        final methods = <String>[];
        final dio = Dio(
          BaseOptions(
            baseUrl: ApiConstants.baseUrl,
            validateStatus: (_) => true,
          ),
        );
        dio.httpClientAdapter = _FakeHttpClientAdapter((options) async {
          methods.add(options.method);
          if (options.method == 'HEAD') {
            return ResponseBody.fromString('', 405);
          }
          if (options.method == 'GET') {
            return ResponseBody.fromString('', 401);
          }
          return ResponseBody.fromString('', 500);
        });

        final service = NetworkService(
          onConnectivityChanged: connectivityController.stream,
          checkConnectivity: () async => [ConnectivityResult.wifi],
          probeDio: dio,
        );

        await service.init();

        expect(methods, ['HEAD', 'GET']);
        expect(service.isOnline.value, isTrue);
        expect(service.connectionState.value, NetworkConnectionState.online);

        await service.disposeService();
      },
    );

    test('cancels connectivity subscription on dispose', () async {
      final service = NetworkService(
        onConnectivityChanged: connectivityController.stream,
        checkConnectivity: () async => [ConnectivityResult.wifi],
        reachabilityProbe: () async => true,
      );

      await service.init();
      expect(connectivityController.hasListener, isTrue);

      await service.disposeService();
      expect(connectivityController.hasListener, isFalse);
    });
  });

  group('SyncService auto-sync on connectivity transitions', () {
    late StreamController<List<ConnectivityResult>> connectivityController;
    late _MockBooksRepository mockRepo;
    late _MockGetStorage mockBox;
    late Map<String, dynamic> tokenStore;
    late TokenStorageService tokenStorage;
    late List<ConnectivityResult> currentInterface;
    late bool serverReachable;

    setUp(() {
      connectivityController =
          StreamController<List<ConnectivityResult>>.broadcast();
      mockRepo = _MockBooksRepository();
      mockBox = _MockGetStorage();
      tokenStore = {
        StorageKeys.accessToken: 'jwt-valid',
        StorageKeys.username: 'ahmed',
      };

      when(() => mockBox.read<String>(any())).thenAnswer((inv) {
        final value = tokenStore[inv.positionalArguments[0] as String];
        return value is String ? value : null;
      });
      tokenStorage = TokenStorageService(storage: mockBox);

      currentInterface = [ConnectivityResult.none];
      serverReachable = false;

      when(
        () => mockRepo.syncWithResult(),
      ).thenAnswer((_) async => SyncResult(timestamp: DateTime.now().toUtc()));
    });

    tearDown(() async {
      await connectivityController.close();
    });

    test('triggers one sync when transitioning offline -> online and ignores repeated online events', () async {
      final network = NetworkService(
        onConnectivityChanged: connectivityController.stream,
        checkConnectivity: () async => currentInterface,
        reachabilityProbe: () async => serverReachable,
        probeCooldown: Duration.zero,
      );
      await network.init();

      final syncService = SyncService(
        syncBooksUseCase: SyncBooksUseCase(mockRepo),
        networkService: network,
        tokenStorage: tokenStorage,
      );
      syncService.init();

      expect(network.isOnline.value, isFalse);
      verifyNever(() => mockRepo.syncWithResult());

      // Transition offline -> online
      currentInterface = [ConnectivityResult.wifi];
      serverReachable = true;
      connectivityController.add([ConnectivityResult.wifi]);
      await Future<void>.delayed(const Duration(milliseconds: 30));

      expect(network.isOnline.value, isTrue);
      verify(() => mockRepo.syncWithResult()).called(1);

      // Stay online on repeated interface event -> no duplicate sync
      connectivityController.add([ConnectivityResult.mobile]);
      await Future<void>.delayed(const Duration(milliseconds: 30));
      verifyNever(() => mockRepo.syncWithResult());

      syncService.onClose();
      await network.disposeService();
    });

    test('does not trigger sync while unauthenticated', () async {
      tokenStore.clear();
      final network = NetworkService(
        onConnectivityChanged: connectivityController.stream,
        checkConnectivity: () async => currentInterface,
        reachabilityProbe: () async => serverReachable,
        probeCooldown: Duration.zero,
      );
      await network.init();

      final syncService = SyncService(
        syncBooksUseCase: SyncBooksUseCase(mockRepo),
        networkService: network,
        tokenStorage: tokenStorage,
      );
      syncService.init();

      currentInterface = [ConnectivityResult.wifi];
      serverReachable = true;
      connectivityController.add([ConnectivityResult.wifi]);
      await Future<void>.delayed(const Duration(milliseconds: 30));

      verifyNever(() => mockRepo.syncWithResult());

      syncService.onClose();
      await network.disposeService();
    });
  });
}
