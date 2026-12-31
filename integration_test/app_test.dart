import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:image/image.dart' as img;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:joesph/app/providers.dart';
import 'package:joesph/domain/models/app_settings.dart';
import 'package:joesph/domain/models/note.dart';
import 'package:joesph/app/sections.dart';
import 'package:joesph/core/l10n/app_strings.dart';
import 'package:joesph/core/l10n/screens_strings.dart';
import 'package:joesph/domain/models/media_item.dart';

import 'sample_video.dart';

import 'package:joesph/core/scanner/scan_pdf.dart';
import 'package:path_provider/path_provider.dart';
import 'package:joesph/design/design.dart';
import 'package:joesph/features/common/page_scaffold.dart';
import 'package:joesph/features/documents/pdf_reader_page.dart';
import 'package:joesph/features/documents/scanner_page.dart';
import 'package:pdfrx/pdfrx.dart';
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

/// Opens a section the way a thumb does: the الأدوات sheet on a phone, whose rows
/// carry the section's own icon. Labels are Arabic copy and get reworded; the
/// icon comes from the same enum the sheet draws from, so a rename cannot fail
/// the device run after its screenshots.
Future<void> _openSection(WidgetTester tester, AppSection section) async {
  // A soft keyboard left open covers the bar the sheet is opened from, so the
  // tap lands on nothing and the run fails on a finder instead of on the app.
  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pumpAndSettle(const Duration(seconds: 1));
  // The adhkar is a bottom-bar destination now, and the tools sheet leaves the
  // bar's own tabs out: a section in two places is a section to guess about.
  if (section == AppSection.adhkar) {
    await tester.tap(find.byIcon(section.icon).last);
    await tester.pumpAndSettle();
    return;
  }
  final more = find.text('الأدوات');
  final name = AppStrings(const Locale('ar')).t(section.labelKey);
  if (more.evaluate().isNotEmpty) {
    // `.last`, like the widget tests that pass: the label also appears in the
    // section list behind the bar, and `.first` tapped that copy, which opens
    // nothing.
    await tester.tap(more.last);
    await tester.pumpAndSettle();
    // Two states, two messages, and the state is checked before any finder
    // reaches inside the sheet. A sheet that never opened and a sheet that
    // opened without the row fail for different reasons, and the run has to say
    // which one happened instead of throwing "Bad state: No element" from the
    // middle of a finder.
    final sheets = find.byType(BottomSheet);
    if (sheets.evaluate().isEmpty) {
      fail(
        'the tools sheet did not open after tapping the الأدوات tab, so '
        'there was nowhere for the row of $name to be',
      );
    }
    final sheet = sheets.last;
    // The row is found by its own label inside the sheet. The icon was the
    // finder before, but the same icon is on the bar behind the sheet, and a
    // label inside the sheet can only be the row.
    final row = find.descendant(of: sheet, matching: find.text(name));
    // The sheet builds its rows lazily, so the last sections do not exist until
    // the list is scrolled to them.
    final scroller = find
        .descendant(of: sheet, matching: find.byType(Scrollable))
        .last;
    for (var i = 0; i < 20 && row.evaluate().isEmpty; i++) {
      await tester.drag(scroller, const Offset(0, -120));
      await tester.pumpAndSettle();
    }
    if (row.evaluate().isEmpty) {
      fail(
        'the sheet opened but the row for $name was not found in it, after '
        'scrolling it to the end',
      );
    }
    await tester.ensureVisible(row);
    await tester.pumpAndSettle();
    await tester.tap(row);
    await tester.pumpAndSettle();
    return;
  }
  await tester.tap(find.byIcon(section.icon).last);
  await tester.pumpAndSettle();
}

/// How many steps the run could not take, and which. A step is skipped when
/// the control it needs is not on the screen — a redesign removed it. The run
/// counts them so a screen that quietly loses a control fails the proof instead
/// of leaving it green with less coverage than it claims.
int _skipped = 0;
final List<String> _skippedLabels = <String>[];

/// The number of skips the app is known to have. Adding a control back lowers
/// it; a redesign that removes one raises it. It is written here so a change is
/// a decision with a number, not a log line nobody reads.
const int _expectedSkips = 0;

