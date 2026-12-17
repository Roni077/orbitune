/// Specific reasons why a remote audio stream cannot be played.
enum StreamFailureReason {
  /// The video or track has been deleted by the uploader.
  deleted,

  /// The content is blocked in the user's region.
  regionRestricted,

  /// The content requires age verification or sign-in.
  ageRestricted,

  /// The content owner restricted playback on external clients.
  restricted,

  /// The upstream server returned HTTP 403 or SABR challenge.
  forbiddenOrSabr,

  /// Upstream page or API structure changed unexpectedly.
  interfaceChanged,

  /// No compatible audio-only stream was found.
  noAudioStream,
}

/// Sealed domain failure hierarchy handled exhaustively via pattern matching.
sealed class AppFailure {
  /// Creates an [AppFailure] with a safe user-facing [message].
  const AppFailure(this.message, {this.cause});

  /// Human-readable message suitable for display or diagnostics.
  final String message;

  /// Optional underlying exception or error object.
  final Object? cause;
}

/// Failure caused by missing connectivity, timeouts, or HTTP transport errors.
final class NetworkFailure extends AppFailure {
  /// Creates a [NetworkFailure].
  const NetworkFailure(
    super.message, {
    super.cause,
    this.isOffline = false,
    this.statusCode,
  });

  /// Whether the device currently lacks network connectivity.
  final bool isOffline;

  /// Optional HTTP status code if a server responded.
  final int? statusCode;
}

/// Failure when resolving or playing a streamable audio source.
final class StreamUnavailableFailure extends AppFailure {
  /// Creates a [StreamUnavailableFailure] with a specific [reason].
  const StreamUnavailableFailure(
    super.message, {
    required this.reason,
    super.cause,
  });

  /// Root cause classification for the unavailable stream.
  final StreamFailureReason reason;
}

/// Failure during SQLite initialization, migration, or query execution.
final class DatabaseFailure extends AppFailure {
  /// Creates a [DatabaseFailure].
  const DatabaseFailure(super.message, {super.cause});
}

/// Failure when a required Android/platform runtime permission is denied.
final class PermissionFailure extends AppFailure {
  /// Creates a [PermissionFailure].
  const PermissionFailure(
    super.message, {
    required this.permissionName,
    this.isPermanentlyDenied = false,
    super.cause,
  });

  /// Name of the missing permission.
  final String permissionName;

  /// Whether the user permanently denied the permission in system settings.
  final bool isPermanentlyDenied;
}

/// Failure blocking downloads from non-downloadable streaming sources.
final class UnauthorizedDownloadFailure extends AppFailure {
  /// Creates an [UnauthorizedDownloadFailure].
  const UnauthorizedDownloadFailure(super.message, {super.cause});
}

/// Failure caused by malformed input, corrupted JSON backups, or invalid URLs.
final class ValidationFailure extends AppFailure {
  /// Creates a [ValidationFailure].
  const ValidationFailure(super.message, {super.cause});
}

/// Catch-all failure for unexpected runtime errors.
final class UnexpectedFailure extends AppFailure {
  /// Creates an [UnexpectedFailure].
  const UnexpectedFailure(super.message, {super.cause});
}

/// Algebraic outcome wrapper returning either [Success] or [FailureResult].
sealed class Result<T> {
  const Result();

  /// Creates a successful [Result] holding [value].
  const factory Result.success(T value) = Success<T>;

  /// Creates a failed [Result] holding [failure].
  const factory Result.failure(AppFailure failure) = FailureResult<T>;

  /// Returns `true` when this result holds a [Success].
  bool get isSuccess => this is Success<T>;

  /// Returns `true` when this result holds a [FailureResult].
  bool get isFailure => this is FailureResult<T>;

  /// Returns the wrapped value if successful, or `null` otherwise.
  T? get valueOrNull => switch (this) {
    Success<T>(:final value) => value,
    FailureResult<T>() => null,
  };

  /// Returns the wrapped failure if failed, or `null` otherwise.
  AppFailure? get failureOrNull => switch (this) {
    Success<T>() => null,
    FailureResult<T>(:final failure) => failure,
  };

  /// Maps both branches of this result into a value of type [R].
  R fold<R>({
    required R Function(T value) onSuccess,
    required R Function(AppFailure failure) onFailure,
  }) => switch (this) {
    Success<T>(:final value) => onSuccess(value),
    FailureResult<T>(:final failure) => onFailure(failure),
  };
}

/// Successful branch of [Result].
final class Success<T> extends Result<T> {
  /// Creates a [Success] holding [value].
  const Success(this.value);

  /// The successful return value.
  final T value;
}

/// Failure branch of [Result].
final class FailureResult<T> extends Result<T> {
  /// Creates a [FailureResult] holding [failure].
  const FailureResult(this.failure);

  /// The domain failure describing why the operation did not succeed.
  final AppFailure failure;
}
