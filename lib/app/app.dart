// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:library_api_app/app/routes/app_pages.dart';
import 'package:library_api_app/app/routes/app_routes.dart';
import 'package:library_api_app/app/theme/app_theme.dart';
import 'package:library_api_app/core/widgets/global_connection_banner.dart';
import 'package:library_api_app/features/auth/presentation/pages/login_page.dart';

/// Root GetX application widget.
class LibraryApp extends StatelessWidget {
  const LibraryApp({super.key, required this.initialRoute});

  final String initialRoute;

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: 'Library API App',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.system,
      initialRoute: initialRoute,
      getPages: AppPages.pages,
      builder: (context, child) {
        return Column(
          children: [
            const GlobalConnectionBanner(),
            Expanded(child: child ?? const SizedBox.shrink()),
          ],
        );
      },
      unknownRoute: GetPage<dynamic>(
        name: AppRoutes.login,
        page: () => const LoginPage(),
      ),
    );
  }
}
