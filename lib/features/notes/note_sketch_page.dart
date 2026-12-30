import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/tokens.dart';

/// A page of paper for a sketch, kept with the note it belongs to.
///
/// The drawing is rasterised on save and handed back as PNG bytes: a note can
/// carry a picture the app did not have to invent a format for, and the same
/// picture opens anywhere the note's other files open.
class NoteSketchPage extends StatefulWidget {
  const NoteSketchPage({super.key});

  @override
  State<NoteSketchPage> createState() => _NoteSketchPageState();
}

class _NoteSketchPageState extends State<NoteSketchPage> {
  final _strokes = <_Stroke>[];
  final _key = GlobalKey();
  Color _color = const Color(0xFF1B1B1F);
  double _width = 4;

  static const _palette = <Color>[
    Color(0xFF1B1B1F),
    Color(0xFFEB5757),
    Color(0xFFF2994A),
    Color(0xFF27AE60),
    Color(0xFF2D9CDB),
    Color(0xFF9B51E0),
  ];

  void _start(Offset point) {
    setState(
      () =>
          _strokes.add(_Stroke(color: _color, width: _width, points: [point])),
    );
  }

  void _extend(Offset point) {
    if (_strokes.isEmpty) return;
    setState(() => _strokes.last.points.add(point));
  }

  Future<void> _save() async {
    final boundary =
        _key.currentContext?.findRenderObject() as RenderRepaintBoundary?;
    if (boundary == null) return;
    final image = await boundary.toImage(pixelRatio: 2.5);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    if (data == null || !mounted) return;
    Navigator.of(context).pop(Uint8List.view(data.buffer));
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(strings.t('sketch')),
        actions: [
          IconButton(
            tooltip: strings.t('undo'),
            onPressed: _strokes.isEmpty
                ? null
                : () => setState(() => _strokes.removeLast()),
            icon: const Icon(Icons.undo),
          ),
          IconButton(
            tooltip: strings.t('clearAll'),
            onPressed: _strokes.isEmpty
                ? null
                : () => setState(() => _strokes.clear()),
            icon: const Icon(Icons.delete_sweep_outlined),
          ),
          IconButton(
            tooltip: strings.t('save'),
            onPressed: _save,
            icon: const Icon(Icons.check),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Container(
                margin: const EdgeInsets.all(Space.m),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: theme.dividerColor),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: RepaintBoundary(
                    key: _key,
                    child: GestureDetector(
                      onPanStart: (details) => _start(details.localPosition),
                      onPanUpdate: (details) => _extend(details.localPosition),
                      child: CustomPaint(
                        painter: _SketchPainter(_strokes),
                        size: Size.infinite,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Space.m),
              child: Row(
                children: [
                  for (final color in _palette)
                    Padding(
                      padding: const EdgeInsetsDirectional.only(end: Space.xs),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(20),
                        onTap: () => setState(() => _color = color),
                        child: Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: color,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: _color == color
                                  ? context.colors.brand
                                  : Colors.transparent,
                              width: 2.5,
                            ),
                          ),
                        ),
                      ),
                    ),
                  const Spacer(),
                  for (final width in const [2.0, 4.0, 8.0])
                    Padding(
                      padding: const EdgeInsetsDirectional.only(start: Space.xs),
                      child: ChoiceChip(
                        label: Text(
                          width.toInt().toString(),
                          style: const TextStyle(fontSize: 11),
                        ),
                        selected: _width == width,
                        onSelected: (_) => setState(() => _width = width),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: Space.m),
          ],
        ),
      ),
    );
  }
}

class _Stroke {
  _Stroke({required this.color, required this.width, required this.points});

  final Color color;
  final double width;
  final List<Offset> points;
}

class _SketchPainter extends CustomPainter {
  _SketchPainter(this.strokes);

  final List<_Stroke> strokes;

  @override
  void paint(Canvas canvas, Size size) {
    for (final stroke in strokes) {
      if (stroke.points.isEmpty) continue;
      final paint = Paint()
        ..color = stroke.color
        ..strokeWidth = stroke.width
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke;
      if (stroke.points.length == 1) {
        canvas.drawCircle(
          stroke.points.first,
          stroke.width / 2,
          paint..style = PaintingStyle.fill,
        );
        continue;
      }
      final path = Path()
        ..moveTo(stroke.points.first.dx, stroke.points.first.dy);
      for (final point in stroke.points.skip(1)) {
        path.lineTo(point.dx, point.dy);
      }
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(_SketchPainter oldDelegate) => true;
}
