import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:joesph/main.dart' as app;
import 'package:material_ui/material_ui.dart';

/// Drives the real app on a real device: creates an account, records an
/// expense, and checks it reaches the ledger.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('records real data on the device', (tester) async {
    await app.main();
    await tester.pumpAndSettle(const Duration(seconds: 20));

    // Finance section.
    await tester.tap(find.text('المالية').first);
    await tester.pumpAndSettle();

    // Accounts tab, add an account unless one is already there.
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

    // Transactions tab, record an expense.
    await tester.tap(find.text('المعاملات').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('إضافة معاملة').first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, '250');
    await tester.tap(find.byIcon(Icons.sell_outlined));
    await tester.pumpAndSettle();
    await tester.tap(find.text('طعام ومشروبات').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('حفظ'));
    await tester.pumpAndSettle();

    expect(find.textContaining('250'), findsWidgets);
  });
}
