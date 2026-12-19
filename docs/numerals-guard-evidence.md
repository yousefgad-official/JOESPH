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
  state that has no numbers in it. The device run photographs them instead:
  `android-14b-video-player.png` after an `expect` on the play control, and
  `android-32-pdf-reader.png` after waiting for `PdfViewPinch`. That is visual
  evidence a person can read, not a gate that fails a build.
- **The media and documents libraries.** Their numbers come from files on
  disk, so a fixture row without a file renders the empty state. The device run
  photographs the media library (`android-14-media.png`); the documents library
  is covered by `test/widget`.

### The split editor moved out of this list

It was recorded here as a private dialog with no public entry point. That was
wrong: `showSplitEditor` (`lib/features/finance/widgets/split_editor.dart:15`)
is public, so the guard opens it the way a transaction row does and reads it.
Written first and run against the app as it stood, it failed:

```
Latin digits on the split editor: المتبقي: 1,250.50 ج.م
```

The remaining line and the mismatch message both printed a Latin amount beside
Arabic copy. Both now go through `Numerals`, and the editor is the eleventh
surface.

Every surface still listed above is named in the header of the deep test as
well, so the gap is recorded where the guard lives.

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
