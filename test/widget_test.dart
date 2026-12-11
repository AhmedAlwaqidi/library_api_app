import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:library_api_app/app/app.dart';
import 'package:library_api_app/app/routes/app_routes.dart';
import 'package:library_api_app/core/constants/storage_keys.dart';
import 'package:library_api_app/core/network/api_exception.dart';
import 'package:library_api_app/core/network/network_service.dart';
import 'package:library_api_app/core/storage/token_storage_service.dart';
import 'package:library_api_app/features/auth/domain/entities/auth_user.dart';
import 'package:library_api_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:library_api_app/features/auth/domain/usecases/get_current_user_usecase.dart';
import 'package:library_api_app/features/auth/domain/usecases/login_usecase.dart';
import 'package:library_api_app/features/auth/domain/usecases/logout_usecase.dart';
import 'package:library_api_app/features/auth/domain/usecases/register_usecase.dart';
import 'package:library_api_app/features/auth/presentation/controllers/auth_controller.dart';
import 'package:library_api_app/features/books/domain/entities/book.dart';
import 'package:library_api_app/features/books/domain/entities/sync_result.dart';
import 'package:library_api_app/features/books/domain/entities/sync_stats.dart';
import 'package:library_api_app/features/books/domain/entities/sync_status.dart';
import 'package:library_api_app/features/books/domain/repositories/books_repository.dart';
import 'package:library_api_app/features/books/domain/usecases/create_book_usecase.dart';
import 'package:library_api_app/features/books/domain/usecases/delete_book_permanently_usecase.dart';
import 'package:library_api_app/features/books/domain/usecases/delete_book_usecase.dart';
import 'package:library_api_app/features/books/domain/usecases/get_all_local_books_usecase.dart';
import 'package:library_api_app/features/books/domain/usecases/get_book_by_id_usecase.dart';
import 'package:library_api_app/features/books/domain/usecases/get_books_usecase.dart';
import 'package:library_api_app/features/books/domain/usecases/get_sync_stats_usecase.dart';
import 'package:library_api_app/features/books/domain/usecases/remove_book_locally_usecase.dart';
import 'package:library_api_app/features/books/domain/usecases/sync_books_usecase.dart';
import 'package:library_api_app/features/books/domain/usecases/update_book_usecase.dart';
import 'package:library_api_app/features/books/presentation/controllers/books_controller.dart';
import 'package:library_api_app/features/books/presentation/controllers/sync_service.dart';
import 'package:mocktail/mocktail.dart';

class _MockAuthRepository extends Mock implements AuthRepository {}

class _MockBooksRepository extends Mock implements BooksRepository {}

class _MockGetStorage extends Mock implements GetStorage {}

