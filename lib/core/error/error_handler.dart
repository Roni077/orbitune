import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:orbitune/core/error/app_failure.dart';
import 'package:orbitune/core/logging/app_logger.dart';

/// Centralized crash recovery and failure-to-message translator.
final class ErrorHandler {
  /// Creates an [ErrorHandler] backed by [logger].
  ErrorHandler(this.logger, {this.onFatalError});

  /// Structured logger receiving captured errors and Flutter framework faults.
  final AppLogger logger;

  /// Optional callback invoked after uncaught errors to flush/export logs.
  Future<void> Function()? onFatalError;

  /// Executes [appRunner] inside a guarded zone with global error hooks.
  Future<void> runGuarded(FutureOr<void> Function() appRunner) async {
    FlutterError.onError = (FlutterErrorDetails details) {
      logger.error(
        'FlutterError',
        details.exceptionAsString(),
        error: details.exception,
        stackTrace: details.stack,
      );
      final hook = onFatalError;
      if (hook != null) {
        unawaited(hook());
      }
      if (kDebugMode) {
        FlutterError.presentError(details);
      }
    };

    PlatformDispatcher.instance.onError = (Object error, StackTrace stack) {
      logger.error(
        'PlatformError',
        'Uncaught platform dispatcher error',
        error: error,
        stackTrace: stack,
      );
      final hook = onFatalError;
      if (hook != null) {
        unawaited(hook());
      }
      return true;
    };

    await runZonedGuarded<Future<void>>(() async => appRunner(), (
      Object error,
      StackTrace stack,
    ) {
      if (_isRecoverableAudioProxyError(error, stack)) {
        final message = _isRecoverableAudioProxyTruncation(error)
            ? 'Stream proxy response truncated before expected contentLength '
                  '(handled by playback recovery): $error'
            : 'Transient just_audio proxy error '
                  '(handled by playback recovery): $error';
        logger.warning('AudioProxy', message);
        return;
      }
      logger.error(
        'ZoneError',
        'Uncaught zoned application error',
        error: error,
        stackTrace: stack,
      );
      final hook = onFatalError;
      if (hook != null) {
        unawaited(hook());
      }
    });
  }

  static bool _isRecoverableAudioProxyError(Object error, StackTrace stack) {
    if (_isRecoverableAudioProxyTruncation(error)) {
      return true;
    }
    if (error is! SocketException && error is! HttpException) {
      return false;
    }
    final trace = stack.toString();
    return trace.contains('package:just_audio/just_audio.dart') &&
        (trace.contains('_proxyHandlerForUri') ||
            trace.contains('_ProxyHttpServer'));
  }

  static bool _isRecoverableAudioProxyTruncation(Object error) {
    if (error is! HttpException) {
      return false;
    }
    final uriPath = error.uri?.path ?? '';
    return uriPath.startsWith('/id/') &&
        error.message.contains('Content size below specified contentLength');
  }

  /// Translates any caught [error] into a typed [AppFailure] and logs it.
  AppFailure capture(
    Object error,
    StackTrace stackTrace, {
    String tag = 'App',
    String fallbackMessage = 'Something went wrong. Please try again.',
  }) {
    if (error is AppFailure) {
      logger.warning(tag, error.message, error: error, stackTrace: stackTrace);
      return error;
    }
    if (error is FormatException) {
      logger.warning(tag, error.message, error: error, stackTrace: stackTrace);
      return ValidationFailure(error.message, cause: error);
    }

    logger.error(tag, fallbackMessage, error: error, stackTrace: stackTrace);
    return UnexpectedFailure(fallbackMessage, cause: error);
  }

  /// Maps any [AppFailure] to a concise, user-safe message without stack traces.
  String userMessage(AppFailure failure) => switch (failure) {
    NetworkFailure(:final isOffline, :final message) =>
      isOffline
          ? 'You appear to be offline. Local and downloaded music remain available.'
          : message,
    StreamUnavailableFailure(:final reason) => switch (reason) {
      StreamFailureReason.deleted => 'This track is no longer available.',
      StreamFailureReason.forbiddenOrSabr =>
        'Stream temporarily blocked. Please retry in a moment.',
      StreamFailureReason.interfaceChanged =>
        'Could not resolve this track due to an upstream format change.',
      StreamFailureReason.noAudioStream =>
        'No compatible audio stream was found for this item.',
    },
    DatabaseFailure(:final message) => message,
    PermissionFailure(:final message) => message,
    UnauthorizedDownloadFailure(:final message) => message,
    ValidationFailure(:final message) => message,
    UnexpectedFailure(:final message) => message,
  };
}
