// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:library_api_app/app/app.dart';
import 'package:library_api_app/app/bindings/initial_binding.dart';
import 'package:library_api_app/app/routes/app_routes.dart';
import 'package:library_api_app/core/network/network_service.dart';
import 'package:library_api_app/core/storage/token_storage_service.dart';
import 'package:library_api_app/features/auth/presentation/controllers/auth_controller.dart';
import 'package:library_api_app/features/books/data/datasources/book_local_source.dart';
import 'package:library_api_app/features/books/data/datasources/local/drift/drift_book_local_source.dart';
import 'package:library_api_app/features/books/data/datasources/local/hive/hive_book_local_source.dart';
import 'package:library_api_app/features/books/presentation/controllers/sync_service.dart';

/// Storage-engine switch:
/// - `false` -> Drift (SQLite)
/// - `true`  -> Hive
const bool useHiveStorage = false;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final tokenStorage = TokenStorageService();
  await tokenStorage.init();

  final BookLocalSource bookLocalSource = useHiveStorage
      ? HiveBookLocalSource()
      : DriftBookLocalSource();
  await bookLocalSource.init();

  final networkService = NetworkService();

  InitialBinding(
    tokenStorage: tokenStorage,
    bookLocalSource: bookLocalSource,
    networkService: networkService,
  ).dependencies();

  await networkService.init();
  Get.find<SyncService>().init();

  final authController = Get.find<AuthController>();
  await authController.restoreSession();

  final initialRoute = authController.isAuthenticated
      ? AppRoutes.books
      : AppRoutes.login;

  runApp(LibraryApp(initialRoute: initialRoute));
}
