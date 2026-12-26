# Architecture

## Layers

1. **Presentation** (`lib/features`): widgets only. They read providers and call repositories.
2. **Application** (`lib/app/providers.dart`): Riverpod providers wiring repositories, streams and derived aggregates (month totals, budget progress, total balance).
3. **Domain** (`lib/domain`): plain Dart models (`Account`, `Category`, `Txn`, `Budget`), repository interfaces, and pure logic (`BudgetEngine`, `Money`).
4. **Data** (`lib/data`): drift schema (`app_database.dart`, `tables.dart`) and repository implementations.

## Why repository interfaces

The user decided there is no sync and no server. To keep that decision reversible, every read and write goes through an interface in `lib/domain/repositories`. Adding sync later means adding an implementation that composes a local store with a remote one; no screen changes.

## Money

All amounts are `int` minor units. `Money` formats with Latin digits and the currency symbol and parses Arabic-Indic digits, Arabic separators and thousands separators.

## Schema (v13)

Thirty-one tables, added one version at a time. `AppDatabase.schemaVersion` is the
authority; this list is the map.

**Money** `accounts`, `categories`, `transactions`, `budgets`, `txn_splits`
(one line of a split transaction), `recurring_rules` (a rule that runs itself,
with the day of the month it was set for), `debts`, `savings_goals`.

**Notes and tasks** `folders`, `notes`, `note_tags`, `tags`, `projects`,
`tasks`.

**Worship** `adhkar_progress` (the count for one dhikr on one day),
`adhkar_favourites`, `tasbeeh_states`, `tasbeeh_sessions`.

**Media and files** `media_items` (a local video with the second it was left
at), `documents` (a file the app filed, and the page it was left on),
`qr_scans`, `books` (a reading-library entry tied to a file on the device).

**Health** `medications` (times of day, course dates, stock), `medication_logs`
(one dose on one day), `habits`, `habit_logs`.

**Assistant** `assistant_configs`, `assistant_messages`.

**Everything else** `events`, `audit_entries` (what changed and when),
`settings_entries` (key/value).

Foreign keys are enabled on open. Every version adds tables or nullable
columns; nothing is dropped, so an upgrade from v1 keeps the money data. The
upgrade path is declared in `AppDatabase.migration` and covered by
`test/data/migration_test.dart`: it upgrades a v1 file, checks v11-to-v12 and
v12-to-v13 migrations, and preserves existing data.
