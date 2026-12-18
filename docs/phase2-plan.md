# Phase 2 plan

> **Historical document.** This was the plan written before phase 2 started.
> Parts of it shipped (habits, medications, the adhkar and prayer sections) and
> parts were dropped (task tags, FTS5 over notes). Read it as the intent at the
> time, not as a description of the app: `docs/architecture.md` and the code are
> what the app does now.

## Planned schema, as written then

- `folders` (id, name, parent_id, created_at)
- `notes` (id, folder_id, title, body, pinned, favorite, archived, deleted_at, created_at, updated_at) + FTS5 index over title and body
- `tags` (id, name), `note_tags` (note_id, tag_id), `task_tags`
- `projects` (id, name, color_hex, archived, created_at)
- `tasks` (id, project_id, parent_task_id, title, notes, priority, status, due_at, completed_at, created_at, updated_at)
- `events` (id, title, notes, location, starts_at, ends_at, all_day, recurrence_rule, reminder_minutes, created_at)
- `reminders` (id, owner_type, owner_id, fire_at, fired, created_at)

Migration: bump `schemaVersion` to 2 and add `onUpgrade` creating only the new tables, with a test that opens v1, upgrades, and keeps finance rows.

## Notes
List with search, pin, favorite, archive; editor with autosave, markdown preview, folder and tags; trash with restore and permanent delete.

## Tasks
Views: Today, Upcoming, Overdue, by project, and a completed log. Fields: priority, due date, project, subtasks, notes. Completion moves a task to the log with a timestamp.

## Calendar & reminders
Month grid with event dots and a day agenda; create and edit events; reminders scheduled with `flutter_local_notifications` on Android (permission requested contextually, exact-alarm permission only when the user turns on exact reminders) and Windows local notifications. A reminder reliability panel shows permission state and the number of scheduled reminders, and says plainly what the OS can block.

## Proof
Integration test on the emulator: create a note with a tag, create a task due today and complete it, create an event with a reminder, then screenshot the notes list, task views and the month grid. Windows: same flows, screenshot.

## Not in phase 2
Recurring tasks beyond daily/weekly/monthly, habit tracking, medication schedules (phase 3 with adhkar), attachments on notes (phase 4 with the file manager).

Habits and medication schedules were built in the end, and the adhkar section
ships with them; task tags and the FTS5 index over notes were dropped.
