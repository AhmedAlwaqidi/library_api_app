import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:library_api_app/app/app.dart';
import 'package:library_api_app/app/routes/app_routes.dart';
import 'package:library_api_app/core/network/api_exception.dart';
import 'package:library_api_app/features/auth/domain/entities/auth_user.dart';
import 'package:library_api_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:library_api_app/features/auth/domain/usecases/get_current_user_usecase.dart';
import 'package:library_api_app/features/auth/domain/usecases/login_usecase.dart';
import 'package:library_api_app/features/auth/domain/usecases/logout_usecase.dart';
import 'package:library_api_app/features/auth/domain/usecases/register_usecase.dart';
import 'package:library_api_app/features/auth/presentation/controllers/auth_controller.dart';
import 'package:library_api_app/features/books/domain/entities/book.dart';
import 'package:library_api_app/features/books/domain/repositories/books_repository.dart';
import 'package:library_api_app/features/books/domain/usecases/create_book_usecase.dart';
import 'package:library_api_app/features/books/domain/usecases/delete_book_usecase.dart';
import 'package:library_api_app/features/books/domain/usecases/get_book_by_id_usecase.dart';
import 'package:library_api_app/features/books/domain/usecases/get_books_usecase.dart';
import 'package:library_api_app/features/books/domain/usecases/update_book_usecase.dart';
import 'package:library_api_app/features/books/presentation/controllers/books_controller.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:mocktail/mocktail.dart';

class _MockAuthRepository extends Mock implements AuthRepository {}

class _MockBooksRepository extends Mock implements BooksRepository {}

void main() {
  late _MockAuthRepository mockAuthRepo;
  late _MockBooksRepository mockBooksRepo;

  setUpAll(() {
    registerFallbackValue(
      const Book(title: '', author: '', publicationYear: 2024),
    );
  });

  setUp(() {
    Get.reset();
    mockAuthRepo = _MockAuthRepository();
    mockBooksRepo = _MockBooksRepository();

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
      ),
      fenix: true,
    );
  });

  Future<void> disposeApp(WidgetTester tester) async {
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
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

  testWidgets('BooksPage renders error, list, and delete confirmation', (
    tester,
  ) async {
    Get.find<AuthController>().currentUser.value = const AuthUser(
      username: 'ahmed',
      token: 'jwt-valid',
    );

    when(() => mockBooksRepo.getBooks()).thenThrow(
      const ApiException(message: 'Network failure', isNetworkError: true),
    );

    await tester.pumpWidget(const LibraryApp(initialRoute: AppRoutes.books));
    await tester.pumpAndSettle();

    expect(find.text('Something went wrong'), findsOneWidget);
    expect(find.text('Network failure'), findsOneWidget);

    when(() => mockBooksRepo.getBooks()).thenAnswer(
      (_) async => const [
        Book(
          id: 1,
          title: 'Clean Architecture',
          author: 'Robert Martin',
          publicationYear: 2017,
        ),
      ],
    );

    await tester.tap(find.text('Try Again'));
    await tester.pumpAndSettle();

    expect(find.text('Clean Architecture'), findsOneWidget);
    expect(find.text('Robert Martin'), findsOneWidget);

    when(() => mockBooksRepo.deleteBook(1)).thenAnswer((_) async {});
    await tester.tap(find.byTooltip('Delete book'));
    await tester.pumpAndSettle();

    expect(find.text('Delete Book'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();

    expect(find.text('Clean Architecture'), findsNothing);
    expect(find.text('No Books Yet'), findsOneWidget);

    await disposeApp(tester);
  });

  testWidgets('BookFormPage validates fields and creates a new book', (
    tester,
  ) async {
    Get.find<AuthController>().currentUser.value = const AuthUser(
      username: 'ahmed',
      token: 'jwt-valid',
    );
    when(() => mockBooksRepo.getBooks()).thenAnswer((_) async => const []);
    when(() => mockBooksRepo.createBook(any())).thenAnswer(
      (_) async => const Book(
        id: 5,
        title: 'Domain-Driven Design',
        author: 'Eric Evans',
        publicationYear: 2003,
      ),
    );

    await tester.pumpWidget(const LibraryApp(initialRoute: AppRoutes.books));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();

    expect(find.text('Add Book'), findsAtLeastNWidgets(1));

    await tester.tap(find.widgetWithText(ElevatedButton, 'Create Book'));
    await tester.pumpAndSettle();

    expect(find.text('Title is required.'), findsOneWidget);
    expect(find.text('Author is required.'), findsOneWidget);
    expect(find.text('Publication year is required.'), findsOneWidget);

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Domain-Driven Design');
    await tester.enterText(fields.at(1), 'Eric Evans');
    await tester.enterText(fields.at(2), '2003');

    await tester.tap(find.widgetWithText(ElevatedButton, 'Create Book'));
    await tester.pumpAndSettle();

    expect(find.text('Domain-Driven Design'), findsOneWidget);
    expect(find.text('Eric Evans'), findsOneWidget);

    await disposeApp(tester);
  });
}
