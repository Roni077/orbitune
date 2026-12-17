import 'package:flutter_test/flutter_test.dart';
import 'package:orbitune/core/routing/app_routes.dart';
import 'package:orbitune/core/utils/path_utils.dart';

void main() {
  group('PathUtils', () {
    test('joins, splits, extracts extension, and creates sidecar lrc path', () {
      final joined = PathUtils.join('/storage', 'Music', 'Track.FLAC');
      expect(
        PathUtils.split(joined),
        containsAllInOrder(<String>['Music', 'Track.FLAC']),
      );
      expect(PathUtils.extension(joined), '.flac');
      expect(PathUtils.basename(joined), 'Track.FLAC');
      expect(PathUtils.companionLrcPath(joined), endsWith('Track.lrc'));

      final uri = PathUtils.toUri(joined);
      expect(PathUtils.fromUri(uri), joined);
    });
  });

  group('AppRoutes.resolveDeepLink', () {
    test(
      'resolves YouTube Music and YouTube watch, playlist, channel, short links',
      () {
        expect(
          AppRoutes.resolveDeepLink(
            Uri.parse('https://music.youtube.com/watch?v=abc123'),
          ),
          '/song/abc123',
        );
        expect(
          AppRoutes.resolveDeepLink(Uri.parse('https://youtu.be/xyz789')),
          '/song/xyz789',
        );
        expect(
          AppRoutes.resolveDeepLink(
            Uri.parse('https://music.youtube.com/playlist?list=PL42'),
          ),
          '/playlist/PL42',
        );
        expect(
          AppRoutes.resolveDeepLink(
            Uri.parse('https://www.youtube.com/channel/UC999'),
          ),
          '/artist/UC999',
        );
        expect(
          AppRoutes.resolveDeepLink(
            Uri.parse('https://music.youtube.com/browse/MPREb_123'),
          ),
          '/album/MPREb_123',
        );
        expect(
          AppRoutes.resolveDeepLink(Uri.parse('orbitune://song/local_1')),
          '/song/local_1',
        );
        expect(
          AppRoutes.resolveDeepLink(Uri.parse('orbitune://settings')),
          '/settings',
        );
        expect(
          AppRoutes.resolveDeepLink(
            Uri.parse('https://example.com/watch?v=123'),
          ),
          isNull,
        );
      },
    );
  });
}
