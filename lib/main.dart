// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:library_api_app/app/app.dart';
import 'package:library_api_app/app/bindings/initial_binding.dart';
import 'package:library_api_app/app/routes/app_routes.dart';
import 'package:library_api_app/core/storage/token_storage_service.dart';
import 'package:library_api_app/features/auth/presentation/controllers/auth_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final tokenStorage = TokenStorageService();
  await tokenStorage.init();

  InitialBinding(tokenStorage: tokenStorage).dependencies();

  final authController = Get.find<AuthController>();
  await authController.restoreSession();

  final initialRoute = authController.isAuthenticated
      ? AppRoutes.books
      : AppRoutes.login;

  runApp(LibraryApp(initialRoute: initialRoute));
}
