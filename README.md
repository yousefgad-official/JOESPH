# JOESPH

**PERSONAL LIFE MANAGEMENT**

Organize • Plan • Achieve

Programmed by Eng. Youssef Gad
برمجة المهندس يوسف جاد

---

## What this is

JOESPH is one offline-first app for personal life management on **Android and Windows**, built from a single Flutter codebase. Arabic is the default language with full RTL; English is also supported. Nothing leaves the device: no account, no ads, no analytics, no tracking, and no network code anywhere in the app.

## Status

| Phase | Scope | State |
| --- | --- | --- |
| 1 | Shell, brand identity, Arabic RTL, theme, local database, Finance & Budget end to end | implemented |
| 2 | Notes & Tasks, Calendar & Reminders | next |
| 3 | Adhkar & Tasbeeh, Media Center | planned |
| 4 | Documents & PDF, QR scanner and generator | planned |
| 5 | AI Assistant screen (provider configurable, off by default) | planned |

Sections that are not built yet appear in the navigation with the phase that finishes them. They contain no fake data and no dead controls.

### What phase 1 contains

- **Shell**: adaptive navigation — bottom bar on phones, collapsible sidebar with `Ctrl+1…0` shortcuts on Windows — navy/gold identity, Cairo type, light and dark themes, splash and About with the exact brand lines.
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

- The UI and the domain never touch drift: everything goes through the repository interfaces in `lib/domain/repositories`. A future sync engine can be added as another implementation without rewriting the app. **No sync exists today, by the user's decision; nothing in the app talks to a network for storage.**
- Money is `int` minor units; `Money` is the only place decimals appear.
- Settings (language, theme, currency) live in the same local database, so a restore brings the app back as it was.
- Tests: unit tests for money and budget arithmetic, database tests against an in-memory SQLite, widget tests that drive the real UI to record an expense, and localization parity tests.

## Build

```bash
flutter pub get
dart run build_runner build
flutter analyze
flutter test
flutter build apk --release
flutter build windows --release
```

CI (`.github/workflows/ci.yml`) builds both platforms from the same commit, installs the APK on a real Android emulator and drives the UI with `integration_test`, launches the Windows build and captures a screenshot, then publishes a release on a `v*` tag.

## Privacy

All data stays in a local SQLite database on the device. Backups are files the user exports and keeps. There is no server, no account and no telemetry.
