import 'package:get_storage/get_storage.dart';
import 'package:library_api_app/core/constants/storage_keys.dart';

/// Persists JWT session metadata in GetStorage.
///
/// Passwords are never stored. Supports an optional refresh token slot for
/// future backend expansion without fabricating tokens.
class TokenStorageService {
  TokenStorageService({this._storage});

  GetStorage? _storage;

  GetStorage get _box => _storage ??= GetStorage();

  Future<void> init() async {
    await GetStorage.init();
    _storage ??= GetStorage();
  }

  Future<void> saveSession({
    required String accessToken,
    String? username,
    DateTime? expiration,
    String? refreshToken,
    String? userEmail,
  }) async {
    await _box.write(StorageKeys.accessToken, accessToken);

    if (username != null && username.isNotEmpty) {
      await _box.write(StorageKeys.username, username);
    } else {
      await _box.remove(StorageKeys.username);
    }

    if (expiration != null) {
      await _box.write(
        StorageKeys.tokenExpiration,
        expiration.toUtc().toIso8601String(),
      );
    } else {
      await _box.remove(StorageKeys.tokenExpiration);
    }

    if (refreshToken != null && refreshToken.isNotEmpty) {
      await _box.write(StorageKeys.refreshToken, refreshToken);
    } else {
      await _box.remove(StorageKeys.refreshToken);
    }

    if (userEmail != null && userEmail.isNotEmpty) {
      await _box.write(StorageKeys.userEmail, userEmail);
    } else {
      await _box.remove(StorageKeys.userEmail);
    }
  }

  String? get accessToken => _box.read<String>(StorageKeys.accessToken);

  String? get refreshToken => _box.read<String>(StorageKeys.refreshToken);

  String? get userEmail => _box.read<String>(StorageKeys.userEmail);

  String? get username => _box.read<String>(StorageKeys.username);

  DateTime? get tokenExpiration {
    final raw = _box.read<String>(StorageKeys.tokenExpiration);
    if (raw == null || raw.isEmpty) return null;
    return DateTime.tryParse(raw);
  }

  bool get hasToken {
    final token = accessToken;
    return token != null && token.isNotEmpty;
  }

  bool get isTokenExpired {
    final expiry = tokenExpiration;
    if (expiry == null) return false;
    return DateTime.now().toUtc().isAfter(expiry.toUtc());
  }

  Future<void> clearSession() async {
    await _box.remove(StorageKeys.accessToken);
    await _box.remove(StorageKeys.refreshToken);
    await _box.remove(StorageKeys.userEmail);
    await _box.remove(StorageKeys.username);
    await _box.remove(StorageKeys.tokenExpiration);
  }
}
