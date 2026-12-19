# The digit guard, and what it caught

`test/a11y/arabic_digits_test.dart` renders the fourteen sections and reads
every string in the tree. It covers the first screen of each section. The
screens and panels underneath them were not covered, and that is where most of
the numbers live.

`test/a11y/arabic_digits_deep_test.dart` opens those surfaces directly, with
real records, and reads the same way. It was written first and run against the
app as it stood, so the failures below are what the guard found, not what it
was written to allow.

## What it caught, on the first run

Task board:

```
Latin digits on the task board: 1 | 2026-12-19 | 0
```

A stored date printed raw (`2026-12-19`) and Latin counts on the columns.

Habits tab:

```
Latin digits on the habits tab: متتابعة 4 · أفضل تتابع 4 | أُنجزت في آخر أربعة أسابيع 4/28
```

Budget card:

```
Latin digits on the budget card: 139% | حد الميزانية: 9,000.00 ج.م
```

The spent amount went through `MoneyText` and the limit did not, so one card
carried both scripts.

Spending chart:

```
Latin digits on the spending chart: 7,450.00 | 19% | 81%
```

Backup settings:

```
Latin digits on the backup settings: التطبيق بيعمل نسخة مشفرة بنفسه كل كام يوم ويحتفظ بآخر 5 نسخ.
```

The copy carries a Latin digit on purpose — the strings keep Latin and the
screen converts — and this screen did not convert it.

The medication screen, the debts tab, the goals tab and the recurring tab
passed on the first run.

## What the guard does not cover, and why

- **The video player and the PDF reader.** Both need a real file and a platform
  channel; a widget test would either skip them silently or render an error
  state that has no numbers in it. The screenshots from the device run cover
  them instead.
- **The split editor.** It is a private dialog opened from a transaction row,
  with no public constructor to render.
- **The media and documents libraries.** Their numbers come from files on
  disk, so a fixture row without a file renders the empty state.

Every surface listed here is named in the header of the deep test as well, so
the gap is recorded where the guard lives.

## The About card, added after a screenshot showed it

A device screenshot of the settings screen showed `الإصدار 0.2.1 (3)` and
`© 2026 JOESPH` in Latin digits on an Arabic screen. The guard had not been
looking there: the nine surfaces above never included the last card of the
settings page.

The surface was added first and run against the app as it stood, so the failure
below is what the guard found:

```
Latin digits on the About card: 0.2.1 (3) | © 2026 JOESPH — كل الحقوق محفوظة
```

Both are named as exceptions in the test, with their reasons:

- **`0.2.1 (3)`** is an identifier, not a number to read. It has to match
  `pubspec.yaml` (`version: 0.2.1+3`) and the artifact built from it, and
  `test/brand/version_test.dart` keeps `Brand.appVersion` and
  `Brand.buildNumber` equal to pubspec for exactly that reason. Arabic-Indic
  digits here would print a version that exists nowhere else.
- **`© 2026 JOESPH — كل الحقوق محفوظة`** is one LTR legal notice. The year sits
  inside a line that has to name the brand in Latin, which the brand rules fix;
  converting only the year would leave one line in two numeral systems.

Everything else on the card — the description, the developer credit, the
section title — has no digits at all, and the card is now checked on every run.
