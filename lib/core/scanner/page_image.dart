import 'dart:typed_data';

import 'package:image/image.dart' as img;

/// What the scanner does to a captured page before it becomes a PDF page.
enum ScanFilter { original, grayscale, contrast }

/// Pure image work, so it can be tested without a camera or a device.
class PageImage {
  const PageImage._();

  /// Turns a page a quarter turn at a time. One turn swaps width and height.
  static Uint8List rotate(Uint8List bytes, int quarterTurns) {
    final decoded = img.decodeImage(bytes);
    if (decoded == null) return bytes;
    final turns = quarterTurns % 4;
    if (turns == 0) return bytes;
    final turned = img.copyRotate(decoded, angle: turns * 90);
    return Uint8List.fromList(img.encodeJpg(turned, quality: 90));
  }

  /// Makes the page readable as paper: grey removes colour casts from a phone
  /// photo, contrast pulls the ink away from the page.
  static Uint8List apply(Uint8List bytes, ScanFilter filter) {
    if (filter == ScanFilter.original) return bytes;
    final decoded = img.decodeImage(bytes);
    if (decoded == null) return bytes;
    final processed = switch (filter) {
      ScanFilter.original => decoded,
      ScanFilter.grayscale => img.grayscale(decoded),
      ScanFilter.contrast => img.adjustColor(decoded, contrast: 1.25),
    };
    return Uint8List.fromList(img.encodeJpg(processed, quality: 90));
  }

  /// Width and height of an encoded image, for the PDF layout.
  static (int, int) sizeOf(Uint8List bytes) {
    final decoded = img.decodeImage(bytes);
    if (decoded == null) return (0, 0);
    return (decoded.width, decoded.height);
  }
}
