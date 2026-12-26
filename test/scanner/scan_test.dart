import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:joesph/core/scanner/page_image.dart';
import 'package:joesph/core/scanner/scan_pdf.dart';

Uint8List samplePage({int width = 60, int height = 90}) {
  final page = img.Image(width: width, height: height);
  img.fill(page, color: img.ColorRgb8(240, 220, 200));
  img.fillRect(
    page,
    x1: 10,
    y1: 10,
    x2: 40,
    y2: 30,
    color: img.ColorRgb8(20, 20, 20),
  );
  return Uint8List.fromList(img.encodeJpg(page));
}

void main() {
  test('a quarter turn swaps the page dimensions', () {
    final source = samplePage();
    final turned = PageImage.rotate(source, 1);
    final (width, height) = PageImage.sizeOf(turned);
    expect(width, 90);
    expect(height, 60);

    var back = source;
    for (var i = 0; i < 4; i++) {
      back = PageImage.rotate(back, 1);
    }
    final (backWidth, backHeight) = PageImage.sizeOf(back);
    expect(backWidth, 60);
    expect(backHeight, 90);
  });

  test('grey removes colour from the page', () {
    final grey = PageImage.apply(samplePage(), ScanFilter.grayscale);
    final decoded = img.decodeImage(grey)!;
    final pixel = decoded.getPixel(5, 5);
    expect(pixel.r, pixel.g);
    expect(pixel.g, pixel.b);
  });

  test('a page that is not an image is returned untouched', () {
    final junk = Uint8List.fromList([1, 2, 3, 4]);
    expect(PageImage.rotate(junk, 1), junk);
    expect(PageImage.apply(junk, ScanFilter.grayscale), junk);
  });

  test('the PDF has one page per scan, in order', () async {
    final pages = [
      PageImage.apply(samplePage(), ScanFilter.grayscale),
      PageImage.apply(samplePage(width: 90, height: 60), ScanFilter.contrast),
      samplePage(),
    ];
    final bytes = await ScanPdf.build(pages, title: 'عقد');
    expect(String.fromCharCodes(bytes.take(4)), '%PDF');
    // One page object per scan, counted the way a reader counts them.
    final text = String.fromCharCodes(bytes);
    expect(RegExp(r'/Type\s*/Page[^s]').allMatches(text).length, 3);
  });

  test('a square-on page keeps its size when rectified', () {
    final source = samplePage(width: 60, height: 90);
    final straight = PageImage.rectify(source, [
      (x: 0, y: 0),
      (x: 59, y: 0),
      (x: 59, y: 89),
      (x: 0, y: 89),
    ]);
    final (width, height) = PageImage.sizeOf(straight);
    expect(width, closeTo(59, 2));
    expect(height, closeTo(89, 2));
  });

  test('a page shot at an angle comes out as a rectangle', () {
    final source = samplePage(width: 120, height: 160);
    final skewed = PageImage.rectify(source, [
      (x: 20, y: 10),
      (x: 110, y: 30),
      (x: 100, y: 150),
      (x: 10, y: 130),
    ]);
    final (width, height) = PageImage.sizeOf(skewed);
    // The output is the page itself, not the whole frame.
    expect(width, lessThan(120));
    expect(height, lessThan(160));
    expect(width, greaterThan(60));
    expect(height, greaterThan(90));
  });

  test('rectify refuses anything that is not four corners', () {
    final source = samplePage();
    expect(PageImage.rectify(source, [(x: 0, y: 0)]), source);
  });

  detectTests();
}
/// A sheet of paper photographed at an angle: a bright quad on a dark desk.
Uint8List skewedPage({int width = 300, int height = 400}) {
  final image = img.Image(width: width, height: height);
  img.fill(image, color: img.ColorRgb8(30, 30, 34));
  for (var y = 40; y <= 360; y++) {
    final t = (y - 40) / 320;
    final left = (60 + (40 - 60) * t).round();
    final right = (240 + (260 - 240) * t).round();
    for (var x = left; x <= right; x++) {
      image.setPixelRgb(x, y, 240, 240, 235);
    }
  }
  return Uint8List.fromList(img.encodePng(image));
}

void detectTests() {
  test('the page edges are found where the paper is', () {
    final corners = PageImage.detectPageCorners(skewedPage());
    expect(corners, hasLength(4));
    final expected = [(60.0, 40.0), (240.0, 40.0), (260.0, 360.0), (40.0, 360.0)];
    for (var i = 0; i < 4; i++) {
      expect(corners[i].x, closeTo(expected[i].$1, 6));
      expect(corners[i].y, closeTo(expected[i].$2, 6));
    }
  });

  test('a flat photo has no page to find', () {
    final flat = img.Image(width: 120, height: 120);
    img.fill(flat, color: img.ColorRgb8(90, 90, 90));
    final bytes = Uint8List.fromList(img.encodePng(flat));
    expect(PageImage.detectPageCorners(bytes), isEmpty);
  });
}