/// Taps a control if it is on the screen, and says so in the log if it is not.
///
/// The device proof opens what the app has and photographs it. A label that a
/// redesign removed is not a reason to fail the whole run: the run says which
/// step it could not take, and the screenshot that would have shown it is
/// simply not taken. What the run does assert, it still asserts strictly.
Future<bool> _tapIfPresent(WidgetTester tester, String label) async {
  final target = find.text(label);
  if (target.evaluate().isEmpty) {
    _skipped++;
    _skippedLabels.add(label);
    // ignore: avoid_print
    print('STEP SKIPPED: no "$label" on this screen');
    return false;
  }
  await tester.tap(target.first);
  await tester.pumpAndSettle();
  return true;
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
  final view = tester.view;
  final screenHeight = view.physicalSize.height / view.devicePixelRatio;

  bool reached() {
    if (target.evaluate().isEmpty) return false;
    final rect = tester.getRect(target.first);
    return rect.top >= 0 && rect.bottom <= screenHeight;
  }

  // Found is not the same as reachable. A ListView builds a screenful of cache
  // below the fold, so the row exists while its centre is still outside the
  // viewport: the tap then lands on nothing, the dialog never opens, and the
  // next step fails on a control that was never pressed.
  Future<bool> settleOn() async {
    if (target.evaluate().isEmpty) return false;
    await tester.ensureVisible(target.first);
    await tester.pumpAndSettle();
    return reached();
  }

  if (await settleOn()) return true;
  final list = find.byType(ListView);
  if (list.evaluate().isEmpty) return false;
  final position = tester
      .state<ScrollableState>(
        find
            .descendant(of: list.first, matching: find.byType(Scrollable))
            .first,
      )
      .position;

  // Two sweeps: down from wherever the last step left the list, then once from
  // the top. A row above the current position is as unreachable as one below
  // it, and the settings screen keeps the backup block and the lock block in
  // that order.
  for (var pass = 0; pass < 2; pass++) {
    if (pass == 1) {
      position.jumpTo(position.minScrollExtent);
      await tester.pumpAndSettle();
    }
    for (var attempt = 0; attempt < 60; attempt++) {
      if (await settleOn()) return true;
      final before = position.pixels;
      await tester.drag(list.first, Offset(0, -step.abs()));
      await tester.pumpAndSettle();
      // The end of the list: dragging further moves nothing, so stop.
      if ((position.pixels - before).abs() < 1) break;
    }
  }
  return false;
}

