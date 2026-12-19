# Known, deliberately deferred

Each line is a decision that was made and written down, not a thing that was
forgotten. Nothing here is a surprise found later.

## Layout

- **Header action buttons sit below the title on a phone.** `PageScaffold`
  moves them to their own row under 620 logical pixels, so the title stops
  wrapping. The design puts them beside the title. Deferred until the shell is
  touched once, because `PageScaffold` is in every screenshot and the change
  is cosmetic.
- **The QR camera frame is a card, not a full sheet.** The design asks for a
  sheet. Deferred with the same reasoning.

## Numbers written by a screen instead of by a shared formatter

Found by the independent review on `main` @ `26d3abd`. Every one of these
should go through `Numerals` / `Dates` / `MoneyText`, and any format they need
that does not exist yet belongs in that component, not in the screen.

- `2026-12 • EGP` — the budget period, in the add-budget sheet.
- `50%` / `75%` / `90%` — the alert thresholds, same sheet.
- `0 الحسابات` — the account count in the home customiser.
- `0٫00` — a Latin zero with an Arabic decimal separator, in add-expense.
- `آخر 5 نسخ` — the backup count in the lock-code dialog.

## Test coverage that is known to be missing

- **Media and documents** in the digit gate: their rows point at files on
  disk, and the numbers on them (a duration, a page count, a size) come from
  the file. They are covered by the screenshots instead, and named in the
  exception list at the top of `test/a11y/arabic_digits_test.dart`.
- **The 24 pushed screens and 34 sheets/dialogs**: they need a press to open.
  The independent tap-through review covers them.

## Open bug

- **`test/widget/dashboard_habits_link_test.dart`** fails with
  `No Material widget found` and `A RenderFlex overflowed by 97631 pixels`
  at `lib/features/notes/notes_page.dart:56/59`, reached through a
  `SliverMultiBoxAdaptorElement`. The notes section renders without error when
  opened directly, so the trigger is the route into it, not the page itself.
