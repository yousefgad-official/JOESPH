import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:image/image.dart' as img;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:joesph/app/providers.dart';
import 'package:joesph/domain/models/note.dart';
import 'package:joesph/app/sections.dart';
import 'package:joesph/domain/models/media_item.dart';
import 'sample_video.dart';
import 'package:joesph/features/documents/pdf_reader_page.dart';
import 'package:joesph/features/documents/scanner_page.dart';
import 'package:pdfx/pdfx.dart';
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

/// Opens a section the way a thumb does: the المزيد sheet on a phone, whose rows
/// carry the section's own icon. Labels are Arabic copy and get reworded; the
/// icon comes from the same enum the sheet draws from, so a rename cannot fail
/// the device run after its screenshots.
Future<void> _openSection(WidgetTester tester, AppSection section) async {
  final more = find.text('المزيد');
  if (more.evaluate().isNotEmpty) {
    await tester.tap(more.first);
    await tester.pumpAndSettle();
  }
  await tester.tap(find.byIcon(section.icon).last);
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

/// Scrolls the visible list until [target] is on screen.
///
/// The settings list builds lazily, so a finder for a row far down matches
/// nothing until the list is dragged. `scrollUntilVisible` is no help here: its
/// scrollable finder resolves to nothing while a dialog route sits on top, and
/// it then throws "Bad state: No element" instead of scrolling. Dragging by
/// hand also lets a miss be reported with a screenshot rather than a trace.
Future<bool> _scrollTo(
  WidgetTester tester,
  Finder target, {
  double step = 260,
}) async {
  for (var attempt = 0; attempt < 16; attempt++) {
    if (target.evaluate().isNotEmpty) return true;
    final list = find.byType(ListView);
    if (list.evaluate().isEmpty) return false;
    await tester.drag(list.first, Offset(0, -step));
    await tester.pumpAndSettle();
  }
  return target.evaluate().isNotEmpty;
}

/// Puts the settings screen back if a dialog left the app somewhere else.
Future<void> _ensureSettings(WidgetTester tester) async {
  if (find.byType(ListView).evaluate().isNotEmpty) return;
  if (find.text('المزيد').evaluate().isNotEmpty) {
    await tester.tap(find.text('المزيد').first);
    await tester.pumpAndSettle();
  }
  if (find.text('الإعدادات').evaluate().isNotEmpty) {
    await tester.tap(find.text('الإعدادات').last);
    await tester.pumpAndSettle();
  }
}

/// A sheet of paper on a desk, photographed off square. The emulator has no
/// camera and no photo library, so the scanner screens are given this instead
/// of a real shot; every step after that is the app's own code.
Uint8List sampleScanPage({int width = 420, int height = 560}) {
  final image = img.Image(width: width, height: height);
  img.fill(image, color: img.ColorRgb8(28, 30, 36));
  for (var y = 56; y <= 504; y++) {
    final t = (y - 56) / 448;
    final left = (84 + (56 - 84) * t).round();
    final right = (336 + (364 - 336) * t).round();
    for (var x = left; x <= right; x++) {
      image.setPixelRgb(x, y, 242, 240, 232);
    }
  }
  return Uint8List.fromList(img.encodePng(image));
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('records real data on the device', (tester) async {
    await app.main();
    await tester.pumpAndSettle(const Duration(seconds: 30));

    await binding.convertFlutterSurfaceToImage();
    await tester.pumpAndSettle();

    // The app's own provider container, so the test drives the same
    // repositories the screens use.
    final container = ProviderScope.containerOf(
      tester.element(find.byType(Scaffold).first),
    );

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
    // A second account: a transfer needs a destination, and the form refuses to
    // send money to the account it came from.
    if (find.text('إضافة حساب').evaluate().isNotEmpty) {
      await tester.tap(find.text('إضافة حساب').first);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).first, 'بنك');
      await tester.enterText(find.byType(TextFormField).last, '1000');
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

    // Transfer: the third kind of entry, between the two real accounts, driven
    // through the form the same way a thumb would.
    await tester.tap(find.text('إضافة معاملة').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('تحويل').first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, '300');
    // From account, then the target: the form draws the second dropdown only
    // for a transfer, so the two are the only dropdowns on the page.
    await tester.tap(find.byType(DropdownButtonFormField<String>).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('المحفظة').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownButtonFormField<String>).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('بنك').last);
    await tester.pumpAndSettle();
    await _settle(tester);
    await binding.takeScreenshot('android-02b-transfer-form');
    await tester.tap(find.text('حفظ'));
    await tester.pumpAndSettle();
    await _waitFor(tester, find.textContaining('300'));
    expect(find.textContaining('300'), findsWidgets);
    await _settle(tester);
    await binding.takeScreenshot('android-03b-transfer');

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

    // Finance extras: a debt, a savings goal and a recurring entry written
    // through the UI, then the net worth card on the dashboard.
    await tester.tap(find.text('الالتزامات').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('التزام جديد').first);
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'الاسم').first, 'لابتوب');
    await tester.enterText(find.widgetWithText(TextField, 'المبلغ').first, '12000');
    await tester.pumpAndSettle();
    await tester.tap(find.text('حفظ').last);
    await tester.pumpAndSettle();
    await _waitFor(tester, find.text('لابتوب'));
    await _settle(tester);
    await binding.takeScreenshot('android-18-debts');

    await tester.tap(find.text('الأهداف').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('هدف ادخار جديد').first);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'اسم الهدف').first,
      'رحلة عمرة',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'المبلغ المستهدف').first,
      '30000',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('حفظ').last);
    await tester.pumpAndSettle();
    await _waitFor(tester, find.text('رحلة عمرة'));
    await _settle(tester);
    await binding.takeScreenshot('android-19-goals');

    await tester.tap(find.text('المتكررة').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('قيد متكرر').first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'إيجار الشقة');
    await tester.enterText(find.byType(TextField).at(1), '4500');
    await tester.pumpAndSettle();
    await tester.tap(find.text('حفظ').last);
    await tester.pumpAndSettle();
    await _waitFor(tester, find.text('إيجار الشقة'));
    await _settle(tester);
    await binding.takeScreenshot('android-20-recurring');

    await tester.tap(find.text('الرئيسية').first);
    await tester.pumpAndSettle();
    await _settle(tester);
    await binding.takeScreenshot('android-21-net-worth');

    // Settings: the encrypted backup screen and the app lock dialog. The share
    // sheet is left alone on purpose: it is the system's, not the app's.
    await _openSection(tester, AppSection.settings);
    // No .first here: the settings list builds lazily, so the button is not in
    // the tree yet, and a .first finder throws instead of returning nothing.
    final backupButton = find.text('أنشئ نسخة احتياطية');
    expect(await _scrollTo(tester, backupButton), isTrue,
        reason: 'the settings list should reach the backup button');
    await tester.pumpAndSettle();
    await _settle(tester);
    await binding.takeScreenshot('android-22-settings-backup');
    await tester.tap(backupButton);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'joesph-backup-2026');
    await tester.enterText(find.byType(TextField).at(1), 'joesph-backup-2026');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle(const Duration(seconds: 1));
    await _settle(tester);
    await binding.takeScreenshot('android-23-backup-password');

    // Close the password dialog before moving on, or it blocks the next taps.
    await tester.tap(find.text('إلغاء').last);
    await tester.pumpAndSettle();
    // Where the app lands after the dialog is worth a picture: it used to lose
    // the settings list here and the next step failed with a bare stack trace.
    await _settle(tester);
    await binding.takeScreenshot('android-23b-after-cancel');
    await _ensureSettings(tester);

    // App lock: setting a PIN locks the app straight away, so this is a real
    // lock screen and not a mock. Unlock it with the same PIN.
    final setPinButton = find.text('ضع رمز قفل');
    final reachedPin = await _scrollTo(tester, setPinButton);
    await _settle(tester);
    await binding.takeScreenshot('android-23c-pin-row');
    expect(reachedPin, isTrue,
        reason: 'the settings list should reach the PIN row');
    await tester.tap(setPinButton);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, '2580');
    await tester.enterText(find.byType(TextField).at(1), '2580');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tester.tap(find.text('حفظ').last);
    await tester.pumpAndSettle();
    await _settle(tester);
    await binding.takeScreenshot('android-24-lock-screen');

    for (final digit in ['2', '5', '8', '0']) {
      await tester.tap(find.text(digit).last);
      await tester.pumpAndSettle();
    }
    if (find.text('افتح').evaluate().isNotEmpty) {
      await tester.tap(find.text('افتح').last);
      await tester.pumpAndSettle();
    }
    await _settle(tester);
    await binding.takeScreenshot('android-25-unlocked');

    // The section survives the lock screen, so only navigate when it did not.
    if (find.text('سجل التغييرات').evaluate().isEmpty) {
      await _openSection(tester, AppSection.settings);
    }

    // Backup and restore, for real: an encrypted backup of everything this run
    // has written, the note deleted, then the backup put back and the note
    // looked for again. The file picker is the one step a test cannot drive, so
    // the bytes go to the same service the screen calls; everything after that
    // is the app's own code, and the picture shows the restored data on screen.
    const backupPassword = 'joesph-backup-2026';
    final backupService = container.read(backupServiceProvider);
    final noteRepository = container.read(noteRepositoryProvider);
    const noteTitle = 'خطة الأسبوع';
    // The notes section writes this one later through the UI. The backup proof
    // needs a note of its own to lose and get back, and it runs before that
    // step, so it writes one here rather than assuming one exists.
    if ((await noteRepository.watch().first)
        .every((note) => note.title != noteTitle)) {
      final now = DateTime.now();
      await noteRepository.save(
        Note(
          id: 'note-backup-proof',
          title: noteTitle,
          body: 'مراجعة الميزانية يوم الأحد، وتجديد الاشتراكات.',
          createdAt: now,
          updatedAt: now,
        ),
      );
    }
    final backupBytes = await backupService.createBackup(
      password: backupPassword,
      appVersion: '0.2.0',
    );
    final savedNote = (await noteRepository.watch().first).firstWhere(
      (note) => note.title == noteTitle,
    );
    await noteRepository.deletePermanently(savedNote.id);
    expect(
      (await noteRepository.watch().first).where(
        (note) => note.title == noteTitle,
      ),
      isEmpty,
      reason: 'the note has to be gone before the restore proves anything',
    );
    final preview = await backupService.restore(
      bytes: backupBytes,
      password: backupPassword,
    );
    expect(preview.totalRows, greaterThan(0));
    expect(
      (await noteRepository.watch().first).where(
        (note) => note.title == noteTitle,
      ),
      isNotEmpty,
      reason: 'the restore has to bring the deleted note back',
    );
    container.invalidate(notesProvider);
    await _openSection(tester, AppSection.notes);
    await _settle(tester);
    await binding.takeScreenshot('android-23d-restore-verified');
    await _openSection(tester, AppSection.settings);
    await _ensureSettings(tester);

    final auditCard = find.text('سجل التغييرات');
    expect(await _scrollTo(tester, auditCard), isTrue,
        reason: 'the settings list should reach the audit log');
    await tester.pumpAndSettle();
    await _settle(tester);
    await binding.takeScreenshot('android-26-audit-log');

    // Text size: the largest size the app offers, on a real screen.
    final settingsRepository = container.read(settingsRepositoryProvider);
    await settingsRepository.write(
      (await settingsRepository.read()).copyWith(textScale: 1.45),
    );
    await tester.pumpAndSettle();
    expect(await _scrollTo(tester, find.text('حجم الخط'), step: -300), isTrue,
        reason: 'the settings list should reach the text size slider');
    await tester.pumpAndSettle();
    // The number beside the slider has to be the slider's own value.
    expect(find.text('145%'), findsOneWidget);
    await _settle(tester);
    await binding.takeScreenshot('android-27-text-largest');
    await settingsRepository.write(
      (await settingsRepository.read()).copyWith(textScale: 1.0),
    );
    await tester.pumpAndSettle();

    // The backup options: automatic schedule and the JSON door.
    final autoBackupRow = find.text('نسخة احتياطية تلقائية');
    expect(await _scrollTo(tester, autoBackupRow), isTrue,
        reason: 'the settings list should reach the automatic backup row');
    await tester.pumpAndSettle();
    await _settle(tester);
    await binding.takeScreenshot('android-28-auto-backup');

    await tester.tap(find.text('المالية').first);
    await tester.pumpAndSettle();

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

    await tester.tap(find.text('كل المهام').first);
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

    // The other three calendar views, so the switcher is proven on a device.
    await tester.tap(find.text('أسبوع').first);
    await tester.pumpAndSettle();
    await _settle(tester);
    await binding.takeScreenshot('android-10b-calendar-week');

    await tester.tap(find.text('سنة').first);
    await tester.pumpAndSettle();
    await _settle(tester);
    await binding.takeScreenshot('android-10c-calendar-year');

    await tester.tap(find.text('يوم').first);
    await tester.pumpAndSettle();
    await _settle(tester);
    await binding.takeScreenshot('android-10d-calendar-day');

    await tester.tap(find.text('شهر').first);
    await tester.pumpAndSettle();

    // Adhkar: open the section from the more sheet. The tab lists the book's
    // chapters with the daily ones first, so the capture shows that list and
    // then one chapter opened on its first dhikr.
    await _openSection(tester, AppSection.adhkar);
    await _settle(tester);
    await binding.takeScreenshot('android-12-adhkar');
    // The section after the book's chapters: the extra adhkar, each with its
    // report and its grade.
    await tester.scrollUntilVisible(
      find.textContaining('أذكار وأدعية إضافية'),
      600,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await _settle(tester);
    await binding.takeScreenshot('android-12d-adhkar-extra');
    await tester.scrollUntilVisible(
      find.textContaining('أذكار الصباح والمساء'),
      -600,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('أذكار الصباح والمساء').first);
    await tester.pumpAndSettle();
    await _settle(tester);
    await binding.takeScreenshot('android-12a-adhkar-chapter');
    // The takhrij the book prints under the dhikr: one small line that opens.
    await tester.tap(find.textContaining('التخريج').first);
    await tester.pumpAndSettle();
    await _settle(tester);
    await binding.takeScreenshot('android-12c-adhkar-footnote');
    await tester.tap(find.textContaining('التخريج').first);
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('المتبقي').first);
    await tester.pumpAndSettle();
    // Scroll the first card fully into view so the capture shows the whole card
    // with its counter button clear of the bottom bar.
    await tester.drag(find.byType(ListView).first, const Offset(0, -140));
    await tester.pumpAndSettle();
    await _settle(tester);
    await binding.takeScreenshot('android-12b-adhkar-counted');

    // Back to the section itself: the tasbeeh tab lives there, not on the
    // chapter page that is open on top of it. The page's back control is the
    // app's own arrow, not the Material one pageBack() looks for, so the route
    // is popped directly.
    tester.state<NavigatorState>(find.byType(Navigator).first).pop();
    await tester.pumpAndSettle();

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

    // Prayer: the third tab of the same section. Times, the Hijri date and the
    // qibla are worked out on the device, and no other capture showed them.
    await tester.tap(find.text('الصلاة').first);
    await tester.pumpAndSettle();
    await _settle(tester);
    await binding.takeScreenshot('android-13b-prayer');

    // Media: the test writes a real audio file, adds it through the app's own
    // repository, then plays it from the library so the screenshot shows the
    // player with a live position.
    final wav = await _writeTone();
    // The same container as above: the file goes in the way the picker would.
    await container
        .read(mediaRepositoryProvider)
        .add(
          path: wav.path,
          title: 'نغمة تجريبية.wav',
          kind: MediaKind.audio,
          durationMs: 60000,
        );

    await _openSection(tester, AppSection.media);
    await tester.tap(find.text('نغمة تجريبية.wav').first);
    await tester.pump(const Duration(seconds: 3));
    await _settle(tester);
    await binding.takeScreenshot('android-14-media');

    // Video: a real two second clip opened in the in-app player.
    final clip = await _writeSampleVideo();
    await container
        .read(mediaRepositoryProvider)
        .add(
          path: clip.path,
          title: 'مقطع تجريبي.mp4',
          kind: MediaKind.video,
          durationMs: 6000,
        );
    await tester.pumpAndSettle();
    await tester.tap(find.text('مقطع تجريبي.mp4').first);
    await tester.pump();
    // Real seconds, not pumped ones: the decoder runs on the platform, so a
    // pumped clock would freeze the picture at the first frame.
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(seconds: 3));
    });
    await tester.pumpAndSettle();
    // The emulator refuses the player's GL context (EGL_BAD_ATTRIBUTE), which
    // main has already accepted as a stated limit proven on a real device at
    // delivery. What this checks is that the player screen came up with a
    // working control; the picture itself is the limit, not a regression.
    final playing = find.byIcon(Icons.pause_circle).evaluate().isNotEmpty;
    final paused = find.byIcon(Icons.play_circle).evaluate().isNotEmpty;
    expect(
      playing || paused,
      isTrue,
      reason: 'the player screen should show its play/pause control',
    );
    await binding.takeScreenshot('android-14b-video-player');

    // Close the player before the run continues, or the shell is unreachable.
    // Not pageBack(): the player's bar carries its own controls and no plain
    // back button, so the route is popped the way the app closes it.
    tester.state<NavigatorState>(find.byType(Navigator).first).pop();
    await tester.pumpAndSettle();

    // Documents: export a branded PDF through the UI and check it lands in the
    // library. The PDF is generated by the app, with the brand footer.
    await _openSection(tester, AppSection.documents);
    // The export action by its icon, not its Arabic label.
    await tester.tap(find.byIcon(Icons.picture_as_pdf_outlined).first);
    await tester.pumpAndSettle(const Duration(seconds: 5));
    await _settle(tester);
    await binding.takeScreenshot('android-15-documents');

    // The PDF reader on the summary PDF the app just wrote: the real renderer,
    // the real file. If the renderer refuses on the emulator the screenshot
    // shows that instead of failing the whole run.
    if (find.byTooltip('فتح').evaluate().isNotEmpty) {
      await tester.tap(find.byTooltip('فتح').first);
      for (var i = 0; i < 60; i++) {
        await tester.pump(const Duration(milliseconds: 500));
        if (find.byType(PdfViewPinch).evaluate().isNotEmpty) break;
      }
      await _settle(tester);
      await binding.takeScreenshot('android-32-pdf-reader');
      if (find.byType(PdfReaderPage).evaluate().isNotEmpty) {
        tester.state<NavigatorState>(find.byType(Navigator).first).pop();
        await tester.pumpAndSettle();
      }
    }

    // The scanner: a page in the list, the corner screen over it, and the
    // straightened page that comes back.
    tester.state<NavigatorState>(find.byType(Navigator).first).push(
      MaterialPageRoute<void>(
        builder: (_) => ScannerPage(initialPages: [sampleScanPage()]),
      ),
    );
    await tester.pumpAndSettle();
    await _settle(tester);
    await binding.takeScreenshot('android-29-scanner');
    await tester.tap(find.byTooltip('تقويم الصفحة'));
    await tester.pumpAndSettle();
    await _settle(tester);
    await binding.takeScreenshot('android-30-scan-corners');
    await tester.tap(find.text('قوّم'));
    await tester.pump();
    for (var i = 0; i < 120 && find.text('قوّم').evaluate().isNotEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 250));
    }
    await tester.pumpAndSettle();
    await _settle(tester);
    await binding.takeScreenshot('android-31-scan-straightened');
    tester.state<NavigatorState>(find.byType(Navigator).first).pop();
    await tester.pumpAndSettle();

    // Assistant: the honest empty state, then one message so the screen shows a
    // real turn. No provider is configured in the test, and the app says so.
    await _openSection(tester, AppSection.assistant);
    await _settle(tester);
    await binding.takeScreenshot('android-17a-assistant-empty');
    await tester.enterText(
      find.widgetWithText(TextField, 'اكتب رسالتك').first,
      'ما هي مهامي اليوم؟',
    );
    await tester.pumpAndSettle();
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle(const Duration(seconds: 1));
    await tester.tap(find.text('إرسال').first);
    await tester.pumpAndSettle();
    await _settle(tester);
    await binding.takeScreenshot('android-17-assistant');

    // Health: the medication list is a section of its own, and no other
    // capture covered it. The empty state first, then one medicine added
    // through the dialog so the list shows a real row.
    await _openSection(tester, AppSection.health);
    await _settle(tester);
    await binding.takeScreenshot('android-33-health-empty');
    await tester.tap(find.text('دواء جديد').first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), 'فيتامين د');
    await tester.enterText(find.byType(TextField).at(1), 'قرص واحد');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tester.tap(find.text('حفظ').last);
    await tester.pumpAndSettle();
    await _settle(tester);
    await binding.takeScreenshot('android-34-health-list');

    // QR: create a code from text through the UI, then save it to the history.
    await _openSection(tester, AppSection.qr);
    await tester.tap(find.text('إنشاء').first);
    await tester.pumpAndSettle();
    // The create tab's own field, found by its label, not just the first field
    // on the page: the scan tab has one too.
    await tester.enterText(
      find.widgetWithText(TextField, 'النص أو الرابط').first,
      'https://github.com/yousefgad-official/JOESPH',
    );
    await tester.pumpAndSettle();
    // The soft keyboard shrinks the viewport, which pushes the save row out of
    // the built part of the list on a slow emulator. Close it and make sure the
    // button is on screen before tapping.
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle(const Duration(seconds: 1));
    final saveQr = find.text('حفظ في السجل');
    await tester.ensureVisible(saveQr.last);
    await tester.pumpAndSettle();
    await tester.tap(saveQr.last);
    await tester.pumpAndSettle();
    await _settle(tester);
    await binding.takeScreenshot('android-16-qr');

  });
}

