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
