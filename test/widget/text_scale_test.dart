import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    hide GlobalMaterialLocalizations, GlobalCupertinoLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/core/l10n/app_strings.dart';
import 'package:joesph/domain/models/budget.dart';
import 'package:joesph/features/common/section_card.dart';
import 'package:joesph/features/finance/widgets/budget_progress_card.dart';
import 'package:material_ui/material_ui.dart';

/// The user can enlarge the interface text up to 145%. On the narrowest phone
/// the app supports, nothing may overflow or be clipped at that size.
void main() {
  Widget wrap(Widget child, {required double scale, required double width}) {
    return MaterialApp(
      locale: const Locale('ar'),
      supportedLocales: AppStrings.supportedLocales,
      localizationsDelegates: const [
        AppStrings.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      builder: (context, inner) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(scale),
        ),
        child: inner ?? const SizedBox.shrink(),
      ),
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          body: SizedBox(
            width: width,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(12),
              child: child,
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('a section card with a long Arabic title fits at 145%', (
    tester,
  ) async {
    await tester.pumpWidget(
      wrap(
        SectionCard(
          title: 'النسخ الاحتياطي المشفّر واستعادة البيانات',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'النسخة مشفّرة بكلمة سر تختارها، ومحدش يقدر يفتحها من غيرها. '
                'خلي بالك من كلمة السر لأنها مش محفوظة في التطبيق.',
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () {},
                icon: const Icon(Icons.save_alt, size: 18),
                label: const Text('أنشئ نسخة احتياطية'),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () {},
                icon: const Icon(Icons.restore, size: 18),
                label: const Text('استعادة من نسخة'),
              ),
            ],
          ),
        ),
        scale: 1.45,
        width: 320,
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('a budget card fits at 145% on a 320 wide phone', (tester) async {
    final now = DateTime(2026, 12, 1);
    final progress = BudgetProgress(
      budget: Budget(
        id: 'b1',
        periodKey: '2026-12',
        categoryId: 'c1',
        limitMinor: 300000,
        currency: 'EGP',
        createdAt: now,
        updatedAt: now,
      ),
      spentMinor: 275000,
      categoryLabel: 'مصاريف البيت والطعام والشرب',
    );
    await tester.pumpWidget(
      wrap(
        BudgetProgressCard(progress: progress, currency: 'EGP'),
        scale: 1.45,
        width: 320,
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
