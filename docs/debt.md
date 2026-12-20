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

## Number formatting findings, checked on the current branch

The earlier review listed these as open. They are no longer open in the current
source: the budget period uses `Dates`, account counts use `Plural`, the backup
note runs through `Numerals`, and the unused threshold-choice chips were
removed because they saved no setting. Budget alerts at 50%, 75%, 90% and 100%
remain implemented by `BudgetAlertLevel`.

The Arabic amount-entry hint now uses Arabic-Indic digits (`٠.٠٠`), while
keeping the decimal point supported by the app font, with a widget regression
test in `test/widget/app_flow_test.dart`.

## Test coverage that is known to be missing

- **Media and documents** in the digit gate: their rows point at files on
  disk, and the numbers on them (a duration, a page count, a size) come from
  the file. They are covered by the screenshots instead, and named in the
  exception list at the top of `test/a11y/arabic_digits_test.dart`.
- **The 24 pushed screens and 34 sheets/dialogs**: they need a press to open.
  The independent tap-through review covers them.

## Verified since this note

- **`test/widget/dashboard_habits_link_test.dart` no longer reproduces the
  recorded layout failure.** It passes as part of `flutter test test/widget` on
  local commit `654c2e7`; all 73 widget tests in that run passed.