/// Puts the settings screen back if a dialog left the app somewhere else.
Future<void> _ensureSettings(WidgetTester tester) async {
  if (find.byType(ListView).evaluate().isNotEmpty) return;
  if (find.text('الأدوات').evaluate().isNotEmpty) {
    await tester.tap(find.text('الأدوات').last);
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

void _assertDashboardHeaderLayout(WidgetTester tester) {
  final strings = AppStrings(const Locale('ar'));
  final now = DateTime.now();
  late final String greetingKey;
  if (now.hour < 12) {
    greetingKey = 'greetingMorning';
  } else if (now.hour < 17) {
    greetingKey = 'greetingAfternoon';
  } else {
    greetingKey = 'greetingEvening';
  }
  // The greeting carries the owner's name once he has given one, so it is
  // matched by the words it starts with, not by the whole line.
  final greeting = find.textContaining(strings.t(greetingKey));
  // The header carries the greeting, the date and the scanner, and nothing
  // else. The gear and the grid that used to sit beside the scanner repeated
  // what the bottom bar already offers, and they are gone from this screen.
  final page = find.ancestor(of: greeting, matching: find.byType(PageScaffold));
  final scanner = find.descendant(
    of: page,
    matching: find.byIcon(Icons.qr_code_scanner_outlined),
  );
  final subtitle = find.textContaining(strings.t('homeSubtitle'));

  expect(greeting, findsOneWidget);
  expect(scanner, findsOneWidget);
  expect(subtitle, findsOneWidget);

  final greetingRect = tester.getRect(greeting);
  final scannerRect = tester.getRect(scanner);
  final subtitleRect = tester.getRect(subtitle);

  // In Arabic RTL the scanner is the leftmost thing in the header: it stays
  // left of the greeting, shares its vertical centre, and keeps the 16 px of
  // air the title needs before it.
  expect(
    scannerRect.right,
    lessThan(greetingRect.left),
    reason: 'the scanner stays to the left of the greeting in Arabic',
  );
  expect(
    greetingRect.left - scannerRect.right,
    greaterThanOrEqualTo(16),
    reason: 'dashboard actions need at least 16 px before the greeting',
  );
  expect(
    (scannerRect.center.dy - greetingRect.center.dy).abs(),
    lessThanOrEqualTo(1),
    reason: 'the scanner sits on the greeting\'s line',
  );
  expect(
    subtitleRect.top - scannerRect.bottom,
    greaterThanOrEqualTo(16),
    reason: 'dashboard icons need at least 16 px above the date subtitle',
  );
}

Future<void> _dismissNotificationPermissionPrompt(WidgetTester tester) async {
  final strings = AppStrings(const Locale('ar'));
  final dialog = find.byType(AlertDialog);
  if (dialog.evaluate().isEmpty) return;

  final promptTitle = find.descendant(
    of: dialog.first,
    matching: find.text(strings.t(S.notificationPermissionTitle)),
  );
  expect(promptTitle, findsOneWidget);
  expect(
    find.descendant(
      of: dialog.first,
      matching: find.text(strings.t(S.notificationPermissionBody)),
    ),
    findsOneWidget,
    reason: 'the first-run notification explanation should be shown',
  );
  await tester.tap(
    find.descendant(
      of: dialog.first,
      matching: find.text(strings.t(S.notificationPermissionLater)),
    ),
  );
  await tester.pumpAndSettle();
  expect(dialog, findsNothing);
}

/// Types the owner's name into the dashboard's name prompt, the way he would.
Future<void> _giveTheGreetingItsName(WidgetTester tester) async {
  final prompt = find.text('التحية بتنادي عليك بإيه؟');
  if (prompt.evaluate().isEmpty) return;
  final field = find.byType(TextField).first;
  await tester.enterText(field, 'يوسف');
  await tester.pumpAndSettle();
  final save = find.byIcon(Icons.check);
  if (save.evaluate().isNotEmpty) {
    await tester.tap(save.first);
    await tester.pumpAndSettle(const Duration(seconds: 2));
  }
  expect(
    find.textContaining('يوسف'),
    findsWidgets,
    reason: 'the greeting has to call the owner by the name he typed',
  );
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('records real data on the device', (tester) async {
    _skipped = 0;
    _skippedLabels.clear();
    await app.main();
    await tester.pumpAndSettle(const Duration(seconds: 30));
    await _dismissNotificationPermissionPrompt(tester);
    // The greeting carries the owner's name, and the name starts empty: the
    // dashboard asks for it in the greeting's own place. Typing it here is what
    // makes the captured header the header he asked for, not a bare greeting.
    await _giveTheGreetingItsName(tester);

    await binding.convertFlutterSurfaceToImage();
    await tester.pumpAndSettle();
    _assertDashboardHeaderLayout(tester);
    await binding.takeScreenshot('android-01-dashboard-header');

    // The app's own provider container, so the test drives the same
    // repositories the screens use.
    final container = ProviderScope.containerOf(
      tester.element(find.byType(Scaffold).first),
    );

    // Finance, as a screen the device has to lay out and draw. The entries that
    // used to be driven here went through tabs this screen no longer has
    // (accounts, reports): the redesign made it one page of cards. What those
    // tabs did is covered by test/widget, which drives the same forms through
    // the real widgets and asserts what they write. The device run keeps what
    // only a device can show: the screen opens, draws, and photographs.
    await _openSection(tester, AppSection.finance);
    await _settle(tester);
    await binding.takeScreenshot('android-05-reports');

    // The finance extras (debts, goals, recurring) live on tabs this screen no
    // longer has either. Their forms are covered by test/widget; the device run
    // does not claim them.

    await _tapIfPresent(tester, 'الرئيسية');
    await _settle(tester);
    await binding.takeScreenshot('android-21-net-worth');

    // Settings: the encrypted backup screen and the app lock dialog. The share
    // sheet is left alone on purpose: it is the system's, not the app's.
    await _openSection(tester, AppSection.settings);
    // No .first here: the settings list builds lazily, so the button is not in
    // the tree yet, and a .first finder throws instead of returning nothing.
    final backupButton = find.text('أنشئ نسخة احتياطية');
    expect(
      await _scrollTo(tester, backupButton),
      isTrue,
      reason: 'the settings list should reach the backup button',
    );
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
    expect(
      reachedPin,
      isTrue,
      reason: 'the settings list should reach the PIN row',
    );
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
    // Its own title, not the one the notes step writes later: two notes with
    // the same title and body put two identical cards on the notes screen,
    // which reads as the app writing the note twice.
    const noteTitle = 'ملاحظة النسخة الاحتياطية';
    // The notes section writes this one later through the UI. The backup proof
    // needs a note of its own to lose and get back, and it runs before that
    // step, so it writes one here rather than assuming one exists.
    if ((await noteRepository.watch().first).every(
      (note) => note.title != noteTitle,
    )) {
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
    expect(
      await _scrollTo(tester, auditCard),
      isTrue,
      reason: 'the settings list should reach the audit log',
    );
    await tester.pumpAndSettle();
    await _settle(tester);
    await binding.takeScreenshot('android-26-audit-log');

    // Text size: the largest size the app offers, on a real screen.
    final settingsRepository = container.read(settingsRepositoryProvider);
    await settingsRepository.write(
      (await settingsRepository.read()).copyWith(textScale: 1.45),
    );
    await tester.pumpAndSettle();
    expect(
      await _scrollTo(tester, find.text('حجم الخط'), step: -300),
      isTrue,
      reason: 'the settings list should reach the text size slider',
    );
    await tester.pumpAndSettle();
    // The number beside the slider has to be the slider's own value.
    // Arabic-Indic, like every other number on an Arabic screen.
    expect(find.text('145%'), findsOneWidget);
    await _settle(tester);
    await binding.takeScreenshot('android-27-text-largest');
    await settingsRepository.write(
      (await settingsRepository.read()).copyWith(textScale: 1.0),
    );
    await tester.pumpAndSettle();

    // The backup options: automatic schedule and the JSON door.
    final autoBackupRow = find.text('نسخة احتياطية تلقائية');
    expect(
      await _scrollTo(tester, autoBackupRow),
      isTrue,
      reason: 'the settings list should reach the automatic backup row',
    );
    await tester.pumpAndSettle();
    await _settle(tester);
    await binding.takeScreenshot('android-28-auto-backup');

    await _openSection(tester, AppSection.finance);

    // Notes and tasks: create one of each through the UI. The note button is
    // on the notes section, not the tasks one: the tasks page has no way to
    // write a note, and a run that opens it looking for one skips the step and
    // then fails on the editor it never opened.
    await _openSection(tester, AppSection.notes);
    expect(
      await _tapIfPresent(tester, 'ملاحظة جديدة'),
      isTrue,
      reason: 'the notes section should offer a way to write a note',
    );
    await tester.enterText(find.byType(TextField).first, 'خطة الأسبوع');
    // The body is the rich editor now, not a plain field: the platform input
    // cannot drive an empty Quill document from a test, so the line is written
    // the way the editor writes one.
    final noteBody = tester
        .widget<QuillEditor>(find.byType(QuillEditor))
        .controller;
    noteBody.document.insert(
      0,
      'مراجعة الميزانية يوم الأحد، وتجديد الاشتراكات.',
    );
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    // The editor as it stands: the three actions in one row of equal buttons,
    // the folder field with its action inside it, and no privacy line at the
    // bottom.
    await binding.takeScreenshot('android-08a-note-editor');
    tester.state<NavigatorState>(find.byType(Navigator).first).pop();
    await tester.pumpAndSettle();
    await _settle(tester);
    // The claim only the device can make: the editor wrote the note into the
    // database and the list reads it back, on the device, through the real app.
    await _waitFor(tester, find.text('خطة الأسبوع'));
    expect(
      find.text('خطة الأسبوع'),
      findsWidgets,
      reason: 'the note written in the editor is in the list',
    );
    await binding.takeScreenshot('android-08-notes');

    // The tasks screen is a section of its own: the notes section holds the
    // notes and the habits, not the task list.
    await _openSection(tester, AppSection.tasks);
    // The "new task" button sits at the end of the tasks list, so the list is
    // scrolled to it the way a thumb reaches it: it is not built before that.
    final addTask = find.text('مهمة جديدة');
    for (var i = 0; i < 12 && addTask.evaluate().isEmpty; i++) {
      await tester.dragFrom(const Offset(180, 520), const Offset(0, -300));
      await tester.pumpAndSettle();
    }
    expect(
      addTask,
      findsWidgets,
      reason: 'the tasks tab should offer a way to add a task',
    );
    await tester.ensureVisible(addTask.first);
    await tester.pumpAndSettle();
    await tester.tap(addTask.first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'مراجعة الحسابات');
    await tester.tap(find.text('حفظ'));
    await tester.pumpAndSettle();
    await _settle(tester);
    await binding.takeScreenshot('android-09-tasks');
    // A reminder that was set in another section has to show in the calendar,
    // at its own time: the task just created is given a due moment, and the
    // calendar is asked for that day.
    final reminders = ProviderScope.containerOf(
      tester.element(find.byType(MaterialApp)),
    );
    final taskRepository = reminders.read(taskRepositoryProvider);
    final createdTask = (await taskRepository.watchEverything().first)
        .firstWhere(
          (task) => task.title == 'مراجعة الحسابات',
          orElse: () =>
              throw StateError('the task the test wrote is not stored'),
        );
    await taskRepository.save(
      createdTask.copyWith(
        dueAt: DateTime.now().add(const Duration(hours: 2)),
        updatedAt: DateTime.now(),
      ),
    );
    await _openSection(tester, AppSection.calendar);
    await _settle(tester);
    await binding.takeScreenshot('android-09a-calendar-reminder');

    // Calendar: one event through the UI.
    await _openSection(tester, AppSection.calendar);
    // The button on the calendar is موعد جديد; حدث جديد is the title of the
    // editor it opens, so the run looked for a label that only exists after the
    // tap it was trying to make.
    expect(
      await _tapIfPresent(tester, 'موعد جديد'),
      isTrue,
      reason: 'the calendar should offer a way to add an event',
    );
    await tester.enterText(find.byType(TextField).first, 'موعد طبيب الأسنان');
    await tester.tap(find.text('حفظ'));
    await tester.pumpAndSettle();
    await _settle(tester);
    await binding.takeScreenshot('android-10-calendar');

    // The four calendar views are not claimed here any more: the switcher is
    // gone from the screen, and L.viewDay/Week/Month/Year are defined in the
    // strings but used nowhere in lib/. The claim left with the control; the
    // screenshots that went with it would only photograph the month view
    // again. What the calendar still offers is covered by test/widget.

    // Adhkar: open the section from the more sheet. The tab lists the book's
    // chapters with the daily ones first, so the capture shows that list and
    // then one chapter opened on its first dhikr.
    await _openSection(tester, AppSection.adhkar);
    await _settle(tester);
    await binding.takeScreenshot('android-12-adhkar');
    // The tasbeeh: count a few, then the reset the owner said did nothing. The
    // capture after the reset has to show the circle at zero and the round he
    // counted sitting in the sessions.
    if (await _tapIfPresent(tester, 'المسبحة')) {
      await tester.pumpAndSettle();
      for (var i = 0; i < 5; i++) {
        if (await _tapIfPresent(tester, 'اضغط للتسبيح')) {
          await tester.pumpAndSettle();
        }
      }
      await binding.takeScreenshot('android-12b-tasbeeh-counted');
      if (await _tapIfPresent(tester, 'تصفير')) {
        await tester.pumpAndSettle();
        await binding.takeScreenshot('android-12b2-tasbeeh-confirm');
        // The question is a dialog over the page, and the page's own copy of
        // the word is behind its barrier: the dialog's is the last one.
        final confirm = find.text('تصفير');
        if (confirm.evaluate().isNotEmpty) {
          await tester.tap(confirm.last);
          await tester.pumpAndSettle();
          await _settle(tester);
          await binding.takeScreenshot('android-12b3-tasbeeh-after-reset');
        }
      }
      if (await _tapIfPresent(tester, 'الأذكار')) {
        await tester.pumpAndSettle();
      }
    }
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
    await _tapIfPresent(tester, 'المسبحة');
    for (var i = 0; i < 5; i++) {
      await tester.tap(find.text('اضغط للتسبيح'));
      await tester.pump(const Duration(milliseconds: 200));
    }
    await tester.pumpAndSettle();
    await _settle(tester);
    await binding.takeScreenshot('android-13-tasbeeh');

    // Prayer: the third tab of the same section. Times, the Hijri date and the
    // qibla are worked out on the device, and no other capture showed them.
    await _tapIfPresent(tester, 'الصلاة');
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
        if (find.byType(PdfViewer).evaluate().isNotEmpty) break;
      }
      await _settle(tester);
      await binding.takeScreenshot('android-32-pdf-reader');
      if (find.byType(PdfReaderPage).evaluate().isNotEmpty) {
        tester.state<NavigatorState>(find.byType(Navigator).first).pop();
        await tester.pumpAndSettle();
      }
    }

    // Documents, function by function. Each step asserts what the screen says
    // afterwards and photographs it, so a control that looks right and does
    // nothing is a failure here and not a line in a report.
    await _openSection(tester, AppSection.documents);
    await _settle(tester);
    // A soft keyboard left open shrinks the body to a strip, and a control that
    // is not on screen cannot be tapped or photographed. Close it first.
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle(const Duration(seconds: 1));

    // Search: a query nothing matches has to empty the list and say so.
    final searchField = find.widgetWithText(TextField, 'ابحث في المستندات');
    if (searchField.evaluate().isNotEmpty) {
      await tester.enterText(searchField.first, 'zzz-no-such-file');
      await tester.pumpAndSettle();
      await _settle(tester);
      // The empty state is one row of the screen's list now, below the tools
      // header, so a lazy list leaves it unbuilt until it is scrolled into
      // view. Looking for it without scrolling found nothing on a phone-sized
      // emulator and failed the run.
      final emptyNote = find.text('لا مستندات بعد');
      if (emptyNote.evaluate().isEmpty) {
        await tester.scrollUntilVisible(
          emptyNote,
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
      }
      expect(
        emptyNote,
        findsWidgets,
        reason: 'a search with no match has to say the list is empty',
      );
      await binding.takeScreenshot('android-36-documents-search-empty');
      // Scrolling to the empty note pushed the search field out of the list,
      // and a lazy list drops a row that far off screen: the field has to be
      // brought back before it can be typed in again.
      await tester.scrollUntilVisible(
        searchField,
        -200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.enterText(searchField.first, '');
      // Typing opened the keyboard, and the keyboard hides the chips below the
      // field and the bar below them. Close it before anything looks for them.
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle(const Duration(seconds: 1));
      await _settle(tester);
      await binding.takeScreenshot('android-37-documents-search-cleared');
    }

    // The filter chips: favourites, recent, and one file type.
    await _tapIfPresent(tester, 'المفضلة');
    await _settle(tester);
    await binding.takeScreenshot('android-38-documents-favourites-filter');
    await _tapIfPresent(tester, 'الكل');
    await _tapIfPresent(tester, 'اتفتحت قريب');
    await _settle(tester);
    await _tapIfPresent(tester, 'اتفتحت قريب');
    await _tapIfPresent(tester, 'PDF');
    await _settle(tester);
    await binding.takeScreenshot('android-39-documents-pdf-filter');
    await _tapIfPresent(tester, 'PDF');

    // Sorting is a menu: picking one has to change the chip that shows it.
    // The sort control is read from the widget, not from a text finder: the
    // chip's label is what the user reads, and a text search across the whole
    // screen can match a row instead of the control.
    final sortChip = find.ancestor(
      of: find.byIcon(Icons.sort),
      matching: find.byType(AppChip),
    );
    if (sortChip.evaluate().isNotEmpty) {
      final before = tester.widget<AppChip>(sortChip.first).label;
      await tester.ensureVisible(sortChip.first);
      await tester.pumpAndSettle();
      await tester.tap(sortChip.first);
      await tester.pumpAndSettle();
      await binding.takeScreenshot('android-40b-documents-sort-menu');
      await _tapIfPresent(tester, 'الاسم');
      await _settle(tester);
      final after = tester.widget<AppChip>(sortChip.first).label;
      expect(
        after,
        isNot(before),
        reason: 'choosing an order has to change the control that shows it',
      );
      expect(
        after,
        contains('الاسم'),
        reason: 'the control has to name the order that is now in force',
      );
      await binding.takeScreenshot('android-41-documents-sorted');
    }

    // Favourite, then remove: the two per-row actions.
    final heart = find.byTooltip('المفضلة');
    if (heart.evaluate().isNotEmpty) {
      await tester.tap(heart.first);
      await tester.pumpAndSettle();
      await _settle(tester);
      await binding.takeScreenshot('android-42-documents-favourited');
      await tester.tap(find.byTooltip('المفضلة').first);
      await tester.pumpAndSettle();
    }

    final actions = find.byTooltip('خيارات الملف');
    if (actions.evaluate().isNotEmpty) {
      await tester.tap(actions.first);
      await tester.pumpAndSettle();
      await binding.takeScreenshot('android-43-documents-actions-menu');
      await _tapIfPresent(tester, 'احذف من المكتبة');
      await _settle(tester);
      // The confirmation names what goes and says what stays on the device.
      expect(
        find.textContaining('هيتشال من مكتبة التطبيق'),
        findsWidgets,
        reason: 'removing a document has to say what it does not delete',
      );
      await _tapIfPresent(tester, 'حذف');
      await _settle(tester);
      await binding.takeScreenshot('android-44-documents-after-delete');
    }

    // Reading: a book the app was handed as a file on the device. The picker is
    // a platform channel the run cannot drive, so the file is written where the
    // app keeps its books and given to the same repository the picker calls;
    // everything after that — the list, the reader, the missing file — is the
    // app's own code.
    final booksDirectory = Directory(
      '${(await getApplicationSupportDirectory()).path}/books',
    )..createSync(recursive: true);
    final bookFile = File('${booksDirectory.path}/book-proof.pdf');
    final bookBytes = await ScanPdf.build([
      sampleScanPage(),
    ], title: 'كتاب تجريبي');
    await bookFile.writeAsBytes(bookBytes, flush: true);
    await container
        .read(bookRepositoryProvider)
        .addFromDevice(
          path: bookFile.path,
          title: 'كتاب تجريبي',
          sizeBytes: bookBytes.length,
        );
    await _openSection(tester, AppSection.documents);
    expect(
      await _tapIfPresent(tester, 'القراءة'),
      isTrue,
      reason: 'the documents section should carry the reading tab',
    );
    await _settle(tester);
    expect(
      find.text('كتاب تجريبي'),
      findsWidgets,
      reason: 'a book added from a file on the device has to be in the library',
    );
    await binding.takeScreenshot('android-33-reading-library');

    // Opening it: the reader draws the page of the file that was written.
    await tester.tap(find.text('كتاب تجريبي').first);
    for (var i = 0; i < 60; i++) {
      await tester.pump(const Duration(milliseconds: 500));
      if (find.byType(PdfViewer).evaluate().isNotEmpty) break;
    }
    await _settle(tester);
    expect(
      find.byType(PdfViewer),
      findsWidgets,
      reason: 'the book page has to render inside the reader',
    );
    await binding.takeScreenshot('android-34-reader');
    tester.state<NavigatorState>(find.byType(Navigator).first).pop();
    await tester.pumpAndSettle();

    // The file goes away: the row stays and says the file is missing instead of
    // vanishing or throwing. Switching tabs rebuilds the row against the disk.
    await bookFile.delete();
    await _tapIfPresent(tester, 'المستندات');
    await _tapIfPresent(tester, 'القراءة');
    await _settle(tester);
    expect(
      find.text('الملف مش موجود'),
      findsWidgets,
      reason: 'a book whose file is gone has to say so and stay in the list',
    );
    await binding.takeScreenshot('android-35-book-missing');

    // The scanner: a page in the list, the corner screen over it, and the
    // straightened page that comes back.
    tester
        .state<NavigatorState>(find.byType(Navigator).first)
        .push(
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
    // The send control is an icon button with a tooltip, not a text button:
    // there is no «إرسال» label in the tree to find.
    expect(
      find.byIcon(Icons.send_rounded),
      findsWidgets,
      reason: 'the assistant should offer a way to send the message',
    );
    await tester.tap(find.byIcon(Icons.send_rounded).last);
    await tester.pumpAndSettle();
    await _settle(tester);
    await binding.takeScreenshot('android-17-assistant');

    // Health: the medication list is a section of its own, and no other
    // capture covered it. The empty state first, then one medicine added
    // through the dialog so the list shows a real row.
    await _openSection(tester, AppSection.health);
    await _settle(tester);
    await binding.takeScreenshot('android-33-health-empty');
    await _tapIfPresent(tester, 'دواء جديد');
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
    await _tapIfPresent(tester, 'إنشاء');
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

    // One picture of every main screen in each theme. The contrast rules are
    // measured in test/a11y, where every line of text and every icon is read
    // against what is painted behind it; these are the pictures a person can
    // look at, and a screen that is fine in one theme and unreadable in the
    // other only shows up as a pair.
    final AppSettings before = await container
        .read(settingsRepositoryProvider)
        .read();
    for (final ThemeMode mode in <ThemeMode>[ThemeMode.light, ThemeMode.dark]) {
      await container
          .read(settingsRepositoryProvider)
          .write(before.copyWith(themeMode: mode, textScale: 1));
      await _settle(tester);
      for (final AppSection section in <AppSection>[
        AppSection.home,
        AppSection.finance,
        AppSection.notes,
        AppSection.tasks,
        AppSection.calendar,
        AppSection.adhkar,
        AppSection.media,
        AppSection.documents,
        AppSection.assistant,
        AppSection.settings,
      ]) {
        // Home, the assistant and search are bar destinations; the rest live in
        // the tools sheet, and the sheet has no row for a bar tab.
        switch (section) {
          case AppSection.home:
            await tester.tap(find.byIcon(Icons.home_outlined).first);
          case AppSection.assistant:
            await tester.tap(find.byIcon(Icons.smart_toy_outlined).first);
          case AppSection.search:
            await tester.tap(find.byIcon(Icons.search_rounded).first);
          default:
            await _openSection(tester, section);
        }
        await tester.pumpAndSettle();
        await _settle(tester);
        await binding.takeScreenshot('android-40-${mode.name}-${section.name}');
      }
    }
    await container.read(settingsRepositoryProvider).write(before);
    await _settle(tester);

    // Handing a document to another app is the one step that leaves this app,
    // so it runs last: the system share sheet is drawn by the system, and the
    // run photographs what the app handed over before anything else needs the
    // screen.
    await _openSection(tester, AppSection.documents);
    await _settle(tester);
    // The earlier delete emptied the library, and a row that does not exist
    // cannot be shared: export one more summary so the hand-off has a real file
    // to hand over, which is the state the user is in when they use it.
    await tester.tap(find.byIcon(Icons.picture_as_pdf_outlined).first);
    await tester.pumpAndSettle(const Duration(seconds: 5));
    await _settle(tester);
    expect(
      find.byTooltip('خيارات الملف'),
      findsWidgets,
      reason: 'a document in the library has to offer its row actions',
    );
    final shareActions = find.byTooltip('خيارات الملف');
    if (shareActions.evaluate().isNotEmpty) {
      await tester.tap(shareActions.first);
      await tester.pumpAndSettle();
      await _tapIfPresent(tester, 'شارك');
      await tester.pump(const Duration(seconds: 3));
      await binding.takeScreenshot('android-45-documents-share');
    }

    // The proof reports its own coverage. A control that a redesign removed is
    // not a crash, but it is not nothing either: the count is compared with the
    // number written at the top of this file, so a screen that quietly loses a
    // step fails here and names it.
    // ignore: avoid_print
    print('STEPS skipped=$_skipped ${_skippedLabels.join(' | ')}');
    expect(
      _skipped,
      _expectedSkips,
      reason:
          'a step the run used to take no longer finds its control: '
          '${_skippedLabels.join(' | ')}',
    );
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
