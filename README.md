# JOESPH

**PERSONAL LIFE MANAGEMENT**

Organize • Plan • Achieve

Programmed by Eng. Youssef Gad
برمجة المهندس يوسف جاد

---

## What this is

JOESPH is one offline-first app for personal life management on **Android and Windows**, built from a single Flutter codebase. Arabic is the default language with full RTL; English is also supported. Nothing leaves the device on its own: no account, no ads, no analytics, no tracking, and no storage in the cloud. The one network path in the app is the assistant, which posts to a provider the user configures themselves, over https, with the key kept in the platform keystore; until a provider is configured it makes no request at all.

## Status

Every section below is built and reachable from the navigation. A section is
only called built once the emulator run in CI has a screenshot of it from the
same commit, and that run's `screenshots/BUILD.txt` names the commit.

| Section | Scope | State |
| --- | --- | --- |
| A | Home dashboard: 14 cards, hide/show and reorder, saved layout | built |
| B | Finance: accounts, transactions, transfers, budgets with 50/75/90/100 alerts, debts, goals, recurring (recorded at launch and on resume), reports, CSV/PDF export | built |
| C | Notes: folders, tags, checklists, search, archive, trash and restore | built |
| D | Tasks: lists, projects, subtasks, priorities, due dates, today/upcoming/overdue views, board view | built |
| E | Calendar: day/week/month/year, Hijri option, task integration | built |
| F | Reminders, alarms and medications: local notifications, medication log | built |
| G | Adhkar and tasbeeh: reviewed texts, counter with targets, session history | built |
| H | Habits and goals: streaks, heatmap, summaries | built |
| I | QR: scan (camera starts on request), generate, history with copy and delete, links shown left to right | built |
| J | Audio player: local library, queue, sleep timer, background controls | built |
| K | Video player: in-app player with speed, subtitles and resume | built, picture limited on the emulator (see below) |
| L | Document scanner and PDF export: capture, edges, corners, perspective, filters, multi-page PDF | built, OCR not built (no on-device engine) |
| M | PDF reader and file center: render, zoom, search, bookmarks, resume, print, locked files, library with rename/share/copy/move/delete | built on `main` with pdfx; text search and locked files are proven on the `pdfrx` branch |
| N | AI assistant: off by default, the user's own key typed in the app | built |
| O | Backup and security: encrypted backup, automatic schedule, JSON export/import, PIN, biometrics, audit log | built; Drive backup and sync are not built (user decision: local only) |
| P | UX and accessibility: Arabic RTL, contrast tests, scalable text, tooltips, adaptive layouts | built |

Known limits, stated rather than hidden:

- **Video picture on the emulator**: the emulator refuses the player's GL
  context (`EGL_BAD_ATTRIBUTE`). The player, controls, seek and resume work;
  the picture itself is proven on a real device at delivery.
- **OCR for scanned PDFs**: not built. It needs an on-device OCR engine, and
  none is bundled.
- **Google Drive backup and cross-device sync**: not built, by the user's
  decision that the app stays local.

### What phase 1 contains

- **Shell**: adaptive navigation — bottom bar on phones, collapsible sidebar with `Ctrl+1…0` shortcuts on Windows — cobalt and orange on dark navy and cream, Montserrat for Latin and Tajawal for Arabic, light and dark themes, splash and About with the exact brand lines.
- **Finance**: accounts (cash, bank, wallet, savings, credit) with computed balances; income, expense and transfer transactions; categories; monthly and per-category budgets with 50/75/90/100% thresholds; dashboard summary; category breakdown and six-month trend charts; month stepper, filters, edit and delete; CSV export.
- **Money correctness**: amounts are stored as integer minor units (piastres), so no floating point error can reach a balance. Transfers move money between accounts and are excluded from every income and expense total.

## Architecture

```
lib/
  core/      brand, tokens, theme, localization, money and date formatting
  domain/    models, repository interfaces, budget arithmetic
  data/      drift database, tables, repository implementations
  features/  shell, dashboard, finance, settings, upcoming sections
  app/       app widget, providers, section list
```

- The UI and the domain never touch drift: everything goes through the repository interfaces in `lib/domain/repositories`. A future sync engine can be added as another implementation without rewriting the app. **No sync exists today, by the user's decision; nothing in the app talks to a network for storage.** The only request the app can make is the assistant's, to the provider the user enters, and it carries nothing but the messages they typed.
- Money is `int` minor units; `Money` is the only place decimals appear.
- Settings (language, theme, currency) live in the same local database, so a restore brings the app back as it was.
- Tests: unit tests for money and budget arithmetic, database tests against an in-memory SQLite, widget tests that drive the real UI to record an expense, and localization parity tests.

## Build from a clean folder

Nothing but source is in the repository: no build output, no database files, no
keys. These are the only steps needed on a machine with Flutter 3.50.3 and the
Android SDK (and Visual Studio with the C++ workload for Windows):

```bash
git clone https://github.com/yousefgad-official/JOESPH.git
cd JOESPH
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter analyze          # must print: No issues found!
flutter test             # the whole suite, no device needed
flutter build apk --release
flutter build windows --release
```

Signing for a release APK comes from `android/key.properties`, which is not in
the repository; without it the build signs with the debug key. CI writes that
file from a repository secret.

The screenshots are produced by the same commit:

```bash
flutter drive --driver=test_driver/integration_test.dart \
  --target=integration_test/app_test.dart -d <device>
```

CI (`.github/workflows/ci.yml`) does all of the above on every push to `main`
(and to the `pdfrx` branch), then publishes a release on a `v*` tag. Each run
uploads the screenshots together with `screenshots/BUILD.txt`, which names the
commit and the app version the pictures came from.

## The end-to-end run

`integration_test/app_test.dart` drives the installed app on a fresh install,
in this order, and takes a screenshot at each named step:

1. First launch on an empty database: the dashboard, with the greeting and the
   cards a fresh install keeps.
2. Create an account, record an expense, and check it reaches the ledger.
3. Budgets: create one and see it counted.
4. Transactions, reports, and the month stepper.
5. Finance extras: a debt, a savings goal and a recurring entry through the UI,
   then the net worth card on the dashboard.
6. Notes and tasks: create one of each through the UI.
7. Calendar: one event, then the week, day and year views.
8. Adhkar: open the section and count one dhikr; then tasbeeh.
9. Media: a real audio file played from the library; then a real video clip in
   the in-app player.
10. Documents: export a branded PDF through the UI and check it lands in the
    library.
11. The PDF reader on that file: the real renderer, the real page.
12. The scanner: a page in the list, the corner screen over it, and the
    straightened page that comes back.
13. Settings: the encrypted backup screen and its password dialog.
14. App lock: set a PIN, see the lock screen, unlock with the same PIN, and
    check the section survives the lock.
15. Audit log, text size at 145%, and the automatic backup row.
16. Release build: install the release APK, launch it, and capture the running
    app.

A second run, `integration_test/reminder_test.dart`, schedules a real reminder
and reads the alarm back from the device.

## Privacy

All data stays in a local SQLite database on the device. Backups are files the user exports and keeps. There is no server, no account and no telemetry.
