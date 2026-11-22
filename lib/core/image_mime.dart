import 'dart:typed_data';

/// Raster formats the app accepts, as the model servers accept them, with
/// the extension a saved file gets. The single table every other list here
/// derives from.
const Map<String, String> kImageExtensionByMime = {
  'image/png': 'png',
  'image/jpeg': 'jpg',
  'image/webp': 'webp',
  'image/gif': 'gif',
};

final List<String> kImageMimeTypes = kImageExtensionByMime.keys.toList(
  growable: false,
);

/// File extensions for dialog filters and drag-and-drop pre-checks — the
/// canonical ones plus the JPEG alias.
final List<String> kImageExtensions = [...kImageExtensionByMime.values, 'jpeg'];

/// Extension for a saved file of type [mime]; PNG when unknown.
String extensionForMime(String mime) => kImageExtensionByMime[mime] ?? 'png';

/// MIME type from the file's magic bytes — never from its extension, which
/// drag-and-drop and clipboard sources routinely get wrong. `null` when the
/// bytes are not one of [kImageMimeTypes].
String? sniffImageMime(Uint8List b) {
  if (b.length >= 8 &&
      b[0] == 0x89 &&
      b[1] == 0x50 &&
      b[2] == 0x4E &&
      b[3] == 0x47) {
    return 'image/png';
  }
  if (b.length >= 3 && b[0] == 0xFF && b[1] == 0xD8 && b[2] == 0xFF) {
    return 'image/jpeg';
  }
  if (b.length >= 6 &&
      b[0] == 0x47 &&
      b[1] == 0x49 &&
      b[2] == 0x46 &&
      b[3] == 0x38) {
    return 'image/gif';
  }
  if (b.length >= 12 &&
      b[0] == 0x52 &&
      b[1] == 0x49 &&
      b[2] == 0x46 &&
      b[3] == 0x46 &&
      b[8] == 0x57 &&
      b[9] == 0x45 &&
      b[10] == 0x42 &&
      b[11] == 0x50) {
    return 'image/webp';
  }
  return null;
}

/// A picture's size in pixels.
typedef ImageSize = ({int width, int height});

/// Pixel size read from the file's header, never decoded. `null` when the
/// bytes are not one of [kImageMimeTypes] or the header is cut short.
ImageSize? imageSizeOf(Uint8List b) => switch (sniffImageMime(b)) {
  'image/png' when b.length >= 24 => (width: _u32(b, 16), height: _u32(b, 20)),
  'image/gif' when b.length >= 10 => (
    width: b[6] | b[7] << 8,
    height: b[8] | b[9] << 8,
  ),
  'image/jpeg' => _jpegSize(b),
  'image/webp' when b.length >= 16 => _webpSize(b),
  _ => null,
};

int _u32(Uint8List b, int i) =>
    b[i] << 24 | b[i + 1] << 16 | b[i + 2] << 8 | b[i + 3];

/// The frame header (SOF) of a JPEG, found by walking the segments before
/// it; `null` when the scan starts first.
ImageSize? _jpegSize(Uint8List b) {
  var i = 2;
  while (i + 4 <= b.length) {
    if (b[i] != 0xFF) return null;
    final marker = b[i + 1];
    if (marker == 0xFF) {
      i++; // fill byte before a marker
    } else if (marker == 0x01 || (marker >= 0xD0 && marker <= 0xD9)) {
      i += 2; // a marker without a length
    } else if (marker == 0xDA) {
      return null;
    } else if (marker >= 0xC0 &&
        marker <= 0xCF &&
        marker != 0xC4 &&
        marker != 0xC8 &&
        marker != 0xCC) {
      if (i + 9 > b.length) return null;
      return (
        width: b[i + 7] << 8 | b[i + 8],
        height: b[i + 5] << 8 | b[i + 6],
      );
    } else {
      i += 2 + (b[i + 2] << 8 | b[i + 3]);
    }
  }
  return null;
}

/// The size a WebP declares: its canvas (VP8X), or the frame of a simple
/// lossy (VP8) or lossless (VP8L) file.
ImageSize? _webpSize(Uint8List b) => switch (String.fromCharCodes(b, 12, 16)) {
  'VP8X' when b.length >= 30 => (
    width: 1 + (b[24] | b[25] << 8 | b[26] << 16),
    height: 1 + (b[27] | b[28] << 8 | b[29] << 16),
  ),
  'VP8 ' when b.length >= 30 => (
    width: (b[26] | b[27] << 8) & 0x3FFF,
    height: (b[28] | b[29] << 8) & 0x3FFF,
  ),
  'VP8L' when b.length >= 25 && b[20] == 0x2F => (
    width: 1 + ((b[21] | b[22] << 8) & 0x3FFF),
    height: 1 + ((b[22] >> 6 | b[23] << 2 | b[24] << 10) & 0x3FFF),
  ),
  _ => null,
};
