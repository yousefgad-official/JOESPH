import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    hide GlobalMaterialLocalizations, GlobalCupertinoLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/core/l10n/app_strings.dart';
import 'package:joesph/features/documents/book_search_sheet.dart';
import 'package:material_ui/material_ui.dart';

/// The search reads the file's own text layer. The scan, the matching and the
/// sheet are tested here against a fake book, because the PDF engine needs a
/// device.
void main() {
  group('flattenForSearch', () {
    test('the marks are dropped, so a word typed plainly still matches', () {
      expect(flattenForSearch('الصَّلَاةُ'), flattenForSearch('الصلاة'));
    });

    test('the alef forms are one letter', () {
      expect(flattenForSearch('إسلام'), flattenForSearch('اسلام'));
      expect(flattenForSearch('آمن'), flattenForSearch('امن'));
      expect(flattenForSearch('أذكار'), flattenForSearch('اذكار'));
    });

    test('a final ya and a ta marbuta match their plain forms', () {
      expect(flattenForSearch('على'), flattenForSearch('علي'));
      expect(flattenForSearch('صلاة'), flattenForSearch('صلاه'));
    });

    test('the tatweel is not a letter', () {
      expect(flattenForSearch('كتـــاب'), flattenForSearch('كتاب'));
    });

    test('spacing is one space, so a line break does not break a phrase', () {
      expect(flattenForSearch('كتاب\nالتوحيد'), 'كتاب التوحيد');
    });
  });

  group('searchBook', () {
    test('the page is found through the marks in the file', () async {
      final pages = <int, String>{
        1: 'بسم الله الرحمن الرحيم',
        2: 'كتاب التوحيد',
        3: 'باب فضل الصَّلَاة على وقتها',
      };
      final result = await searchBook(
        total: 3,
        query: 'الصلاة',
        loadPageText: (number) async => pages[number] ?? '',
      );
      expect(result.hits.map((hit) => hit.page), [3]);
      expect(result.hits.single.snippet, contains('فضل'));
      expect(result.textPages, 3);
    });

    test('the snippet is the book\'s own words, marks and all', () async {
      final result = await searchBook(
        total: 2,
        query: 'الصلاة',
        loadPageText: (number) async =>
            number == 2 ? 'باب فضل الصَّلَاة على وقتها' : 'باب آخر',
      );
      expect(result.hits.single.snippet, contains('الصَّلَاة'));
    });

    test('every page that carries the word is reported, in order', () async {
      final result = await searchBook(
        total: 4,
        query: 'الوضوء',
        loadPageText: (number) async => switch (number) {
          2 => 'باب الوضوء',
          4 => 'فضل الوضوء',
          _ => 'باب آخر',
        },
      );
      expect(result.hits.map((hit) => hit.page), [2, 4]);
    });

    test('a scanned book reports no text at all, not "no results"', () async {
      final result = await searchBook(
        total: 5,
        query: 'الصلاة',
        loadPageText: (number) async => '',
      );
      expect(result.hits, isEmpty);
      expect(result.textPages, 0);
    });

    test('a page that cannot be read does not stop the scan', () async {
      final result = await searchBook(
        total: 3,
        query: 'الصلاة',
        loadPageText: (number) async {
          if (number == 1) throw StateError('damaged page');
          return number == 3 ? 'الصلاة' : 'باب';
        },
      );
      expect(result.hits.map((hit) => hit.page), [3]);
    });

    test('an empty word is not a search', () async {
      final result = await searchBook(
        total: 2,
        query: '   ',
        loadPageText: (number) async => 'الصلاة',
      );
      expect(result.hits, isEmpty);
      expect(result.scanned, 0);
    });

    test('the scan stops when the caller cancels it', () async {
      var asked = 0;
      final result = await searchBook(
        total: 50,
        query: 'الصلاة',
        loadPageText: (number) async {
          asked++;
          return 'الصلاة';
        },
        onProgress: (scanned, hits) => scanned < 10,
      );
      expect(result.scanned, 10);
      expect(asked, 10);
      expect(result.hits, hasLength(10));
    });
  });

  group('BookSearchSheet', () {
    Future<void> open(
      WidgetTester tester, {
      required PageTextLoader loader,
      int total = 5,
      String language = 'ar',
    }) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      addTearDown(() async {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(seconds: 2));
      });
      await tester.pumpWidget(
        MaterialApp(
          locale: Locale(language),
          supportedLocales: AppStrings.supportedLocales,
          localizationsDelegates: const [
            AppStrings.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: Scaffold(
            body: BookSearchSheet(total: total, loadPageText: loader),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('a hit is listed with its page and picking it returns it', (
      tester,
    ) async {
      int? picked;
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      addTearDown(() async {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(seconds: 2));
      });
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('ar'),
          supportedLocales: AppStrings.supportedLocales,
          localizationsDelegates: const [
            AppStrings.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: TextButton(
                  onPressed: () async {
                    picked = await showModalBottomSheet<int>(
                      context: context,
                      isScrollControlled: true,
                      builder: (_) => BookSearchSheet(
                        total: 4,
                        loadPageText: (number) async =>
                            number == 3 ? 'باب فضل الصلاة' : 'باب آخر',
                      ),
                    );
                  },
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'الصلاة');
      await tester.tap(find.byIcon(Icons.search).last);
      await tester.pumpAndSettle();
      expect(find.textContaining('فضل'), findsOneWidget);
      await tester.tap(find.textContaining('فضل'));
      await tester.pumpAndSettle();
      expect(picked, 3);
    });

    testWidgets('a scanned book says it has no text to search', (tester) async {
      await open(tester, loader: (number) async => '');
      await tester.enterText(find.byType(TextField), 'الصلاة');
      await tester.tap(find.byIcon(Icons.search).last);
      await tester.pumpAndSettle();
      final strings = AppStrings(const Locale('ar'));
      expect(find.text(strings.t('readerSearchNoText')), findsOneWidget);
    });

    testWidgets('a word that is not in the book says so', (tester) async {
      await open(tester, loader: (number) async => 'باب الوضوء');
      await tester.enterText(find.byType(TextField), 'الصلاة');
      await tester.tap(find.byIcon(Icons.search).last);
      await tester.pumpAndSettle();
      final strings = AppStrings(const Locale('ar'));
      expect(find.text(strings.t('readerSearchNoResults')), findsOneWidget);
    });
  });
}
