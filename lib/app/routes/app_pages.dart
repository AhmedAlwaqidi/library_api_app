import 'package:get/get.dart';
import 'package:library_api_app/app/routes/app_routes.dart';
import 'package:library_api_app/app/routes/auth_guard_middleware.dart';
import 'package:library_api_app/features/auth/presentation/bindings/auth_binding.dart';
import 'package:library_api_app/features/auth/presentation/pages/login_page.dart';
import 'package:library_api_app/features/auth/presentation/pages/register_page.dart';
import 'package:library_api_app/features/books/presentation/bindings/books_binding.dart';
import 'package:library_api_app/features/books/presentation/pages/book_detail_page.dart';
import 'package:library_api_app/features/books/presentation/pages/book_form_page.dart';
import 'package:library_api_app/features/books/presentation/pages/books_page.dart';

/// Centralized GetX page and middleware configuration.
abstract final class AppPages {
  static final List<GetPage<dynamic>> pages = [
    GetPage<dynamic>(
      name: AppRoutes.login,
      page: () => const LoginPage(),
      binding: AuthBinding(),
      middlewares: [GuestGuardMiddleware()],
    ),
    GetPage<dynamic>(
      name: AppRoutes.register,
      page: () => const RegisterPage(),
      binding: AuthBinding(),
      middlewares: [GuestGuardMiddleware()],
    ),
    GetPage<dynamic>(
      name: AppRoutes.books,
      page: () => const BooksPage(),
      binding: BooksBinding(),
      middlewares: [AuthGuardMiddleware()],
    ),
    GetPage<dynamic>(
      name: AppRoutes.bookCreate,
      page: () => const BookFormPage(),
      binding: BooksBinding(),
      middlewares: [AuthGuardMiddleware()],
    ),
    GetPage<dynamic>(
      name: AppRoutes.bookEdit,
      page: () => const BookFormPage(),
      binding: BooksBinding(),
      middlewares: [AuthGuardMiddleware()],
    ),
    GetPage<dynamic>(
      name: AppRoutes.bookDetail,
      page: () => const BookDetailPage(),
      binding: BooksBinding(),
      middlewares: [AuthGuardMiddleware()],
    ),
  ];
}
