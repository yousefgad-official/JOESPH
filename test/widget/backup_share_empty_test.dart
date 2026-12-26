import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/app/app.dart';
import 'package:joesph/app/sections.dart';
import 'package:joesph/app/providers.dart';
import 'package:joesph/data/db/app_database.dart';
import 'package:joesph/data/repositories/drift_category_repository.dart';
import 'package:joesph/data/repositories/drift_settings_repository.dart';
import 'package:joesph/domain/models/app_settings.dart';
import 'package:material_ui/material_ui.dart';

/// NOTE for whoever writes the next widget test here: a page built on its own
/// inside a bare MaterialApp throws while building its text fields (seen with
/// the assistant's message box). Open screens through the real shell, the way
/// every passing widget test in this folder does, and scroll the target into
/// the tree before tapping it.

/// Sharing used to be a bare return when there was nothing to share: the
/// button did nothing at all. It has to say why nothing went out.
class _FixedSection extends AppSectionNotifier {
  _FixedSection(this.section);
  final AppSection section;
  @override
  AppSection build() => section;
}

void main() {
  late AppDatabase db;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await DriftCategoryRepository(db).ensureDefaults();
    // Automatic backup has to be on for the share button to exist at all. The
    // switch in the settings asks for a password and a folder, so the state is
    // written straight to the database instead.
    await DriftSettingsRepository(db).write(
      const AppSettings(autoBackupEnabled: true),
    );
  });

  tearDown(() async => db.close());

  testWidgets('sharing with no backup says there is none', (tester) async {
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
          // Straight to settings: the home bar no longer carries a gear, and
          // what is under test is the backup section, not the way to it.
          appSectionProvider.overrideWith(() => _FixedSection(AppSection.settings)),
        ],
        child: const JoesphApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.pumpAndSettle();

    final button = find.text('ابعت آخر نسخة لنفسك');
    await tester.scrollUntilVisible(
      button,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();

    await tester.tap(button);
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }

    expect(
      find.textContaining('مفيش نسخة تلقائية'),
      findsOneWidget,
      reason: 'the button has to say why nothing was shared',
    );

    // The toast takes itself off after two seconds; leave nothing pending.
    await tester.pump(const Duration(seconds: 3));
  });
}
