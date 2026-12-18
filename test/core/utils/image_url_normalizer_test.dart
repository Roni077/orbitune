import 'package:flutter_test/flutter_test.dart';
import 'package:orbitune/core/utils/image_url_normalizer.dart';
import 'package:orbitune/features/settings/domain/app_settings.dart';

void main() {
  group('ImageUrlNormalizer', () {
    test('scales googleusercontent URLs for low, medium, and high quality', () {
      const raw =
          'https://lh3.googleusercontent.com/abc123=w120-h120-l90-rj';

      final low = ImageUrlNormalizer.resolve(
        raw,
        quality: ThumbnailQualityPreference.low,
        logicalSize: 132,
      );
      final med = ImageUrlNormalizer.resolve(
        raw,
        quality: ThumbnailQualityPreference.medium,
        logicalSize: 132,
      );
      final high = ImageUrlNormalizer.resolve(
        raw,
        quality: ThumbnailQualityPreference.high,
        logicalSize: 240,
      );

      expect(low, contains('=w132-h132-l90-rj'));
      expect(med, contains('=w198-h198-l90-rj'));
      expect(high, contains('=w600-h600-l90-rj'));
    });

    test('upgrades protocol-relative and ytimg URLs cleanly', () {
      final resolved = ImageUrlNormalizer.resolve(
        '//i.ytimg.com/vi/xyz123/default.jpg',
        quality: ThumbnailQualityPreference.high,
        logicalSize: 240,
      );
      expect(resolved, 'https://i.ytimg.com/vi/xyz123/sddefault.jpg');
    });
  });
}
