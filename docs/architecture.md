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

## Schema (v1)

- `accounts` (id, name, type, opening_balance_minor, currency, archived, timestamps)
- `categories` (id, name, kind, color_hex, icon_key, archived, created_at)
- `transactions` (id, type, amount_minor, currency, occurred_at, account_id, category_id, transfer_account_id, payee, note, timestamps) with indexes on date, account and category
- `budgets` (id, period_key, category_id, limit_minor, currency, timestamps)
- `settings_entries` (key, value)

Foreign keys are enabled on open. Migrations are declared in `AppDatabase.migration`.
