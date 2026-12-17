import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:orbitune/core/error/app_failure.dart';
import 'package:orbitune/features/settings/domain/app_settings.dart';

/// Snapshot of device network transport availability.
final class NetworkStatus {
  /// Creates a [NetworkStatus].
  const NetworkStatus({required this.results});

  /// Raw connectivity transports reported by `connectivity_plus`.
  final List<ConnectivityResult> results;

  /// Whether at least one non-empty network transport is connected.
  bool get isConnected =>
      results.isNotEmpty &&
      results.any((ConnectivityResult r) => r != ConnectivityResult.none);

  /// Whether Wi-Fi or wired Ethernet is currently active.
  bool get isWifiOrEthernet =>
      results.contains(ConnectivityResult.wifi) ||
      results.contains(ConnectivityResult.ethernet);

  /// Whether only metered cellular data is currently connected.
  bool get isCellularOnly =>
      results.contains(ConnectivityResult.mobile) && !isWifiOrEthernet;
}

/// Evaluates device connectivity and enforces [StreamingNetworkMode] policies.
final class NetworkConnectivityService {
  /// Creates a [NetworkConnectivityService].
  ///
  /// [checkOverride] and [changesOverride] allow deterministic unit testing
  /// without platform plugin channels.
  NetworkConnectivityService({
    this._connectivity,
    this._checkOverride,
    this._changesOverride,
  });

  final Connectivity? _connectivity;
  final Future<List<ConnectivityResult>> Function()? _checkOverride;
  final Stream<List<ConnectivityResult>>? _changesOverride;

  Connectivity get _instance => _connectivity ?? Connectivity();

  /// Returns the current [NetworkStatus].
  Future<NetworkStatus> currentStatus() async {
    try {
      final results = _checkOverride != null
          ? await _checkOverride()
          : await _instance.checkConnectivity();
      return NetworkStatus(results: results);
    } catch (_) {
      return const NetworkStatus(
        results: <ConnectivityResult>[ConnectivityResult.other],
      );
    }
  }

  /// Convenience helper returning `true` when at least one network transport
  /// is currently connected.
  Future<bool> isConnected() async => (await currentStatus()).isConnected;

  /// Broadcasts changes to [NetworkStatus].
  Stream<NetworkStatus> get onStatusChanged {
    final source = _changesOverride ?? _instance.onConnectivityChanged;
    return source.map(
      (List<ConnectivityResult> r) => NetworkStatus(results: r),
    );
  }

  /// Verifies whether playback for a remote or local source is permitted
  /// under [mode].
  Future<Result<void>> checkStreamingAllowed(
    StreamingNetworkMode mode, {
    required bool isRemote,
  }) async {
    if (!isRemote) {
      return const Result.success(null);
    }

    final status = await currentStatus();
    if (!status.isConnected) {
      return const Result.failure(
        NetworkFailure(
          'No internet connection. Connect to Wi-Fi or mobile data, or play local music.',
          isOffline: true,
        ),
      );
    }

    if (mode == StreamingNetworkMode.wifiOnly && !status.isWifiOrEthernet) {
      return const Result.failure(
        NetworkFailure(
          'Streaming paused: Wi-Fi-only mode is enabled in Settings.',
          isOffline: false,
        ),
      );
    }

    return const Result.success(null);
  }
}