void main() {
  late _MockAuthRepository mockAuthRepo;
  late _MockBooksRepository mockBooksRepo;
  late StreamController<List<ConnectivityResult>> connectivityController;
  late NetworkService networkService;
  late SyncService syncService;
  late List<ConnectivityResult> interfaceState;
  late bool reachableState;

  setUpAll(() {
    registerFallbackValue(
      const Book(title: '', author: '', publicationYear: 2024),
    );
  });

  setUp(() async {
    Get.reset();
    mockAuthRepo = _MockAuthRepository();
    mockBooksRepo = _MockBooksRepository();
    connectivityController =
        StreamController<List<ConnectivityResult>>.broadcast();
    interfaceState = [ConnectivityResult.wifi];
    reachableState = true;

    final mockBox = _MockGetStorage();
    when(() => mockBox.read<String>(any())).thenAnswer((inv) {
      final key = inv.positionalArguments[0] as String;
      if (key == StorageKeys.accessToken) return 'jwt-valid';
      if (key == StorageKeys.username) return 'ahmed';
      return null;
    });
    final tokenStorage = TokenStorageService(storage: mockBox);

    networkService = NetworkService(
      onConnectivityChanged: connectivityController.stream,
      checkConnectivity: () async => interfaceState,
      reachabilityProbe: () async => reachableState,
      probeCooldown: Duration.zero,
    );
    await networkService.init();

    when(() => mockBooksRepo.getAllLocalRecords())
        .thenAnswer((_) async => const []);
    when(() => mockBooksRepo.getSyncStats())
        .thenAnswer((_) async => const SyncStats());
    when(() => mockBooksRepo.syncWithResult())
        .thenAnswer((_) async => SyncResult(timestamp: DateTime.now().toUtc()));

    syncService = SyncService(
      syncBooksUseCase: SyncBooksUseCase(mockBooksRepo),
      networkService: networkService,
      tokenStorage: tokenStorage,
    );
    syncService.init();

    Get.put<TokenStorageService>(tokenStorage, permanent: true);
    Get.put<NetworkService>(networkService, permanent: true);
    Get.put<SyncService>(syncService, permanent: true);
    Get.put<AuthRepository>(mockAuthRepo, permanent: true);
    Get.put<AuthController>(
      AuthController(
        loginUseCase: LoginUseCase(mockAuthRepo),
        registerUseCase: RegisterUseCase(mockAuthRepo),
        logoutUseCase: LogoutUseCase(mockAuthRepo),
        getCurrentUserUseCase: GetCurrentUserUseCase(mockAuthRepo),
      ),
      permanent: true,
    );
    Get.put<BooksRepository>(mockBooksRepo, permanent: true);
    Get.lazyPut<BooksController>(
      () => BooksController(
        getBooksUseCase: GetBooksUseCase(mockBooksRepo),
        getBookByIdUseCase: GetBookByIdUseCase(mockBooksRepo),
        createBookUseCase: CreateBookUseCase(mockBooksRepo),
        updateBookUseCase: UpdateBookUseCase(mockBooksRepo),
        deleteBookUseCase: DeleteBookUseCase(mockBooksRepo),
        getAllLocalBooksUseCase: GetAllLocalBooksUseCase(mockBooksRepo),
        getSyncStatsUseCase: GetSyncStatsUseCase(mockBooksRepo),
        syncBooksUseCase: SyncBooksUseCase(mockBooksRepo),
        removeBookLocallyUseCase: RemoveBookLocallyUseCase(mockBooksRepo),
        deleteBookPermanentlyUseCase: DeleteBookPermanentlyUseCase(
          mockBooksRepo,
        ),
        networkService: networkService,
        syncService: syncService,
      ),
      fenix: true,
    );
  });

  Future<void> disposeApp(WidgetTester tester) async {
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    await networkService.disposeService();
    await connectivityController.close();
    Get.reset();
  }

  testWidgets('Login form validates inputs and navigates on valid login', (
    tester,
  ) async {
    when(() => mockAuthRepo.login(username: 'ahmed', password: 'Password1!'))
        .thenAnswer(
          (_) async => const AuthUser(username: 'ahmed', token: 'jwt-valid'),
        );
    when(() => mockBooksRepo.getBooks()).thenAnswer((_) async => const []);

    await tester.pumpWidget(const LibraryApp(initialRoute: AppRoutes.login));
    await tester.pumpAndSettle();

    expect(find.text('Welcome Back'), findsOneWidget);

    await tester.tap(find.text('Sign In'));
    await tester.pumpAndSettle();

    expect(find.text('Username is required.'), findsOneWidget);
    expect(find.text('Password is required.'), findsOneWidget);

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'ahmed');
    await tester.enterText(fields.at(1), 'Password1!');
    await tester.tap(find.text('Sign In'));
    await tester.pumpAndSettle();

    expect(find.text('Library Books'), findsOneWidget);
    expect(find.text('No Books Yet'), findsOneWidget);

    await disposeApp(tester);
  });

  testWidgets('Register form validates confirm password mismatch', (
    tester,
  ) async {
    await tester.pumpWidget(const LibraryApp(initialRoute: AppRoutes.register));
    await tester.pumpAndSettle();

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'ahmed1');
    await tester.enterText(fields.at(1), 'ahmed@example.com');
    await tester.enterText(fields.at(2), 'Password1!');
    await tester.enterText(fields.at(3), 'Different1!');

    await tester.tap(find.widgetWithText(ElevatedButton, 'Create Account'));
    await tester.pumpAndSettle();

    expect(find.text('Passwords do not match.'), findsOneWidget);

    await disposeApp(tester);
  });

  testWidgets('AuthGuardMiddleware blocks /books when unauthenticated', (
    tester,
  ) async {
    await tester.pumpWidget(const LibraryApp(initialRoute: AppRoutes.books));
    await tester.pumpAndSettle();

    expect(find.text('Welcome Back'), findsOneWidget);

    await disposeApp(tester);
  });

  testWidgets(
    'GlobalConnectionBanner reacts to offline, server unreachable, and online states',
    (tester) async {
      when(() => mockBooksRepo.getBooks()).thenAnswer((_) async => const []);

      await tester.pumpWidget(const LibraryApp(initialRoute: AppRoutes.login));
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Offline mode — changes are saved locally and queued to sync.',
        ),
        findsNothing,
      );

      // Go offline
      interfaceState = [ConnectivityResult.none];
      reachableState = false;
      connectivityController.add([ConnectivityResult.none]);
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Offline mode — changes are saved locally and queued to sync.',
        ),
        findsOneWidget,
      );

      // Network interface up, server unreachable
      interfaceState = [ConnectivityResult.wifi];
      reachableState = false;
      connectivityController.add([ConnectivityResult.wifi]);
      await tester.pumpAndSettle();

      expect(
        find.text('Server unreachable — working from local storage.'),
        findsOneWidget,
      );

      // Back online
      reachableState = true;
      connectivityController.add([ConnectivityResult.wifi]);
      await tester.pumpAndSettle();

      expect(
        find.text('Server unreachable — working from local storage.'),
        findsNothing,
      );

      await disposeApp(tester);
    },
  );

  testWidgets(
    'BooksPage shows stats, sync badges, offline CRUD, and both dual-delete choices',
    (tester) async {
      Get.find<AuthController>().currentUser.value = const AuthUser(
        username: 'ahmed',
        token: 'jwt-valid',
      );

      // Start offline so offline CRUD and pending states stay visible.
      interfaceState = [ConnectivityResult.none];
      reachableState = false;
      await networkService.checkReachability(force: true);

      final localRecords = <Book>[
        const Book(
          id: 1,
          localId: 'srv-1',
          title: 'Clean Architecture',
          author: 'Robert Martin',
          publicationYear: 2017,
          syncStatus: SyncStatus.synced,
        ),
        const Book(
          id: 2,
          localId: 'srv-2',
          title: 'Refactoring',
          author: 'Martin Fowler',
          publicationYear: 2018,
          syncStatus: SyncStatus.pendingUpdate,
        ),
      ];

      when(() => mockBooksRepo.getBooks()).thenAnswer(
        (_) async => localRecords
            .where((b) => b.syncStatus != SyncStatus.pendingDelete)
            .toList(),
      );
      when(() => mockBooksRepo.getAllLocalRecords())
          .thenAnswer((_) async => List.of(localRecords));
      when(() => mockBooksRepo.getSyncStats()).thenAnswer(
        (_) async => SyncStats(
          total: localRecords.length,
          synced: localRecords
              .where((b) => b.syncStatus == SyncStatus.synced)
              .length,
          pendingCreate: localRecords
              .where((b) => b.syncStatus == SyncStatus.pendingCreate)
              .length,
          pendingUpdate: localRecords
              .where((b) => b.syncStatus == SyncStatus.pendingUpdate)
              .length,
          pendingDelete: localRecords
              .where((b) => b.syncStatus == SyncStatus.pendingDelete)
              .length,
        ),
      );

      when(() => mockBooksRepo.createBook(any())).thenAnswer((inv) async {
        final input = inv.positionalArguments[0] as Book;
        final created = Book(
          localId: 'loc-new',
          title: input.title,
          author: input.author,
          publicationYear: input.publicationYear,
          syncStatus: SyncStatus.pendingCreate,
        );
        localRecords.insert(0, created);
        return created;
      });

      when(() => mockBooksRepo.removeBookLocally(any()))
          .thenAnswer((inv) async {
            final target = inv.positionalArguments[0] as Book;
            localRecords.removeWhere((b) => b.localId == target.localId);
          });

      when(() => mockBooksRepo.deleteBookPermanently(any())).thenAnswer((
        inv,
      ) async {
        final target = inv.positionalArguments[0] as Book;
        final idx = localRecords.indexWhere((b) => b.localId == target.localId);
        if (idx != -1) {
          localRecords[idx] = localRecords[idx].copyWith(
            syncStatus: SyncStatus.pendingDelete,
          );
        }
      });

      await tester.pumpWidget(const LibraryApp(initialRoute: AppRoutes.books));
      await tester.pumpAndSettle();

      // Statistics bar & sync badges
      expect(find.text('Total: 2'), findsOneWidget);
      expect(find.text('Synced: 1'), findsOneWidget);
      expect(find.text('Updates: 1'), findsOneWidget);
      expect(find.text('Synced'), findsOneWidget);
      expect(find.text('Pending Update'), findsOneWidget);

      // Create offline
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();

      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'Offline Handbook');
      await tester.enterText(fields.at(1), 'Jane Doe');
      await tester.enterText(fields.at(2), '2026');
      await tester.tap(find.widgetWithText(ElevatedButton, 'Create Book'));
      await tester.pumpAndSettle();

      expect(find.text('Offline Handbook'), findsOneWidget);
      expect(find.text('Pending Create'), findsOneWidget);
      expect(find.text('Total: 3'), findsOneWidget);
      expect(find.text('Creates: 1'), findsOneWidget);

      // Dual-delete Choice 1: Remove from this device only
      await tester.tap(find.byTooltip('Delete book').first);
      await tester.pumpAndSettle();
      expect(find.text('Remove from this device only'), findsOneWidget);
      expect(find.text('Delete permanently'), findsAtLeastNWidgets(1));

      await tester.tap(
        find.widgetWithText(OutlinedButton, 'Remove from this device'),
      );
      await tester.pumpAndSettle();
      expect(find.text('Offline Handbook'), findsNothing);
      expect(find.text('Total: 2'), findsOneWidget);

      // Dual-delete Choice 2: Delete permanently -> marks pendingDelete
      await tester.tap(find.byTooltip('Delete book').first);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Delete permanently'));
      await tester.pumpAndSettle();

      expect(find.text('Clean Architecture'), findsNothing);
      expect(find.text('Deletes: 1'), findsOneWidget);

      // Open Pending Queue sheet -> verify blue Pending Delete badge is visible
      await tester.tap(find.text('Pending (2)'));
      await tester.pumpAndSettle();
      expect(find.text('Pending Delete'), findsOneWidget);

      // Close sheet
      Navigator.of(Get.context!).pop();
      await tester.pumpAndSettle();

      // Manual sync with error when back online
      interfaceState = [ConnectivityResult.wifi];
      reachableState = true;
      connectivityController.add([ConnectivityResult.wifi]);
      when(() => mockBooksRepo.syncWithResult()).thenAnswer(
        (_) async => SyncResult(
          errors: const ['Delete rejected by server'],
          rolledBackCount: 1,
          timestamp: DateTime.now().toUtc(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(FilledButton, 'Sync'));
      await tester.pumpAndSettle();
      expect(find.text('Delete rejected by server'), findsAtLeastNWidgets(1));

      await disposeApp(tester);
    },
  );

  testWidgets('BooksPage renders error retry when initial load fails', (
    tester,
  ) async {
    Get.find<AuthController>().currentUser.value = const AuthUser(
      username: 'ahmed',
      token: 'jwt-valid',
    );

    when(() => mockBooksRepo.getBooks())
        .thenThrow(const ApiException(message: 'Local read error'));

    await tester.pumpWidget(const LibraryApp(initialRoute: AppRoutes.books));
    await tester.pumpAndSettle();

    expect(find.text('Something went wrong'), findsOneWidget);
    expect(find.text('Local read error'), findsOneWidget);

    when(() => mockBooksRepo.getBooks()).thenAnswer((_) async => const []);
    await tester.tap(find.text('Try Again'));
    await tester.pumpAndSettle();

    expect(find.text('No Books Yet'), findsOneWidget);

    await disposeApp(tester);
  });
}
