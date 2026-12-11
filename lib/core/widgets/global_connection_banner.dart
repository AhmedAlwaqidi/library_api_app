// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:library_api_app/core/network/network_service.dart';
import 'package:library_api_app/features/books/presentation/controllers/sync_service.dart';

/// Global connectivity and synchronization status banner mounted in
/// [GetMaterialApp.builder] above the active route.
class GlobalConnectionBanner extends StatelessWidget {
  const GlobalConnectionBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final hasNetwork = Get.isRegistered<NetworkService>();
    final hasSync = Get.isRegistered<SyncService>();
    if (!hasNetwork && !hasSync) {
      return const SizedBox.shrink();
    }

    return Obx(() {
      final network = hasNetwork ? Get.find<NetworkService>() : null;
      final syncService = hasSync ? Get.find<SyncService>() : null;

      final state =
          network?.connectionState.value ?? NetworkConnectionState.online;
      final isSyncing = syncService?.isSyncing.value ?? false;

      if (!isSyncing &&
          (state == NetworkConnectionState.online ||
              state == NetworkConnectionState.checking)) {
        return const SizedBox.shrink();
      }

      final _BannerStyle style = _resolveStyle(
        context: context,
        state: state,
        isSyncing: isSyncing,
      );

      return Material(
        color: style.backgroundColor,
        elevation: 0,
        child: SafeArea(
          bottom: false,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  color: style.foregroundColor.withValues(alpha: 0.25),
                ),
              ),
            ),
            child: Row(
              children: [
                if (isSyncing)
                  SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: style.foregroundColor,
                    ),
                  )
                else
                  Icon(style.icon, size: 18, color: style.foregroundColor),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    style.message,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: style.foregroundColor,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (!isSyncing && network != null)
                  TextButton(
                    style: TextButton.styleFrom(
                      foregroundColor: style.foregroundColor,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    onPressed: () => network.checkReachability(force: true),
                    child: const Text('Retry'),
                  ),
              ],
            ),
          ),
        ),
      );
    });
  }

  _BannerStyle _resolveStyle({
    required BuildContext context,
    required NetworkConnectionState state,
    required bool isSyncing,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (isSyncing) {
      return _BannerStyle(
        backgroundColor: isDark
            ? const Color(0xFF132F4C)
            : const Color(0xFFE3F2FD),
        foregroundColor: isDark
            ? const Color(0xFF90CAF9)
            : const Color(0xFF0D47A1),
        icon: Icons.sync_rounded,
        message: 'Synchronizing pending changes with the server...',
      );
    }

    if (state == NetworkConnectionState.offline) {
      return _BannerStyle(
        backgroundColor: isDark
            ? const Color(0xFF4A1B1B)
            : const Color(0xFFFFEBEE),
        foregroundColor: isDark
            ? const Color(0xFFEF9A9A)
            : const Color(0xFFB71C1C),
        icon: Icons.wifi_off_rounded,
        message: 'Offline mode — changes are saved locally and queued to sync.',
      );
    }

    return _BannerStyle(
      backgroundColor: isDark
          ? const Color(0xFF3E2B09)
          : const Color(0xFFFFF8E1),
      foregroundColor: isDark
          ? const Color(0xFFFFD54F)
          : const Color(0xFF8D5600),
      icon: Icons.cloud_off_rounded,
      message: 'Server unreachable — working from local storage.',
    );
  }
}

class _BannerStyle {
  const _BannerStyle({
    required this.backgroundColor,
    required this.foregroundColor,
    required this.icon,
    required this.message,
  });

  final Color backgroundColor;
  final Color foregroundColor;
  final IconData icon;
  final String message;
}
