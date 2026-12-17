import 'package:orbitune/features/player/data/streaming_format_detector.dart';
import 'package:orbitune/features/player/domain/track.dart';

/// Parsed radio station metadata extracted from an M3U, M3U8, or PLS playlist.
final class ParsedRadioEntry {
  /// Creates a [ParsedRadioEntry].
  const ParsedRadioEntry({
    required this.name,
    required this.streamUrl,
    this.category,
    this.artworkUrl,
    this.codec,
  });

  /// Display station name.
  final String name;

  /// HTTP/HTTPS stream URL.
  final String streamUrl;

  /// Optional station genre or group category.
  final String? category;

  /// Optional station artwork URL (`tvg-logo`).
  final String? artworkUrl;

  /// Detected audio codec string, if inferable from the URL.
  final String? codec;
}

/// Pure Dart parser supporting `.m3u`, `.m3u8`, and `.pls` radio playlists
/// (`FEAT-14-10`, `FEAT-14-11`).
abstract final class M3uPlsParser {
  static final RegExp _tvgLogoRegex = RegExp(
    r'tvg-logo="([^"]+)"',
    caseSensitive: false,
  );
  static final RegExp _groupTitleRegex = RegExp(
    r'group-title="([^"]+)"',
    caseSensitive: false,
  );
  static final RegExp _plsFileRegex = RegExp(
    r'^file(\d+)\s*=\s*(.+)$',
    caseSensitive: false,
  );
  static final RegExp _plsTitleRegex = RegExp(
    r'^title(\d+)\s*=\s*(.+)$',
    caseSensitive: false,
  );

  /// Returns `true` when [content] is an HLS media/master stream manifest
  /// rather than a multi-station radio playlist.
  static bool isHlsMediaPlaylist(String content) {
    final upper = content.toUpperCase();
    return upper.contains('#EXT-X-TARGETDURATION') ||
        upper.contains('#EXT-X-MEDIA-SEQUENCE') ||
        upper.contains('#EXT-X-STREAM-INF');
  }

  /// Parses M3U/M3U8 or PLS [content] into valid HTTP/HTTPS radio entries.
  ///
  /// When [sourceUrl] points to an HLS `.m3u8` stream manifest, returns a
  /// single [ParsedRadioEntry] targeting [sourceUrl] directly so ExoPlayer
  /// consumes the adaptive stream natively.
  static List<ParsedRadioEntry> parse(
    String content, {
    String? sourceUrl,
    String? fallbackName,
  }) {
    final trimmed = content.trim();
    if (trimmed.isEmpty) {
      return const <ParsedRadioEntry>[];
    }

    if (sourceUrl != null &&
        sourceUrl.trim().isNotEmpty &&
        isHlsMediaPlaylist(trimmed)) {
      final uri = Uri.tryParse(sourceUrl.trim());
      if (uri != null &&
          StreamingFormatDetector.isSupportedRemoteScheme(uri.scheme)) {
        return <ParsedRadioEntry>[
          ParsedRadioEntry(
            name: (fallbackName != null && fallbackName.trim().isNotEmpty)
                ? fallbackName.trim()
                : (uri.host.isNotEmpty ? uri.host : 'HLS Radio Stream'),
            streamUrl: sourceUrl.trim(),
            codec: AudioCodec.hls.name,
          ),
        ];
      }
    }

    final lower = trimmed.toLowerCase();
    if (lower.contains('[playlist]') ||
        RegExp(
          r'^file\d+\s*=',
          multiLine: true,
          caseSensitive: false,
        ).hasMatch(trimmed)) {
      return _parsePls(trimmed);
    }
    return _parseM3u(trimmed);
  }

  static List<ParsedRadioEntry> _parsePls(String content) {
    final files = <int, String>{};
    final titles = <int, String>{};

    for (final rawLine in content.split(RegExp(r'\r?\n'))) {
      final line = rawLine.trim();
      if (line.isEmpty || line.startsWith('[')) continue;

      final fileMatch = _plsFileRegex.firstMatch(line);
      if (fileMatch != null) {
        final idx = int.tryParse(fileMatch.group(1) ?? '');
        final url = fileMatch.group(2)?.trim();
        if (idx != null && url != null && url.isNotEmpty) {
          files[idx] = url;
        }
        continue;
      }

      final titleMatch = _plsTitleRegex.firstMatch(line);
      if (titleMatch != null) {
        final idx = int.tryParse(titleMatch.group(1) ?? '');
        final title = titleMatch.group(2)?.trim();
        if (idx != null && title != null && title.isNotEmpty) {
          titles[idx] = title;
        }
      }
    }

    final sortedKeys = files.keys.toList()..sort();
    final entries = <ParsedRadioEntry>[];
    for (final idx in sortedKeys) {
      final url = files[idx]!;
      final uri = Uri.tryParse(url);
      if (uri == null ||
          !StreamingFormatDetector.isSupportedRemoteScheme(uri.scheme)) {
        continue;
      }
      final name =
          titles[idx] ?? (uri.host.isNotEmpty ? uri.host : 'Radio #$idx');
      final codec = StreamingFormatDetector.detectFromUri(uri);
      entries.add(
        ParsedRadioEntry(
          name: name,
          streamUrl: url,
          codec: codec == AudioCodec.unknown ? null : codec.name,
        ),
      );
    }
    return entries;
  }

  static List<ParsedRadioEntry> _parseM3u(String content) {
    final entries = <ParsedRadioEntry>[];
    String? pendingName;
    String? pendingCategory;
    String? pendingLogo;

    for (final rawLine in content.split(RegExp(r'\r?\n'))) {
      final line = rawLine.trim();
      if (line.isEmpty) continue;

      if (line.startsWith('#EXTINF:')) {
        final commaIdx = line.indexOf(',');
        if (commaIdx != -1 && commaIdx + 1 < line.length) {
          pendingName = line.substring(commaIdx + 1).trim();
        }
        final logoMatch = _tvgLogoRegex.firstMatch(line);
        if (logoMatch != null) {
          pendingLogo = logoMatch.group(1)?.trim();
        }
        final groupMatch = _groupTitleRegex.firstMatch(line);
        if (groupMatch != null) {
          pendingCategory = groupMatch.group(1)?.trim();
        }
        continue;
      }

      if (line.startsWith('#EXTGRP:')) {
        final grp = line.substring('#EXTGRP:'.length).trim();
        if (grp.isNotEmpty) {
          pendingCategory = grp;
        }
        continue;
      }

      if (line.startsWith('#')) {
        continue;
      }

      final uri = Uri.tryParse(line);
      if (uri != null &&
          StreamingFormatDetector.isSupportedRemoteScheme(uri.scheme)) {
        final codec = StreamingFormatDetector.detectFromUri(uri);
        final resolvedName = (pendingName != null && pendingName.isNotEmpty)
            ? pendingName
            : (uri.host.isNotEmpty ? uri.host : line);
        entries.add(
          ParsedRadioEntry(
            name: resolvedName,
            streamUrl: line,
            category: (pendingCategory != null && pendingCategory.isNotEmpty)
                ? pendingCategory
                : null,
            artworkUrl: (pendingLogo != null && pendingLogo.isNotEmpty)
                ? pendingLogo
                : null,
            codec: codec == AudioCodec.unknown ? null : codec.name,
          ),
        );
      }

      pendingName = null;
      pendingCategory = null;
      pendingLogo = null;
    }

    return entries;
  }
}
