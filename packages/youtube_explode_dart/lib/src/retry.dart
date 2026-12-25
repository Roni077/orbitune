import 'dart:async';

import 'package:logging/logging.dart';

import '../youtube_explode_dart.dart';

final _logger = Logger('YoutubeExplode.Retry');

/// Run the [function] each time an exception is thrown until the retryCount
/// is 0.
Future<T> retry<T>(
  YoutubeHttpClient? client,
  FutureOr<T> Function() function, {
  bool Function()? isCancelled,
}) async {
  var retryCount = 5;

  // ignore: literal_only_boolean_expressions
  while (true) {
    if (isCancelled?.call() ?? false) {
      throw TransientFailureException('Stream extraction cancelled.');
    }
    try {
      return await function();
      // ignore: avoid_catches_without_on_clauses
    } on Exception catch (e) {
      if (client != null && client.closed) {
        throw HttpClientClosedException();
      }
      retryCount -= getExceptionCost(e);
      if (retryCount <= 0 || (isCancelled?.call() ?? false)) {
        _logger.warning('Stopping retries after exception: $e');
        rethrow;
      }
      _logger.warning('Retrying after exception: $e');
      await Future.delayed(const Duration(milliseconds: 500));
    }
  }
}

/// Get "retry" cost of each YoutubeExplode exception.
int getExceptionCost(Exception e) {
  if (e is RequestLimitExceededException) {
    return 2;
  }
  if (e is FatalFailureException) {
    return 5;
  }
  if (e is VideoUnplayableException) {
    return 5;
  }
  if (e is YoutubeExplodeException && e.toString().contains('returned 403')) {
    return 5;
  }
  return 1;
}
