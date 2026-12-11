import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:get/get.dart';
import 'package:library_api_app/core/constants/api_constants.dart';
import 'package:library_api_app/core/utils/app_logger.dart';

/// Detailed connectivity state distinguishing no network interface from
/// an unreachable API host.
enum NetworkConnectionState { checking, offline, serverUnreachable, online }

typedef ConnectivityChecker = Future<List<ConnectivityResult>> Function();
typedef ServerReachabilityProbe = Future<bool> Function();

/// Reactive network monitor combining `connectivity_plus` interface checks
/// with a real HTTP HEAD reachability probe against [ApiConstants.baseUrl].
class NetworkService extends GetxService {
  NetworkService({
    this._connectivity,
    Stream<List<ConnectivityResult>>? onConnectivityChanged,
    this._checkConnectivity,
    this._reachabilityProbe,
    Dio? probeDio,
    this._probeCooldown = const Duration(seconds: 3),
    Duration probeTimeout = const Duration(seconds: 4),
  }) : _connectivityStream = onConnectivityChanged,
       _probeDio =
           probeDio ??
           Dio(
             BaseOptions(
               baseUrl: ApiConstants.baseUrl,
               connectTimeout: probeTimeout,
               receiveTimeout: probeTimeout,
               sendTimeout: probeTimeout,
               validateStatus: (_) => true,
             ),
           );

  final Connectivity? _connectivity;
  final Stream<List<ConnectivityResult>>? _connectivityStream;
  final ConnectivityChecker? _checkConnectivity;
  final ServerReachabilityProbe? _reachabilityProbe;
  final Dio _probeDio;
  final Duration _probeCooldown;

  final RxBool isOnline = false.obs;
  final Rx<NetworkConnectionState> connectionState =
      NetworkConnectionState.checking.obs;

  StreamSubscription<List<ConnectivityResult>>? _subscription;
  Future<bool>? _inFlightCheck;
  DateTime? _lastProbeAt;
  bool _initialized = false;
  bool _disposed = false;

  Connectivity get _effectiveConnectivity => _connectivity ?? Connectivity();

  Future<void> init() async {
    if (_initialized || _disposed) return;
    _initialized = true;

    final stream =
        _connectivityStream ?? _effectiveConnectivity.onConnectivityChanged;
    _subscription = stream.listen(
      _handleConnectivityEvent,
      onError: (Object error) {
        AppLogger.warning('Connectivity stream error: $error');
      },
    );

    await checkReachability(force: true);
  }

  Future<void> _handleConnectivityEvent(
    List<ConnectivityResult> results,
  ) async {
    if (_disposed) return;
    if (_hasNoNetworkInterface(results)) {
      _setState(NetworkConnectionState.offline);
      return;
    }
    await checkReachability(force: true);
  }

  /// Evaluates interface availability and performs an HTTP reachability probe.
  Future<bool> checkReachability({bool force = false}) {
    if (_disposed) return Future.value(false);

    if (_inFlightCheck != null) {
      return _inFlightCheck!;
    }

    if (!force && _lastProbeAt != null) {
      final elapsed = DateTime.now().difference(_lastProbeAt!);
      if (elapsed < _probeCooldown) {
        return Future.value(isOnline.value);
      }
    }

    final future = _performCheck().whenComplete(() {
      _inFlightCheck = null;
    });
    _inFlightCheck = future;
    return future;
  }

  Future<bool> _performCheck() async {
    try {
      final results = _checkConnectivity != null
          ? await _checkConnectivity()
          : await _effectiveConnectivity.checkConnectivity();

      if (_hasNoNetworkInterface(results)) {
        _setState(NetworkConnectionState.offline);
        return false;
      }

      _lastProbeAt = DateTime.now();
      final reachable = _reachabilityProbe != null
          ? await _reachabilityProbe()
          : await _defaultHttpProbe();

      if (_disposed) return false;
      _setState(
        reachable
            ? NetworkConnectionState.online
            : NetworkConnectionState.serverUnreachable,
      );
      return reachable;
    } catch (error) {
      AppLogger.warning('Reachability check failed safely: $error');
      if (!_disposed) {
        _setState(NetworkConnectionState.serverUnreachable);
      }
      return false;
    }
  }

  Future<bool> _defaultHttpProbe() async {
    try {
      final headResponse = await _probeDio.head<dynamic>(ApiConstants.books);
      final headStatus = headResponse.statusCode;

      if (headStatus == null) return false;
      if (headStatus == 405 || headStatus == 501) {
        // The live ASP.NET Core BooksController returns 405 for HEAD;
        // fall back to a lightweight unauthenticated GET which returns 401
        // with an empty body when the API is reachable.
        final fallback = await _probeDio.get<dynamic>(
          ApiConstants.books,
          options: Options(responseType: ResponseType.plain),
        );
        final status = fallback.statusCode;
        return status != null &&
            (status == 401 || (status >= 200 && status < 400));
      }

      return headStatus < 500;
    } on DioException {
      return false;
    } catch (_) {
      return false;
    }
  }

  bool _hasNoNetworkInterface(List<ConnectivityResult> results) {
    if (results.isEmpty) return true;
    return results.every((result) => result == ConnectivityResult.none);
  }

  void _setState(NetworkConnectionState next) {
    connectionState.value = next;
    isOnline.value = next == NetworkConnectionState.online;
  }

  Future<void> disposeService() async {
    if (_disposed) return;
    _disposed = true;
    await _subscription?.cancel();
    _subscription = null;
    _probeDio.close(force: true);
  }

  @override
  void onClose() {
    disposeService();
    super.onClose();
  }
}
