import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:drift/native.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    hide GlobalMaterialLocalizations, GlobalCupertinoLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/app/providers.dart';
import 'package:joesph/core/l10n/app_strings.dart';
import 'package:joesph/data/db/app_database.dart';
import 'package:joesph/features/calendar/event_editor_page.dart';
import 'package:material_ui/material_ui.dart';

/// The all-day switch said "today", which is a day, not a length of time.
void main() {
  late AppDatabase db;

  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() async => db.close());

  testWidgets('the all-day switch is labelled all day', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: MaterialApp(
          locale: const Locale('ar'),
          supportedLocales: AppStrings.supportedLocales,
          localizationsDelegates: const [
            AppStrings.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: const EventEditorPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final switchTile = find.byType(SwitchListTile);
    expect(switchTile, findsOneWidget);
    expect(
      find.descendant(of: switchTile, matching: find.text('طوال اليوم')),
      findsOneWidget,
    );
  });
}
