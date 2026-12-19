import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbitune/core/utils/artwork_compressor.dart';

Future<Uint8List> _createSolidPngBytes(int width, int height) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  final paint = Paint()..color = const Color(0xFF4F46E5);
  canvas.drawRect(
    Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
    paint,
  );
  final picture = recorder.endRecording();
  final image = await picture.toImage(width, height);
  final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  picture.dispose();
  return byteData!.buffer.asUint8List();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ArtworkCompressor', () {
    test('downscales oversized images and preserves small images', () async {
      final largeBytes = await _createSolidPngBytes(1024, 768);
      final compressed = await ArtworkCompressor.compressImageBytes(
        largeBytes,
        originalExtension: '.png',
        maxDimension: 512,
      );
      expect(compressed.wasCompressed, isTrue);
      expect(compressed.extension, '.png');
      final codec = await ui.instantiateImageCodec(compressed.bytes);
      final frame = await codec.getNextFrame();
      expect(frame.image.width, lessThanOrEqualTo(512));
      expect(frame.image.height, lessThanOrEqualTo(512));
      frame.image.dispose();
      codec.dispose();

      final smallBytes = await _createSolidPngBytes(128, 128);
      final untouched = await ArtworkCompressor.compressImageBytes(
        smallBytes,
        originalExtension: '.png',
        maxDimension: 512,
      );
      expect(untouched.wasCompressed, isFalse);
      expect(untouched.bytes, smallBytes);
    });
  });
}
