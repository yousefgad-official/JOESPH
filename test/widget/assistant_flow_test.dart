import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/app/app.dart';
import 'package:joesph/app/providers.dart';
import 'package:joesph/core/l10n/app_strings.dart';
import 'package:joesph/data/db/app_database.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  late AppDatabase db;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
  });

  tearDown(() => db.close());

  testWidgets('the assistant opens on a phone without a layout error', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 1));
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

    final strings = tester
        .element(find.byType(Scaffold).first)
        .strings;
    await tester.tap(find.text(strings.t('more')).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text(strings.t('assistant')).first);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text(strings.t('assistantNotConfigured')), findsOneWidget);
  });

  testWidgets('the QR create tab lays out on a phone and keeps its actions', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 1));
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

    final strings = tester.element(find.byType(Scaffold).first).strings;
    await tester.tap(find.text(strings.t('more')).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text(strings.t('qr')).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text(strings.t('qrCreateTab')).first);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, strings.t('qrPayloadHint')).first,
      'https://example.com',
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text(strings.t('qrRecord')), findsOneWidget);
  });
}
