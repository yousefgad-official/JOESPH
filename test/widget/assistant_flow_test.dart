import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/app/app.dart';
import 'package:joesph/app/providers.dart';
import 'package:joesph/core/assistant/assistant_key_store.dart';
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
          assistantKeyStoreProvider.overrideWithValue(
            InMemoryAssistantKeyStore(),
          ),
          splashDurationProvider.overrideWithValue(Duration.zero),
        ],
        child: const JoesphApp(),
      ),
    );
    await tester.pumpAndSettle();

    final strings = tester
        .element(find.byType(Scaffold).first)
        .strings;
    // The shell keeps five tabs; the rest live behind the tools tab.
    await tester.tap(find.byIcon(Icons.grid_view_outlined));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text(strings.t('assistant')).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text(strings.t('assistant')).last);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    // The state chip says where the assistant stands, in the screen's words.
    expect(find.text('مش متظبط'), findsOneWidget);

    // Sending with no provider must answer honestly and keep the list laid out.
    // The composer is the design system's field, and send is its suffix button.
    await tester.enterText(find.byType(TextField).last, 'ما هي مهامي اليوم؟');
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.send_rounded).first);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    // With no provider the answer is honest rather than a silent nothing.
    expect(find.text('مش متظبط'), findsOneWidget);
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
          assistantKeyStoreProvider.overrideWithValue(
            InMemoryAssistantKeyStore(),
          ),
          splashDurationProvider.overrideWithValue(Duration.zero),
        ],
        child: const JoesphApp(),
      ),
    );
    await tester.pumpAndSettle();

    final strings = tester.element(find.byType(Scaffold).first).strings;
    // The shell keeps five tabs; the rest live behind the tools tab.
    await tester.tap(find.byIcon(Icons.grid_view_outlined));
    await tester.pumpAndSettle();
    await tester.tap(find.text(strings.t('qr')).last);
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

  testWidgets('the assistant settings dialog lays out on a phone', (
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
          assistantKeyStoreProvider.overrideWithValue(
            InMemoryAssistantKeyStore(),
          ),
          splashDurationProvider.overrideWithValue(Duration.zero),
        ],
        child: const JoesphApp(),
      ),
    );
    await tester.pumpAndSettle();

    final strings = tester.element(find.byType(Scaffold).first).strings;
    // The shell keeps five tabs; the rest live behind the tools tab.
    await tester.tap(find.byIcon(Icons.grid_view_outlined));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text(strings.t('assistant')).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text(strings.t('assistant')).last);
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.tune_rounded).first);
    await tester.pumpAndSettle();

    // A scrolling dialog body needs a bounded height; without one the emulator
    // run threw "Vertical viewport was given unbounded height".
    expect(tester.takeException(), isNull);
    expect(find.text(strings.t('assistantBaseUrl')), findsWidgets);
  });
}
