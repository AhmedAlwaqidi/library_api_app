import 'dart:async';

import 'package:get/get.dart';
import 'package:library_api_app/core/network/network_service.dart';
import 'package:library_api_app/core/storage/token_storage_service.dart';
import 'package:library_api_app/features/books/domain/entities/sync_result.dart';
import 'package:library_api_app/features/books/domain/usecases/sync_books_usecase.dart';

/// Coordinates automatic and manual two-stage synchronization using GetX.
///
/// Subscribes to `ever(_network.isOnline, ...)` so transitioning from offline
/// to online triggers one safe synchronization run when authenticated.
class SyncService extends GetxService {
  SyncService({
    required this._syncBooksUseCase,
    required NetworkService networkService,
    required this._tokenStorage,
  }) : _network = networkService;

  final SyncBooksUseCase _syncBooksUseCase;
  final NetworkService _network;
  final TokenStorageService _tokenStorage;

  final RxBool isSyncing = false.obs;
  final Rxn<SyncResult> lastSyncResult = Rxn<SyncResult>();

  Worker? _onlineWorker;
  Future<SyncResult>? _inFlight;
  bool _wasOnline = false;
  bool _initialized = false;

  void init() {
    if (_initialized) return;
    _initialized = true;
    _wasOnline = _network.isOnline.value;
    _onlineWorker = ever<bool>(_network.isOnline, _handleConnectivityChange);
  }

  void _handleConnectivityChange(bool online) {
    final transitionedToOnline = online && !_wasOnline;
    _wasOnline = online;

    if (!transitionedToOnline) return;
    if (!_tokenStorage.hasToken || _tokenStorage.isTokenExpired) return;

    unawaited(sync());
  }

  Future<void> sync() async {
    await syncWithResult();
  }

  Future<SyncResult> syncWithResult() {
    final current = _inFlight;
    if (current != null) {
      return current;
    }

    final future = _runSync().whenComplete(() {
      _inFlight = null;
    });
    _inFlight = future;
    return future;
  }

  Future<SyncResult> _runSync() async {
    isSyncing.value = true;
    try {
      final result = await _syncBooksUseCase.syncWithResult();
      lastSyncResult.value = result;
      return result;
    } finally {
      isSyncing.value = false;
    }
  }

  @override
  void onClose() {
    _onlineWorker?.dispose();
    _onlineWorker = null;
    super.onClose();
  }
}
