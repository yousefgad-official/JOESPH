import 'dart:io';
import 'dart:math' as math;

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/app/app.dart';
import 'package:joesph/app/providers.dart';
import 'package:joesph/app/sections.dart';
import 'package:joesph/core/l10n/app_strings.dart';
import 'package:joesph/core/l10n/keys.dart';
import 'package:joesph/core/l10n/screens_strings.dart';
import 'package:joesph/core/theme/app_colors.dart';
import 'package:joesph/data/db/app_database.dart';
import 'package:joesph/data/repositories/drift_category_repository.dart';
import 'package:joesph/domain/models/app_settings.dart';
import 'package:joesph/features/worship/adhkar_library.dart';
import 'package:material_ui/material_ui.dart';

/// What a line of text and an icon need to be readable against what is behind
/// them. Text: 4.5:1. Icons and other non-text marks: 3:1.
const _textMinimum = 4.5;
const _iconMinimum = 3.0;

double _channel(double c) =>
    c <= 0.03928 ? c / 12.92 : math.pow((c + 0.055) / 1.055, 2.4).toDouble();

double luminance(Color color) =>
    0.2126 * _channel(color.r) +
    0.7152 * _channel(color.g) +
    0.0722 * _channel(color.b);

double contrast(Color a, Color b) {
  final la = luminance(a);
  final lb = luminance(b);
  final hi = math.max(la, lb);
  final lo = math.min(la, lb);
  return (hi + 0.05) / (lo + 0.05);
}

/// The colour actually painted behind a widget: the nearest ancestor that
/// paints one, or the page background when nothing does.
Color? _paintedBehind(Element element) {
  Color? found;
  element.visitAncestorElements((ancestor) {
    final widget = ancestor.widget;
    Color? colour;
    if (widget is ColoredBox) colour = widget.color;
    if (widget is Material) colour = widget.color;
    if (widget is Card) colour = widget.color;
    if (widget is DecoratedBox) {
      final decoration = widget.decoration;
      if (decoration is BoxDecoration) colour = decoration.color;
    }
    if (colour != null && colour.a > 0.9) {
      found = colour;
      return false;
    }
    return true;
  });
  return found;
}

