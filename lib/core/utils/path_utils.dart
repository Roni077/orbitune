import 'package:path/path.dart' as p;

/// Cross-platform path helpers built exclusively on `package:path`.
abstract final class PathUtils {
  /// Joins path segments safely using the platform context.
  static String join(
    String part1, [
    String? part2,
    String? part3,
    String? part4,
  ]) => p.join(part1, part2, part3, part4);

  /// Splits [path] into individual segments.
  static List<String> split(String path) => p.split(path);

  /// Extracts the lowercase extension of [path], including the leading dot.
  static String extension(String path) => p.extension(path).toLowerCase();

  /// Returns [path] without its trailing file extension.
  static String withoutExtension(String path) => p.withoutExtension(path);

  /// Returns the base filename including extension for [path].
  static String basename(String path) => p.basename(path);

  /// Returns the parent directory path for [path].
  static String dirname(String path) => p.dirname(path);

  /// Canonicalizes [path] by normalizing separators and resolving dots.
  static String canonicalize(String path) => p.canonicalize(path);

  /// Converts a file system [path] into a `file://` [Uri].
  static Uri toUri(String path) => p.toUri(path);

  /// Converts a `file://` [uri] back into a file system path.
  static String fromUri(Uri uri) => p.fromUri(uri);

  /// Returns the companion `.lrc` sidecar path for a local [audioFilePath].
  static String companionLrcPath(String audioFilePath) =>
      '${p.withoutExtension(audioFilePath)}.lrc';
}
