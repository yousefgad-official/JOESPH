import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:joesph/main.dart' as app;
import 'package:material_ui/material_ui.dart';

/// Drives the real app on a real device: creates an account, records an
/// expense, checks it reaches the ledger, and captures screenshots of the app
/// itself rather than of the device.
/// Waits long enough for the emulator's tap indicator to disappear, so the
/// capture contains the app only.
Future<void> _settle(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 2));
  await tester.pumpAndSettle();
}

/// Waits for [finder] to match. The emulator is slow enough that a write can
/// land after pumpAndSettle has settled, which made the ledger check flaky.
Future<void> _waitFor(
  WidgetTester tester,
  Finder finder, {
  Duration timeout = const Duration(seconds: 25),
}) async {
  final deadline = DateTime.now().add(timeout);
  while (DateTime.now().isBefore(deadline)) {
    await tester.pump(const Duration(milliseconds: 250));
    if (finder.evaluate().isNotEmpty) return;
  }
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('records real data on the device', (tester) async {
    await app.main();
    await tester.pumpAndSettle(const Duration(seconds: 30));

    await binding.convertFlutterSurfaceToImage();
    await tester.pumpAndSettle();

    await tester.tap(find.text('المالية').first);
    await tester.pumpAndSettle();

    await tester.tap(find.text('الحسابات').first);
    await tester.pumpAndSettle();
    if (find.text('إضافة حساب').evaluate().isNotEmpty) {
      await tester.tap(find.text('إضافة حساب').first);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).first, 'المحفظة');
      await tester.enterText(find.byType(TextFormField).last, '5000');
      await tester.tap(find.text('حفظ'));
      await tester.pumpAndSettle();
    }

    await tester.tap(find.text('المعاملات').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('إضافة معاملة').first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, '250');
    await tester.tap(find.byIcon(Icons.sell_outlined));
    await tester.pumpAndSettle();
    await tester.tap(find.text('طعام ومشروبات').last);
    await tester.pumpAndSettle();
    await _settle(tester);
    await binding.takeScreenshot('android-02-transaction-form');
    await tester.tap(find.text('حفظ'));
    await tester.pumpAndSettle();

    await _waitFor(tester, find.textContaining('250'));
    expect(find.textContaining('250'), findsWidgets);
    await _settle(tester);
    await binding.takeScreenshot('android-03-transactions');

    await tester.tap(find.text('الميزانيات').first);
    await tester.pumpAndSettle();
    if (find.text('إضافة ميزانية').evaluate().isNotEmpty) {
      await tester.tap(find.text('إضافة ميزانية').first);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).first, '3000');
      await tester.tap(find.text('حفظ'));
      await tester.pumpAndSettle();
    }
    await _settle(tester);
    await binding.takeScreenshot('android-04-budgets');

    await tester.tap(find.text('الرئيسية').first);
    await tester.pumpAndSettle();
    await _settle(tester);
    await binding.takeScreenshot('android-01-dashboard');

    await tester.tap(find.text('المالية').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('التقارير').first);
    await tester.pumpAndSettle();
    await _settle(tester);
    await binding.takeScreenshot('android-05-reports');

    // Notes and tasks: create one of each through the UI.
    await tester.tap(find.text('المهام').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('ملاحظة جديدة').first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'خطة الأسبوع');
    await tester.enterText(
      find.byType(TextField).at(1),
      'مراجعة الميزانية يوم الأحد، وتجديد الاشتراكات.',
    );
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    tester.state<NavigatorState>(find.byType(Navigator).first).pop();
    await tester.pumpAndSettle();
    await _settle(tester);
    await binding.takeScreenshot('android-08-notes');

    await tester.tap(find.byType(Tab).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('مهمة جديدة').first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'مراجعة الحسابات');
    await tester.tap(find.text('حفظ'));
    await tester.pumpAndSettle();
    await _settle(tester);
    await binding.takeScreenshot('android-09-tasks');

    // Calendar: one event through the UI.
    await tester.tap(find.text('التقويم').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('حدث جديد').first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'موعد طبيب الأسنان');
    await tester.tap(find.text('حفظ'));
    await tester.pumpAndSettle();
    await _settle(tester);
    await binding.takeScreenshot('android-10-calendar');

    // Adhkar: open the section from the more sheet and count one dhikr.
    await tester.tap(find.text('المزيد').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('الأذكار والتسبيح').first);
    await tester.pumpAndSettle();
    await _settle(tester);
    await binding.takeScreenshot('android-12-adhkar');
    await tester.tap(find.textContaining('المتبقي').first);
    await tester.pumpAndSettle();
    // Scroll the first card fully into view so the capture shows the whole card
    // with its counter button clear of the bottom bar.
    await tester.drag(find.byType(ListView).first, const Offset(0, -140));
    await tester.pumpAndSettle();
    await _settle(tester);
    await binding.takeScreenshot('android-12b-adhkar-counted');

    // Tasbeeh: tap the circle a few times.
    await tester.tap(find.text('المسبحة').first);
    await tester.pumpAndSettle();
    for (var i = 0; i < 5; i++) {
      await tester.tap(find.text('اضغط للتسبيح'));
      await tester.pump(const Duration(milliseconds: 200));
    }
    await tester.pumpAndSettle();
    await _settle(tester);
    await binding.takeScreenshot('android-13-tasbeeh');
  });
}
