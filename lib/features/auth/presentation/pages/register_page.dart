// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:library_api_app/app/routes/app_routes.dart';
import 'package:library_api_app/core/utils/validators.dart';
import 'package:library_api_app/core/widgets/app_button.dart';
import 'package:library_api_app/core/widgets/app_text_field.dart';
import 'package:library_api_app/core/widgets/error_banner.dart';
import 'package:library_api_app/features/auth/presentation/controllers/auth_controller.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  AuthController get _authController => Get.find<AuthController>();

  @override
  void dispose() {
    _usernameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;

    await _authController.register(
      username: _usernameController.text,
      email: _emailController.text,
      password: _passwordController.text,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Create Account')),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Register',
                          style: theme.textTheme.headlineMedium,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Create an account to access the library API',
                          style: theme.textTheme.bodyMedium,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 24),
                        Obx(() {
                          final error = _authController.errorMessage.value;
                          if (error == null || error.isEmpty) {
                            return const SizedBox.shrink();
                          }
                          return ErrorBanner(message: error);
                        }),
                        Obx(
                          () => AppTextField(
                            controller: _usernameController,
                            label: 'Username',
                            hint: 'Letters and digits only',
                            prefixIcon: Icons.person_outline_rounded,
                            textInputAction: TextInputAction.next,
                            enabled: !_authController.isLoading.value,
                            validator: (v) =>
                                Validators.username(v, alphanumericOnly: true),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Obx(
                          () => AppTextField(
                            controller: _emailController,
                            label: 'Email',
                            hint: 'name@example.com',
                            prefixIcon: Icons.email_outlined,
                            keyboardType: TextInputType.emailAddress,
                            textInputAction: TextInputAction.next,
                            enabled: !_authController.isLoading.value,
                            validator: Validators.email,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Obx(
                          () => AppTextField(
                            controller: _passwordController,
                            label: 'Password',
                            hint: 'Minimum 6 characters',
                            prefixIcon: Icons.lock_outline_rounded,
                            isPassword: true,
                            textInputAction: TextInputAction.next,
                            enabled: !_authController.isLoading.value,
                            validator: (v) => Validators.password(v),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Obx(
                          () => AppTextField(
                            controller: _confirmPasswordController,
                            label: 'Confirm Password',
                            hint: 'Re-enter your password',
                            prefixIcon: Icons.lock_reset_outlined,
                            isPassword: true,
                            textInputAction: TextInputAction.done,
                            enabled: !_authController.isLoading.value,
                            validator: (v) => Validators.confirmPassword(
                              v,
                              _passwordController.text,
                            ),
                            onFieldSubmitted: (_) => _submit(),
                          ),
                        ),
                        const SizedBox(height: 24),
                        Obx(
                          () => AppButton(
                            label: 'Create Account',
                            isLoading: _authController.isLoading.value,
                            onPressed: _submit,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Wrap(
                          alignment: WrapAlignment.center,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              'Already have an account?',
                              style: theme.textTheme.bodyMedium,
                            ),
                            TextButton(
                              onPressed: () {
                                _authController.clearMessages();
                                if (Get.previousRoute == AppRoutes.login) {
                                  Get.back();
                                } else {
                                  Get.offAllNamed(AppRoutes.login);
                                }
                              },
                              child: const Text('Sign In'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
