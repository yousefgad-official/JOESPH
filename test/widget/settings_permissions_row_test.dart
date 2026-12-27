import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/app/app.dart';
import 'package:joesph/app/providers.dart';
import 'package:joesph/app/sections.dart';
import 'package:joesph/data/db/app_database.dart';
import 'package:joesph/data/repositories/drift_category_repository.dart';
import 'package:joesph/design/app_list_tile.dart';
import 'package:joesph/features/agent/agent_tabs.dart';
import 'package:material_ui/material_ui.dart';

class _FixedSection extends AppSectionNotifier {
  _FixedSection(this.section);
  final AppSection section;
  @override
  AppSection build() => section;
}

void main() {
  testWidgets('the permissions row opens the permissions screen', (
    tester,
  ) async {
    final db = AppDatabase(NativeDatabase.memory());
    await DriftCategoryRepository(db).ensureDefaults();
    addTearDown(db.close);
    tester.view.physicalSize = const Size(412, 2400);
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
          appSectionProvider.overrideWith(
            () => _FixedSection(AppSection.settings),
          ),
        ],
        child: const JoesphApp(),
      ),
    );
    await tester.pumpAndSettle();

    final row = find.byType(AppListTile).first;
    await tester.scrollUntilVisible(
      row,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(row);
    await tester.pumpAndSettle();

    expect(
      find.byType(AgentPermissionsTab),
      findsOneWidget,
      reason: 'the row has to show the permissions, not the assistant chat',
    );
  });
}