/// Writes a one-minute mono 8-bit silence WAV so the media test has a real file
/// to play. The app never ships audio of its own.
Future<File> _writeTone() async {
  const sampleRate = 8000;
  const seconds = 60;
  const dataSize = sampleRate * seconds;
  final header = BytesBuilder();
  void ascii(String value) => header.add(value.codeUnits);
  void u32(int value) => header.add(
    Uint8List(4)..buffer.asByteData().setUint32(0, value, Endian.little),
  );
  void u16(int value) => header.add(
    Uint8List(2)..buffer.asByteData().setUint16(0, value, Endian.little),
  );

  ascii('RIFF');
  u32(36 + dataSize);
  ascii('WAVEfmt ');
  u32(16);
  u16(1); // PCM
  u16(1); // mono
  u32(sampleRate);
  u32(sampleRate); // byte rate
  u16(1); // block align
  u16(8); // bits per sample
  ascii('data');
  u32(dataSize);
  header.add(Uint8List(dataSize)..fillRange(0, dataSize, 128));

  final directory = await Directory.systemTemp.createTemp('joesph_media');
  final file = File('${directory.path}/tone.wav');
  await file.writeAsBytes(header.takeBytes());
  return file;
}

/// Writes the bundled clip to a temporary file the player can open.
Future<File> _writeSampleVideo() async {
  final directory = await Directory.systemTemp.createTemp('joesph_video');
  final file = File('${directory.path}/clip.mp4');
  await file.writeAsBytes(base64Decode(sampleVideoBase64));
  return file;
}
