import 'dart:typed_data';

import 'package:flutter/foundation.dart' show compute;
import 'package:material_ui/material_ui.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/l10n/keys.dart';
import '../../core/scanner/page_image.dart';
import '../../core/theme/tokens.dart';
import '../common/toast.dart';

/// The four corners of the page, dragged by hand and then straightened.
///
/// The page outline starts where [PageImage.detectPageCorners] found it, so on
/// a normal photo the user only has to nudge a corner or two. The work happens
/// off the main isolate: a phone photo is millions of pixels.
class ScanCropPage extends StatefulWidget {
  const ScanCropPage({super.key, required this.bytes});

  final Uint8List bytes;

  static Future<Uint8List?> open(BuildContext context, Uint8List bytes) {
    return Navigator.of(context).push<Uint8List>(
      MaterialPageRoute<Uint8List>(builder: (_) => ScanCropPage(bytes: bytes)),
    );
  }

  @override
  State<ScanCropPage> createState() => _ScanCropPageState();
}

/// Below this size the corner search runs inline; above it, on an isolate.
const int _inlineLimit = 2 * 1024 * 1024;

class _ScanCropPageState extends State<ScanCropPage> {
  late final (int, int) _size = PageImage.sizeOf(widget.bytes);
  /// The outline the page's own edges suggest. Found on a background isolate
  /// as soon as the screen opens: the search reads every pixel, and doing it
  /// on the frame thread froze the screen for the first frames.
  late List<ScanCorner> _corners = _defaultCorners();
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _detect();
  }

  /// Small pages are searched here and now: the work is a few milliseconds and
  /// the outline is on screen from the first frame. A camera-sized page goes to
  /// an isolate, where the same work cannot stall the screen.
  Future<void> _detect() async {
    final found = widget.bytes.length <= _inlineLimit
        ? PageImage.detectPageCorners(widget.bytes)
        : await compute(PageImage.detectPageCorners, widget.bytes);
    if (!mounted || found.length != 4) return;
    setState(() => _corners = found);
  }

  List<ScanCorner> _defaultCorners() {
    final (width, height) = _size;
    final dx = width * 0.05;
    final dy = height * 0.05;
    return [
      (x: dx, y: dy),
      (x: width - dx, y: dy),
      (x: width - dx, y: height - dy),
      (x: dx, y: height - dy),
    ];
  }

  Future<void> _findEdges() async {
    setState(() => _busy = true);
    final found = await compute(PageImage.detectPageCorners, widget.bytes);
    if (!mounted) return;
    setState(() => _busy = false);
    if (found.length != 4) {
      showToast(context, context.strings.t(L.scanStraightenFailed));
      return;
    }
    setState(() => _corners = found);
  }

  Future<void> _straighten() async {
    setState(() => _busy = true);
    try {
      final flat = <double>[
        for (final corner in _corners) ...[corner.x, corner.y],
      ];
      final result = await compute(_rectifyInBackground, {
        'bytes': widget.bytes,
        'corners': flat,
      });
      if (!mounted) return;
      Navigator.of(context).pop(result);
    } catch (_) {
      if (!mounted) return;
      showToast(context, context.strings.t(L.scanStraightenFailed));
      setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final theme = Theme.of(context);
    final (width, height) = _size;
    return Scaffold(
      appBar: AppBar(title: Text(strings.t(L.scanStraighten))),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: LayoutBuilder(
                builder: (context, box) {
                  final rect = _fitted(box.biggest, width, height);
                  if (rect.isEmpty) return const SizedBox.shrink();
                  return Stack(
                    children: [
                      Positioned.fromRect(
                        rect: rect,
                        child: Image.memory(
                          widget.bytes,
                          fit: BoxFit.fill,
                          gaplessPlayback: true,
                        ),
                      ),
                      Positioned.fromRect(
                        rect: rect,
                        child: CustomPaint(
                          painter: _QuadPainter(
                            corners: _corners,
                            imageWidth: width,
                            imageHeight: height,
                            color: theme.colorScheme.primary,
                          ),
                        ),
                      ),
                      for (var i = 0; i < _corners.length; i++)
                        _handle(context, i, rect, width, height),
                    ],
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(Space.m),
              child: Column(
                children: [
                  Text(
                    strings.t(L.scanStraightenHint),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: Space.s),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _busy ? null : _findEdges,
                          icon: const Icon(Icons.auto_fix_high_outlined),
                          label: Text(strings.t(L.scanStraightenAuto)),
                        ),
                      ),
                      const SizedBox(width: Space.s),
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: _busy ? null : _straighten,
                          icon: const Icon(Icons.crop_free),
                          label: Text(strings.t(L.scanStraightenDone)),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _handle(
    BuildContext context,
    int index,
    Rect rect,
    int width,
    int height,
  ) {
    final corner = _corners[index];
    final point = Offset(
      rect.left + corner.x * rect.width / width,
      rect.top + corner.y * rect.height / height,
    );
    const size = 44.0;
    return Positioned(
      left: point.dx - size / 2,
      top: point.dy - size / 2,
      child: GestureDetector(
        key: Key('scan-corner-$index'),
        behavior: HitTestBehavior.opaque,
        onPanUpdate: (details) => setState(() {
          final next = (
            x: (corner.x + details.delta.dx * width / rect.width)
                .clamp(0, width.toDouble())
                .toDouble(),
            y: (corner.y + details.delta.dy * height / rect.height)
                .clamp(0, height.toDouble())
                .toDouble(),
          );
          _corners = [
            for (var i = 0; i < _corners.length; i++)
              if (i == index) next else _corners[i],
          ];
        }),
        child: SizedBox(
          width: size,
          height: size,
          child: Center(
            child: Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Theme.of(context).colorScheme.primary,
                border: Border.all(
                  color: Theme.of(context).colorScheme.onPrimary,
                  width: 2,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Rect _fitted(Size box, int width, int height) {
    if (width == 0 || height == 0 || box.isEmpty) return Rect.zero;
    final scale = box.width / width < box.height / height
        ? box.width / width
        : box.height / height;
    final fittedWidth = width * scale;
    final fittedHeight = height * scale;
    return Rect.fromLTWH(
      (box.width - fittedWidth) / 2,
      (box.height - fittedHeight) / 2,
      fittedWidth,
      fittedHeight,
    );
  }
}

Uint8List _rectifyInBackground(Map<String, dynamic> job) {
  final bytes = job['bytes'] as Uint8List;
  final flat = job['corners'] as List<double>;
  final corners = [
    for (var i = 0; i < flat.length; i += 2) (x: flat[i], y: flat[i + 1]),
  ];
  return PageImage.rectify(bytes, corners);
}

/// Draws the outline the corners make, so the user sees which part of the
/// photo is going to become the page.
class _QuadPainter extends CustomPainter {
  const _QuadPainter({
    required this.corners,
    required this.imageWidth,
    required this.imageHeight,
    required this.color,
  });

  final List<ScanCorner> corners;
  final int imageWidth;
  final int imageHeight;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (corners.length != 4 || size.isEmpty) return;
    // The corners are in image pixels and the painter fills the image rect, so
    // they scale by the image's own size. Scaling by the largest corner instead
    // pushed the outline past the page, which is what the emulator showed.
    if (imageWidth <= 0 || imageHeight <= 0) return;
    final path = Path()
      ..addPolygon([
        for (final corner in corners)
          Offset(
            corner.x / imageWidth * size.width,
            corner.y / imageHeight * size.height,
          ),
      ], true);
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(_QuadPainter oldDelegate) =>
      oldDelegate.corners != corners ||
      oldDelegate.color != color ||
      oldDelegate.imageWidth != imageWidth ||
      oldDelegate.imageHeight != imageHeight;
}
