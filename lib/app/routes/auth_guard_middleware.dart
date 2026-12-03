// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:library_api_app/app/routes/app_routes.dart';
import 'package:library_api_app/features/auth/presentation/controllers/auth_controller.dart';

/// Redirects unauthenticated or expired sessions to `/login`.
class AuthGuardMiddleware extends GetMiddleware {
  AuthGuardMiddleware({super.priority = 1});

  @override
  RouteSettings? redirect(String? route) {
    if (!Get.isRegistered<AuthController>()) {
      return const RouteSettings(name: AppRoutes.login);
    }
    final auth = Get.find<AuthController>();
    if (!auth.isAuthenticated) {
      return const RouteSettings(name: AppRoutes.login);
    }
    return null;
  }
}

/// Redirects already-authenticated users away from login and register routes.
class GuestGuardMiddleware extends GetMiddleware {
  GuestGuardMiddleware({super.priority = 1});

  @override
  RouteSettings? redirect(String? route) {
    if (!Get.isRegistered<AuthController>()) {
      return null;
    }
    final auth = Get.find<AuthController>();
    if (auth.isAuthenticated) {
      return const RouteSettings(name: AppRoutes.books);
    }
    return null;
  }
}
