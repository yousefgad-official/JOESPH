import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:joesph/app/app.dart';
import 'package:joesph/app/providers.dart';
import 'package:joesph/app/sections.dart';
import 'package:joesph/data/db/app_database.dart';
import 'package:joesph/data/repositories/drift_category_repository.dart';
import 'package:joesph/design/design.dart';
import 'package:joesph/domain/models/document_item.dart';
import 'package:material_ui/material_ui.dart';

/// The documents screen filters in three separate questions: which group
/// (all / favourites / recently opened), which file type, and the search box.
///
/// A filter that shows nothing, or shows everything, is a filter the user
/// cannot trust, so each one is checked against a library where the answer is
/// known: three files, only one of each kind, one favourite, one opened.
void main() {
  late AppDatabase db;

  final now = DateTime(2026, 12, 26, 20);

  final library = <DocumentItem>[
    DocumentItem(
      id: 'd1',
      path: '/docs/report.pdf',
      title: 'تقرير التحاليل',
      kind: DocumentKind.pdf,
      sizeBytes: 300,
      favourite: true,
      addedAt: now.subtract(const Duration(days: 3)),
    ),
    DocumentItem(
      id: 'd2',
      path: '/docs/lease.docx',
      title: 'عقد الإيجار',
      kind: DocumentKind.word,
      sizeBytes: 100,
      addedAt: now.subtract(const Duration(days: 2)),
      openedAt: now.subtract(const Duration(hours: 2)),
    ),
    DocumentItem(
      id: 'd3',
      path: '/docs/scan.jpg',
      title: 'صورة الوصفة',
      kind: DocumentKind.image,
      sizeBytes: 200,
      addedAt: now.subtract(const Duration(days: 1)),
    ),
  ];

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await DriftCategoryRepository(db).ensureDefaults();
  });

  tearDown(() async {
    await db.close();
  });

  Future<void> pumpDocuments(WidgetTester tester) async {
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
          documentsProvider.overrideWith(
            (ref) => Stream<List<DocumentItem>>.value(library),
          ),
        ],
        child: const JoesphApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.grid_view_outlined));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(AppSection.documents.icon).last);
    await tester.pumpAndSettle();
  }

  testWidgets('the library starts with every file on screen', (tester) async {
    await pumpDocuments(tester);

    for (final item in library) {
      expect(find.text(item.title), findsOneWidget);
    }
  });

  testWidgets('a file-type chip narrows to that kind and back', (tester) async {
    await pumpDocuments(tester);

    await tester.tap(find.widgetWithText(AppChip, 'PDF'));
    await tester.pumpAndSettle();
    expect(find.text('تقرير التحاليل'), findsOneWidget);
    expect(find.text('عقد الإيجار'), findsNothing);
    expect(find.text('صورة الوصفة'), findsNothing);

    // Tapping the same chip again clears it: the whole library comes back.
    await tester.tap(find.widgetWithText(AppChip, 'PDF'));
    await tester.pumpAndSettle();
    expect(find.text('عقد الإيجار'), findsOneWidget);
    expect(find.text('صورة الوصفة'), findsOneWidget);
  });

  testWidgets('the favourites chip shows only what was starred', (
    tester,
  ) async {
    await pumpDocuments(tester);

    await tester.tap(find.widgetWithText(AppChip, 'المفضلة'));
    await tester.pumpAndSettle();

    expect(find.text('تقرير التحاليل'), findsOneWidget);
    expect(find.text('عقد الإيجار'), findsNothing);
    expect(find.text('صورة الوصفة'), findsNothing);
  });

  testWidgets('the recently opened chip drops a file never opened', (
    tester,
  ) async {
    await pumpDocuments(tester);

    await tester.tap(find.widgetWithText(AppChip, 'اتفتحت قريب'));
    await tester.pumpAndSettle();

    expect(find.text('عقد الإيجار'), findsOneWidget);
    expect(find.text('تقرير التحاليل'), findsNothing);
    expect(find.text('صورة الوصفة'), findsNothing);
  });

  testWidgets('the search box matches a title and clears again', (
    tester,
  ) async {
    await pumpDocuments(tester);

    await tester.enterText(
      find.widgetWithText(TextField, 'ابحث في المستندات'),
      'عقد',
    );
    await tester.pumpAndSettle();

    expect(find.text('عقد الإيجار'), findsOneWidget);
    expect(find.text('تقرير التحاليل'), findsNothing);
    expect(find.text('صورة الوصفة'), findsNothing);

    await tester.enterText(
      find.widgetWithText(TextField, 'ابحث في المستندات'),
      '',
    );
    await tester.pumpAndSettle();
    expect(find.text('تقرير التحاليل'), findsOneWidget);
    expect(find.text('صورة الوصفة'), findsOneWidget);
  });

  testWidgets('a search with no match says the library is empty of it', (
    tester,
  ) async {
    await pumpDocuments(tester);

    await tester.enterText(
      find.widgetWithText(TextField, 'ابحث في المستندات'),
      'شيء غير موجود',
    );
    await tester.pumpAndSettle();

    expect(find.text('تقرير التحاليل'), findsNothing);
    expect(find.text('عقد الإيجار'), findsNothing);
  });
}
