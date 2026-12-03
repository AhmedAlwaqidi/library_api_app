// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:library_api_app/app/routes/app_routes.dart';
import 'package:library_api_app/core/network/api_exception.dart';
import 'package:library_api_app/features/auth/domain/entities/auth_user.dart';
import 'package:library_api_app/features/auth/domain/usecases/get_current_user_usecase.dart';
import 'package:library_api_app/features/auth/domain/usecases/login_usecase.dart';
import 'package:library_api_app/features/auth/domain/usecases/logout_usecase.dart';
import 'package:library_api_app/features/auth/domain/usecases/register_usecase.dart';

/// Reactive GetX controller managing authentication state and navigation.
class AuthController extends GetxController {
  AuthController({
    required this._loginUseCase,
    required this._registerUseCase,
    required this._logoutUseCase,
    required this._getCurrentUserUseCase,
  });

  final LoginUseCase _loginUseCase;
  final RegisterUseCase _registerUseCase;
  final LogoutUseCase _logoutUseCase;
  final GetCurrentUserUseCase _getCurrentUserUseCase;

  final RxBool isLoading = false.obs;
  final RxnString errorMessage = RxnString();
  final RxnString successMessage = RxnString();
  final Rxn<AuthUser> currentUser = Rxn<AuthUser>();

  bool get isAuthenticated {
    final user = currentUser.value;
    return user != null && user.token.isNotEmpty && !user.isExpired;
  }

  void clearMessages() {
    errorMessage.value = null;
    successMessage.value = null;
  }

  Future<void> restoreSession() async {
    try {
      final user = await _getCurrentUserUseCase();
      currentUser.value = user;
    } catch (_) {
      currentUser.value = null;
    }
  }

  bool get _hasNavigator {
    try {
      return Get.key.currentState != null;
    } catch (_) {
      return false;
    }
  }

  Future<bool> login({
    required String username,
    required String password,
  }) async {
    if (isLoading.value) return false;
    clearMessages();
    isLoading.value = true;

    try {
      final user = await _loginUseCase(username: username, password: password);
      currentUser.value = user;
    } on ApiException catch (e) {
      errorMessage.value = e.message;
      isLoading.value = false;
      return false;
    } catch (_) {
      errorMessage.value = 'Unable to sign in. Please try again.';
      isLoading.value = false;
      return false;
    }

    isLoading.value = false;
    if (_hasNavigator) {
      Get.offAllNamed(AppRoutes.books);
    }
    return true;
  }

  Future<bool> register({
    required String username,
    required String email,
    required String password,
  }) async {
    if (isLoading.value) return false;
    clearMessages();
    isLoading.value = true;

    late final String message;
    try {
      message = await _registerUseCase(
        username: username,
        email: email,
        password: password,
      );
      successMessage.value = message;
    } on ApiException catch (e) {
      errorMessage.value = e.message;
      isLoading.value = false;
      return false;
    } catch (_) {
      errorMessage.value = 'Unable to register. Please try again.';
      isLoading.value = false;
      return false;
    }

    isLoading.value = false;
    if (_hasNavigator) {
      Get.offAllNamed(AppRoutes.login);
      _showSnackbar('Account Created', message, isError: false);
    }
    return true;
  }

  Future<void> logout() async {
    await _logoutUseCase();
    currentUser.value = null;
    clearMessages();

    if (_hasNavigator) {
      Get.offAllNamed(AppRoutes.login);
    }
  }

  Future<void> handleUnauthorizedSession() async {
    await _logoutUseCase();
    currentUser.value = null;
    errorMessage.value = 'Your session has expired. Please sign in again.';

    if (_hasNavigator && Get.currentRoute != AppRoutes.login) {
      Get.offAllNamed(AppRoutes.login);
      _showSnackbar(
        'Session Expired',
        'Please sign in again to continue.',
        isError: true,
      );
    }
  }

  void _showSnackbar(String title, String message, {required bool isError}) {
    try {
      if (Get.overlayContext == null) return;
      Get.snackbar(
        title,
        message,
        snackPosition: SnackPosition.BOTTOM,
        margin: const EdgeInsets.all(16),
        backgroundColor: isError ? Colors.red.shade700 : Colors.green.shade700,
        colorText: Colors.white,
      );
    } catch (_) {
      // Ignore overlay errors when running headless unit tests.
    }
  }
}