void main() {
  late AppDatabase db;

  // An asset load is real file IO, which a widget test does not run: the adhkar
  // screen would sit on its spinner and the walk would never settle.
  final chapters = AdhkarLibrary.parse(
    File(AdhkarLibrary.assetPath).readAsStringSync(),
  );

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await DriftCategoryRepository(db).ensureDefaults();
  });

  tearDown(() async => db.close());

  /// A colour as it lands on the screen: a translucent one is blended with
  /// what is behind it, because that is what the eye reads.
  Color flatten(Color colour, Color behind) {
    if (colour.a >= 0.999) return colour;
    final a = colour.a;
    return Color.from(
      alpha: 1,
      red: colour.r * a + behind.r * (1 - a),
      green: colour.g * a + behind.g * (1 - a),
      blue: colour.b * a + behind.b * (1 - a),
    );
  }

  /// Every failing pair on the screen, as "text · ratio".
  List<String> failures(WidgetTester tester, Color pageBackground) {
    final out = <String>[];
    for (final element in find.byType(Text).evaluate()) {
      final widget = element.widget as Text;
      final label = (widget.data ?? '').trim();
      if (label.isEmpty) continue;
      final raw =
          widget.style?.color ??
          DefaultTextStyle.of(element).style.color ??
          const Color(0xFF000000);
      final behind = _paintedBehind(element) ?? pageBackground;
      final colour = flatten(raw, behind);
      final ratio = contrast(colour, behind);
      // Nothing is exempt, including a disabled control: its label is still a
      // line of text the user reads, so it is drawn in textDisabled on the
      // disabled fill, which clears the minimum.
      if (ratio < _textMinimum) {
        out.add('"$label" ${ratio.toStringAsFixed(2)}:1');
      }
    }
    for (final element in find.byType(Icon).evaluate()) {
      final widget = element.widget as Icon;
      final raw =
          widget.color ??
          IconTheme.of(element).color ??
          const Color(0xFF000000);
      final behind = _paintedBehind(element) ?? pageBackground;
      final colour = flatten(raw, behind);
      final ratio = contrast(colour, behind);
      if (ratio < _iconMinimum) {
        out.add('icon ${widget.icon?.codePoint} ${ratio.toStringAsFixed(2)}:1');
      }
    }
    return out;
  }

  testWidgets('the palette itself carries readable text in both themes', (
    tester,
  ) async {
    for (final colours in [JoesphColors.light, JoesphColors.dark]) {
      for (final pair in [
        ('textPrimary', colours.textPrimary, colours.surface),
        ('textPrimary on bg', colours.textPrimary, colours.bg),
        ('textSecondary', colours.textSecondary, colours.surface),
        ('textTertiary', colours.textTertiary, colours.surface),
        ('textTertiary on bg', colours.textTertiary, colours.bg),
        ('onPrimary', colours.onPrimary, colours.primary),
        ('onBrand', colours.onBrand, colours.brand),
        ('onSurfaceVariant', colours.textSecondary, colours.surfaceAlt),
      ]) {
        final ratio = contrast(pair.$2, pair.$3);
        expect(
          ratio,
          greaterThanOrEqualTo(_textMinimum),
          reason:
              '${colours.isDark ? 'dark' : 'light'} ${pair.$1} reads '
              '${ratio.toStringAsFixed(2)}:1',
        );
      }
    }
  });

  test('card edges remain visible against both card surfaces', () {
    for (final colours in [JoesphColors.light, JoesphColors.dark]) {
      for (final background in [colours.surface, colours.surfaceAlt]) {
        final ratio = contrast(colours.border, background);
        expect(
          ratio,
          greaterThanOrEqualTo(_iconMinimum),
          reason:
              '${colours.isDark ? 'dark' : 'light'} card edge reads '
              '${ratio.toStringAsFixed(2)}:1',
        );
      }
    }
  });

  testWidgets('the sections carry readable text in both themes', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1236, 2745);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 2));
    });

    final all = <String>[];
    for (final mode in [ThemeMode.light, ThemeMode.dark]) {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            databaseProvider.overrideWithValue(db),
            splashDurationProvider.overrideWithValue(Duration.zero),
            adhkarLibraryProvider.overrideWith((ref) => chapters),
            settingsProvider.overrideWith(
              (ref) => Stream.value(
                AppSettings(languageCode: 'ar', themeMode: mode),
              ),
            ),
          ],
          child: const JoesphApp(),
        ),
      );
      await tester.pumpAndSettle();

      final background = mode == ThemeMode.dark
          ? JoesphColors.dark.bg
          : JoesphColors.light.bg;
      final found = <String>[];
      final strings = tester.element(find.byType(Scaffold).first).strings;

      // Home is where the app opens.
      found.addAll(failures(tester, background).map((f) => 'home · $f'));

      // Every other section opens from the الأدوات sheet, which is how a thumb
      // reaches the ones the bar does not carry.
      for (final section in AppSection.values) {
        if (section == AppSection.home) continue;
        await tester.tap(find.text(strings.t(S.navTools)).last);
        await tester.pumpAndSettle();
        final row = find.text(strings.t(section.labelKey));
        if (row.evaluate().isEmpty) {
          await tester.scrollUntilVisible(
            row,
            200,
            scrollable: find.byType(Scrollable).last,
          );
        }
        await tester.tap(row.last);
        await tester.pumpAndSettle();
        for (var i = 0; i < 6; i++) {
          await tester.pump(const Duration(milliseconds: 120));
        }
        found.addAll(
          failures(tester, background).map((f) => '${section.name} · $f'),
        );
        // Back to home, so the next sheet opens over the same place.
        await tester.tap(find.text(strings.t(L.navHome)).last);
        await tester.pumpAndSettle();
      }

      all.addAll(
        found.map((f) => '${mode == ThemeMode.dark ? 'dark' : 'light'} · $f'),
      );
    }

    expect(all, isEmpty, reason: 'contrast failures:\n${all.join('\n')}');
  });
}
