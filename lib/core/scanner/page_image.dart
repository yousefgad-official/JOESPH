import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;

/// What the scanner does to a captured page before it becomes a PDF page.
enum ScanFilter { original, grayscale, contrast }

/// A corner of a page as the user dragged it: x and y in image pixels.
typedef ScanCorner = ({double x, double y});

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

  /// Finds the page in a photo: a bright sheet on a darker desk.
  ///
  /// Returns the four corners clockwise from the top left, in image pixels, or
  /// an empty list when the photo is too flat to tell a page from its
  /// background. It works on a small copy: the outline only needs to be found
  /// to a few pixels, and the user can drag it afterwards.
  static List<ScanCorner> detectPageCorners(Uint8List bytes) {
    final decoded = img.decodeImage(bytes);
    if (decoded == null) return const [];
    final width = decoded.width > 240 ? 240 : decoded.width;
    final height = (decoded.height * width / decoded.width).round().clamp(1, 4000);
    final small = img.copyResize(decoded, width: width, height: height);

    final luminance = List<double>.filled(width * height, 0);
    var minLuminance = 255.0;
    var maxLuminance = 0.0;
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        final pixel = small.getPixel(x, y);
        final value = 0.299 * pixel.r + 0.587 * pixel.g + 0.114 * pixel.b;
        luminance[y * width + x] = value;
        if (value < minLuminance) minLuminance = value;
        if (value > maxLuminance) maxLuminance = value;
      }
    }
    if (maxLuminance - minLuminance < 40) return const [];
    final threshold = minLuminance + (maxLuminance - minLuminance) * 0.6;
    bool isPage(int x, int y) => luminance[y * width + x] >= threshold;

    final rowsNeeded = (width * 0.15).round().clamp(1, width);
    int? top;
    int? bottom;
    for (var y = 0; y < height; y++) {
      var count = 0;
      for (var x = 0; x < width; x++) {
        if (isPage(x, y)) count++;
      }
      if (count >= rowsNeeded) {
        top ??= y;
        bottom = y;
      }
    }
    final columnsNeeded = (height * 0.15).round().clamp(1, height);
    int? left;
    int? right;
    for (var x = 0; x < width; x++) {
      var count = 0;
      for (var y = 0; y < height; y++) {
        if (isPage(x, y)) count++;
      }
      if (count >= columnsNeeded) {
        left ??= x;
        right = x;
      }
    }
    if (top == null || bottom == null || left == null || right == null) {
      return const [];
    }

    (int, int) spanAt(int y) {
      var first = -1;
      var last = -1;
      for (var x = 0; x < width; x++) {
        if (!isPage(x, y)) continue;
        if (first < 0) first = x;
        last = x;
      }
      return (first < 0 ? left! : first, last < 0 ? right! : last);
    }

    final (topLeftX, topRightX) = spanAt(top);
    final (bottomLeftX, bottomRightX) = spanAt(bottom);
    final scaleX = decoded.width / width;
    final scaleY = decoded.height / height;
    return [
      (x: topLeftX * scaleX, y: top * scaleY),
      (x: topRightX * scaleX, y: top * scaleY),
      (x: bottomRightX * scaleX, y: bottom * scaleY),
      (x: bottomLeftX * scaleX, y: bottom * scaleY),
    ];
  }

  /// Straightens a page photographed at an angle.
  ///
  /// [corners] are the four corners of the page in the photo, clockwise from
  /// the top left. The result is the page as if it had been shot square on:
  /// the output size comes from the quad, and every output pixel is sampled
  /// back through the inverse perspective transform.
  static Uint8List rectify(Uint8List bytes, List<ScanCorner> corners) {
    if (corners.length != 4) return bytes;
    final source = img.decodeImage(bytes);
    if (source == null) return bytes;

    final topLeft = corners[0];
    final topRight = corners[1];
    final bottomRight = corners[2];
    final bottomLeft = corners[3];

    double distance(ScanCorner a, ScanCorner b) {
      final dx = a.x - b.x;
      final dy = a.y - b.y;
      return math.sqrt(dx * dx + dy * dy);
    }

    final width = [
      distance(topLeft, topRight),
      distance(bottomLeft, bottomRight),
    ].reduce((a, b) => a > b ? a : b).round().clamp(1, 4000);
    final height = [
      distance(topLeft, bottomLeft),
      distance(topRight, bottomRight),
    ].reduce((a, b) => a > b ? a : b).round().clamp(1, 4000);

    final destination = <ScanCorner>[
      (x: 0.0, y: 0.0),
      (x: width.toDouble(), y: 0.0),
      (x: width.toDouble(), y: height.toDouble()),
      (x: 0.0, y: height.toDouble()),
    ];

    final matrix = _homography(destination, corners);
    if (matrix == null) return bytes;

    final output = img.Image(width: width, height: height);
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        final denominator = matrix[6] * x + matrix[7] * y + 1;
        if (denominator.abs() < 1e-9) continue;
        final sourceX =
            (matrix[0] * x + matrix[1] * y + matrix[2]) / denominator;
        final sourceY =
            (matrix[3] * x + matrix[4] * y + matrix[5]) / denominator;
        if (sourceX < 0 ||
            sourceY < 0 ||
            sourceX >= source.width - 1 ||
            sourceY >= source.height - 1) {
          continue;
        }
        final x0 = sourceX.floor();
        final y0 = sourceY.floor();
        final fx = sourceX - x0;
        final fy = sourceY - y0;
        final p00 = source.getPixel(x0, y0);
        final p10 = source.getPixel(x0 + 1, y0);
        final p01 = source.getPixel(x0, y0 + 1);
        final p11 = source.getPixel(x0 + 1, y0 + 1);
        double mix(num a, num b, num c, num d) =>
            a * (1 - fx) * (1 - fy) +
            b * fx * (1 - fy) +
            c * (1 - fx) * fy +
            d * fx * fy;
        output.setPixelRgb(
          x,
          y,
          mix(p00.r, p10.r, p01.r, p11.r).round().clamp(0, 255),
          mix(p00.g, p10.g, p01.g, p11.g).round().clamp(0, 255),
          mix(p00.b, p10.b, p01.b, p11.b).round().clamp(0, 255),
        );
      }
    }
    return Uint8List.fromList(img.encodeJpg(output, quality: 90));
  }

  /// The transform (first eight coefficients of a 3x3 matrix) that maps
  /// [from] onto [to], solved from the four point pairs.
  static List<double>? _homography(List<ScanCorner> from, List<ScanCorner> to) {
    final rows = <List<double>>[];
    final values = <double>[];
    for (var i = 0; i < 4; i++) {
      final u = from[i].x;
      final v = from[i].y;
      final x = to[i].x;
      final y = to[i].y;
      rows.add([u, v, 1, 0, 0, 0, -u * x, -v * x]);
      values.add(x);
      rows.add([0, 0, 0, u, v, 1, -u * y, -v * y]);
      values.add(y);
    }
    for (var column = 0; column < 8; column++) {
      var pivot = column;
      for (var row = column + 1; row < 8; row++) {
        if (rows[row][column].abs() > rows[pivot][column].abs()) pivot = row;
      }
      if (rows[pivot][column].abs() < 1e-12) return null;
      final tempRow = rows[column];
      rows[column] = rows[pivot];
      rows[pivot] = tempRow;
      final tempValue = values[column];
      values[column] = values[pivot];
      values[pivot] = tempValue;

      final divisor = rows[column][column];
      for (var k = column; k < 8; k++) {
        rows[column][k] /= divisor;
      }
      values[column] /= divisor;

      for (var row = 0; row < 8; row++) {
        if (row == column) continue;
        final factor = rows[row][column];
        if (factor == 0) continue;
        for (var k = column; k < 8; k++) {
          rows[row][k] -= factor * rows[column][k];
        }
        values[row] -= factor * values[column];
      }
    }
    return values;
  }
}
