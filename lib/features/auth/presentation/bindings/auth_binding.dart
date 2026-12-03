import 'package:get/get.dart';
import 'package:library_api_app/features/auth/presentation/controllers/auth_controller.dart';

/// Route binding ensuring [AuthController] state is clean on auth screens.
class AuthBinding extends Bindings {
  @override
  void dependencies() {
    if (Get.isRegistered<AuthController>()) {
      Get.find<AuthController>().clearMessages();
    }
  }
}
