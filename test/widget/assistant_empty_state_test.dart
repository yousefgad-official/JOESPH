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
import 'package:joesph/domain/models/assistant.dart';
import 'package:joesph/features/assistant/assistant_page.dart';
import 'package:material_ui/material_ui.dart';

/// With nothing said yet, the screen has to tell the two states apart.
void main() {
  late AppDatabase db;

  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() async => db.close());

  Future<void> pumpPage(WidgetTester tester, AssistantConfig? config) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          if (config != null)
            assistantConfigProvider.overrideWith((ref) => Stream.value(config)),
        ],
        child: MaterialApp(
          locale: const Locale('ar'),
          supportedLocales: AppStrings.supportedLocales,
          localizationsDelegates: const [
            AppStrings.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: const AssistantPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('a configured assistant does not say it is not set up', (
    tester,
  ) async {
    await pumpPage(
      tester,
      const AssistantConfig(
        baseUrl: 'https://api.example.com/v1',
        model: 'gpt-4o-mini',
        apiKey: 'sk-test',
      ),
    );

    expect(find.text('المساعد جاهز. اكتب سؤالك تحت.'), findsOneWidget);
    expect(find.textContaining('غير مُهيأ'), findsNothing);
  });

  testWidgets('an unconfigured assistant says what to do', (tester) async {
    await pumpPage(tester, null);

    expect(find.textContaining('غير مُهيأ'), findsOneWidget);
  });
}
