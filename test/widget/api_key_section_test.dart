import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/app/app.dart';
import 'package:joesph/app/sections.dart';
import 'package:joesph/app/providers.dart';
import 'package:joesph/core/assistant/assistant_key_store.dart';
import 'package:joesph/data/db/app_database.dart';
import 'package:joesph/data/repositories/drift_category_repository.dart';
import 'package:joesph/features/settings/api_key_section.dart';
import 'package:material_ui/material_ui.dart';

/// The API key the user pastes in the settings: kept in the keystore, shown
/// back masked, and removable.
class _FixedSection extends AppSectionNotifier {
  _FixedSection(this.section);
  final AppSection section;
  @override
  AppSection build() => section;
}

void main() {
  late AppDatabase db;
  late InMemoryAssistantKeyStore keys;

  const key = 'AIzaSyTEST-1234567890-abcd';

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    keys = InMemoryAssistantKeyStore();
    await DriftCategoryRepository(db).ensureDefaults();
  });

  tearDown(() async => db.close());

  test('the mask never gives the key back in full', () {
    expect(maskApiKey(''), '');
    expect(maskApiKey('short'), '••••••••');
    expect(maskApiKey(key), '••••••••abcd');
    expect(maskApiKey(key).contains('TEST'), isFalse);
  });

  Future<void> openSettings(WidgetTester tester) async {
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
          assistantKeyStoreProvider.overrideWithValue(keys),
          splashDurationProvider.overrideWithValue(Duration.zero),
          appSectionProvider.overrideWith(() => _FixedSection(AppSection.settings)),
        ],
        child: const JoesphApp(),
      ),
    );
    await tester.pumpAndSettle();

    // The shell is fixed to settings for this file: the dashboard header no
    // longer carries a gear, and what is under test is the key section.
  }

  testWidgets('a pasted key is stored, then shown masked with change and clear', (
    tester,
  ) async {
    await openSettings(tester);

    final empty = find.text('مفيش مفتاح محفوظ');
    await tester.ensureVisible(empty);
    await tester.pumpAndSettle();
    expect(empty, findsOneWidget);

    final addButton = find.text('حط المفتاح');
    await tester.ensureVisible(addButton);
    await tester.pumpAndSettle();
    await tester.tap(addButton);
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).last, key);
    await tester.tap(find.text('حفظ'));
    await tester.pumpAndSettle();

    expect(await keys.read(), key, reason: 'the key goes to the keystore');
    expect(find.text('••••••••abcd'), findsOneWidget);
    expect(find.text(key), findsNothing, reason: 'the full key is never on screen');
    expect(find.text('غيّر'), findsOneWidget);
    expect(find.text('امسح'), findsOneWidget);
  });

  testWidgets('clearing the key puts the assistant back to off', (tester) async {
    await keys.write(key);
    await openSettings(tester);

    final masked = find.text('••••••••abcd');
    await tester.scrollUntilVisible(
      masked,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    final clearButton = find.text('امسح');
    await tester.ensureVisible(clearButton);
    await tester.pumpAndSettle();
    await tester.tap(clearButton);
    await tester.pumpAndSettle();

    expect(find.text('تمسح المفتاح؟'), findsOneWidget);
    await tester.tap(find.text('امسح').last);
    await tester.pumpAndSettle();

    expect(await keys.read(), '');
    expect(find.text('مفيش مفتاح محفوظ'), findsOneWidget);
  });
}
