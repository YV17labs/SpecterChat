import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:specterchat/core/image_mime.dart';

void main() {
  test('sniffImageMime recognises the supported formats only', () {
    expect(
      sniffImageMime(Uint8List.fromList([0x89, 0x50, 0x4E, 0x47, 0, 0, 0, 0])),
      'image/png',
    );
    expect(
      sniffImageMime(Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0])),
      'image/jpeg',
    );
    expect(sniffImageMime(Uint8List.fromList('GIF89a'.codeUnits)), 'image/gif');
    expect(
      sniffImageMime(
        Uint8List.fromList([
          ...'RIFF'.codeUnits,
          0,
          0,
          0,
          0,
          ...'WEBP'.codeUnits,
        ]),
      ),
      'image/webp',
    );
    expect(sniffImageMime(Uint8List.fromList('%PDF-1.4'.codeUnits)), isNull);
    expect(sniffImageMime(Uint8List(0)), isNull);
  });

  test('every accepted MIME type has an extension for dialog filters', () {
    for (final mime in kImageMimeTypes) {
      final ext = mime.split('/').last;
      expect(kImageExtensions, contains(ext == 'jpeg' ? 'jpg' : ext));
    }
  });

  group('imageSizeOf reads the header, all four formats', () {
    List<int> le(int v, int bytes) => [
      for (var i = 0; i < bytes; i++) (v >> (8 * i)) & 0xFF,
    ];
    List<int> be(int v, int bytes) => le(v, bytes).reversed.toList();
    Uint8List webp(String chunk, List<int> payload) => Uint8List.fromList([
      ...'RIFF'.codeUnits,
      ...le(4 + 8 + payload.length, 4),
      ...'WEBP'.codeUnits,
      ...chunk.codeUnits,
      ...le(payload.length, 4),
      ...payload,
    ]);
    const size = (width: 1023, height: 683);

    test('PNG, from IHDR', () {
      final png = Uint8List.fromList([
        0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, //
        ...be(13, 4), ...'IHDR'.codeUnits, ...be(1023, 4), ...be(683, 4),
      ]);
      expect(imageSizeOf(png), size);
      expect(imageSizeOf(Uint8List.sublistView(png, 0, 20)), isNull);
    });

    test('GIF, from the logical screen', () {
      final gif = Uint8List.fromList([
        ...'GIF89a'.codeUnits,
        ...le(1023, 2),
        ...le(683, 2),
      ]);
      expect(imageSizeOf(gif), size);
    });

    test('JPEG, from the frame header after the segments before it', () {
      final jpeg = Uint8List.fromList([
        0xFF, 0xD8, //
        0xFF, 0xE0, ...be(16, 2), ...List.filled(14, 0), // APP0
        0xFF, 0xC4, ...be(4, 2), 0, 0, // a Huffman table is no frame
        0xFF, 0xFF, // fill byte
        0xFF, 0xC2, ...be(17, 2), 8, ...be(683, 2), ...be(1023, 2), 3,
      ]);
      expect(imageSizeOf(jpeg), size);
      // The scan starts with no frame header met.
      expect(
        imageSizeOf(Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xDA, 0, 2])),
        isNull,
      );
    });

    test('WebP: lossy, lossless and extended', () {
      expect(
        imageSizeOf(
          webp('VP8 ', [
            0, 0, 0, 0x9D, 0x01, 0x2A, //
            ...le(1023, 2), ...le(683, 2),
          ]),
        ),
        size,
      );
      expect(
        imageSizeOf(webp('VP8L', [0x2F, ...le(1022 | 682 << 14, 4)])),
        size,
      );
      expect(
        imageSizeOf(
          webp('VP8X', [0x10, 0, 0, 0, ...le(1022, 3), ...le(682, 3)]),
        ),
        size,
      );
    });

    test('null for what is not an accepted picture', () {
      expect(imageSizeOf(Uint8List.fromList('%PDF-1.4'.codeUnits)), isNull);
      expect(imageSizeOf(Uint8List(0)), isNull);
    });
  });
}
