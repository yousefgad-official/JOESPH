import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:joesph/app/app.dart';
import 'package:joesph/app/providers.dart';
import 'package:joesph/app/sections.dart';
import 'package:joesph/core/brand/brand.dart';
import 'package:joesph/data/db/app_database.dart';
import 'package:joesph/data/repositories/drift_category_repository.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';

/// The QR screen has two jobs: turn text into a code, and keep what was read.
///
/// The code only appears once there is text to encode, and a button that would
/// record nothing stays disabled rather than looking live and doing nothing.
void main() {
  late AppDatabase db;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await DriftCategoryRepository(db).ensureDefaults();
  });

  tearDown(() async {
    await db.close();
  });

  Future<void> pumpQr(WidgetTester tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 2));
    });
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          splashDurationProvider.overrideWithValue(Duration.zero),
        ],
        child: const JoesphApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.grid_view_outlined));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(AppSection.qr.icon).last);
    await tester.pumpAndSettle();
  }

  testWidgets('the record button is disabled until there is text', (
    tester,
  ) async {
    await pumpQr(tester);

    final button = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'حفظ في السجل'),
    );
    expect(button.onPressed, isNull);
  });

  testWidgets('typing text enables the record button', (tester) async {
    await pumpQr(tester);

    await tester.enterText(
      find.widgetWithText(TextField, 'أو الصق النص أو الرابط هنا'),
      'https://example.com/visit',
    );
    await tester.pumpAndSettle();

    final button = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'حفظ في السجل'),
    );
    expect(button.onPressed, isNotNull);
  });

  testWidgets('the create tab draws a code from the text, and only then', (
    tester,
  ) async {
    await pumpQr(tester);

    await tester.tap(find.text('إنشاء'));
    await tester.pumpAndSettle();
    expect(find.byType(QrImageView), findsNothing);

    await tester.enterText(
      find.widgetWithText(TextField, 'النص أو الرابط'),
      'JOESPH 0.3.0',
    );
    await tester.pumpAndSettle();

    // The modules keep the brand navy rather than following the theme: a code
    // drawn on a dark surface stops scanning.
    final code = tester.widget<QrImageView>(find.byType(QrImageView));
    expect(code.eyeStyle.color, Brand.darkNavy);
    expect(code.dataModuleStyle.color, Brand.darkNavy);
  });
}
