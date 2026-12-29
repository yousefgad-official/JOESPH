import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    hide GlobalMaterialLocalizations, GlobalCupertinoLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/core/l10n/app_strings.dart';
import 'package:joesph/features/notes/note_sketch_page.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('a stroke reaches the page, and undo takes it back', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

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
        home: const NoteSketchPage(),
      ),
    );
    await tester.pumpAndSettle();

    IconButton undo() =>
        tester.widget<IconButton>(find.widgetWithIcon(IconButton, Icons.undo));

    expect(undo().onPressed, isNull, reason: 'nothing drawn yet');

    final canvas = find
        .descendant(
          of: find.byType(RepaintBoundary),
          matching: find.byType(GestureDetector),
        )
        .first;
    final gesture = await tester.startGesture(tester.getCenter(canvas));
    await gesture.moveBy(const Offset(40, 30));
    await gesture.moveBy(const Offset(-20, 50));
    await gesture.up();
    await tester.pumpAndSettle();

    expect(undo().onPressed, isNotNull, reason: 'the stroke is on the page');

    await tester.tap(find.byTooltip('تراجع'));
    await tester.pumpAndSettle();
    expect(undo().onPressed, isNull, reason: 'undo took it back');
  });
}
