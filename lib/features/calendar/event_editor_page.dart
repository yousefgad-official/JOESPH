import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../../app/providers.dart';
import '../common/confirm_delete.dart';
import '../../core/format/dates.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/l10n/keys.dart';
import '../../core/theme/tokens.dart';
import '../../core/notifications/notification_service.dart';
import '../../domain/models/calendar_event.dart';
import '../common/toast.dart';

Future<void> openEventEditor(
  BuildContext context, {
  CalendarEvent? event,
  DateTime? initialDay,
}) {
  return Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) =>
          EventEditorPage(event: event, initialDay: initialDay),
    ),
  );
}

class EventEditorPage extends ConsumerStatefulWidget {
  const EventEditorPage({super.key, this.event, this.initialDay});

  final CalendarEvent? event;
  final DateTime? initialDay;

  @override
  ConsumerState<EventEditorPage> createState() => _EventEditorPageState();
}

class _EventEditorPageState extends ConsumerState<EventEditorPage> {
  late final TextEditingController _titleController;
  late final TextEditingController _locationController;
  late final TextEditingController _notesController;
  late DateTime _start;
  late DateTime _end;
  late bool _allDay;
  int? _reminderMinutes;
  bool _titleMissing = false;

  @override
  void initState() {
    super.initState();
    final event = widget.event;
    _titleController = TextEditingController(text: event?.title ?? '');
    _locationController = TextEditingController(text: event?.location ?? '');
    _notesController = TextEditingController(text: event?.notes ?? '');
    final day = widget.initialDay ?? DateTime.now();
    _start = event?.startsAt ?? DateTime(day.year, day.month, day.day, 9);
    _end =
        event?.endsAt ?? DateTime(day.year, day.month, day.day, 10);
    _allDay = event?.allDay ?? false;
    _reminderMinutes = event?.reminderMinutesBefore;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _locationController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final theme = Theme.of(context);
    final locale = strings.locale.languageCode;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.event == null ? strings.t('newEvent') : strings.t('edit'),
        ),
        actions: [
          if (widget.event != null)
            IconButton(
              tooltip: strings.t('delete'),
              onPressed: () async {
                final event = widget.event!;
                if (!await confirmDelete(context, what: event.title)) return;
                await ref.read(eventRepositoryProvider).delete(event.id);
                await NotificationService.cancel(
                  stableNotificationId(event.id),
                );
                if (context.mounted) Navigator.of(context).pop();
              },
              icon: const Icon(Icons.delete_outline),
            ),
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: Space.s,
              vertical: Space.s,
            ),
            child: FilledButton(
              onPressed: _save,
              child: Text(strings.t('save')),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: ListView(
              padding: const EdgeInsets.all(Space.l),
              children: [
                TextField(
                  controller: _titleController,
                  autofocus: widget.event == null,
                  decoration: InputDecoration(
                    labelText: strings.t('eventTitle'),
                    prefixIcon: const Icon(Icons.event_note_outlined),
                    errorText:
                        _titleMissing ? strings.t('required') : null,
                  ),
                ),
                const SizedBox(height: Space.l),
                InkWell(
                  onTap: _pickDate,
                  borderRadius: Radii.cardBorder,
                  child: InputDecorator(
                    decoration: InputDecoration(
                      labelText: strings.t('date'),
                      prefixIcon: const Icon(Icons.calendar_today_outlined),
                    ),
                    child: Text(Dates.fullDate(_start, locale)),
                  ),
                ),
                const SizedBox(height: Space.l),
                Row(
                  children: [
                    Expanded(
                      child: InkWell(
                        onTap: _allDay ? null : () => _pickTime(isStart: true),
                        borderRadius: Radii.cardBorder,
                        child: InputDecorator(
                          decoration: InputDecoration(
                            labelText: strings.t('starts'),
                            prefixIcon: const Icon(Icons.schedule),
                          ),
                          child: Text(
                            _allDay
                                ? strings.t('allDay')
                                : Dates.time(_start, strings.locale.languageCode),
                            textDirection: TextDirection.ltr,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: Space.s),
                    Expanded(
                      child: InkWell(
                        onTap: _allDay ? null : () => _pickTime(isStart: false),
                        borderRadius: Radii.cardBorder,
                        child: InputDecorator(
                          decoration: InputDecoration(
                            labelText: strings.t('ends'),
                            prefixIcon: const Icon(Icons.schedule_outlined),
                          ),
                          child: Text(
                            _allDay
                                ? strings.t('allDay')
                                : Dates.time(_end, strings.locale.languageCode),
                            textDirection: TextDirection.ltr,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: Space.s),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  // The switch said "today", which is a day, not a length: the
                  // user could not tell it made the event last all day.
                  title: Text(strings.t('allDay')),
                  value: _allDay,
                  onChanged: (value) => setState(() => _allDay = value),
                ),
                const SizedBox(height: Space.s),
                TextField(
                  controller: _locationController,
                  decoration: InputDecoration(
                    labelText:
                        '${strings.t('location')} (${strings.t('optional')})',
                    prefixIcon: const Icon(Icons.place_outlined),
                  ),
                ),
                const SizedBox(height: Space.l),
                DropdownButtonFormField<int?>(
                  initialValue: _reminderMinutes,
                  decoration: InputDecoration(
                    labelText: strings.t('reminder'),
                    prefixIcon: const Icon(Icons.notifications_outlined),
                  ),
                  items: [
                    DropdownMenuItem<int?>(
                      value: null,
                      child: Text(strings.t('noReminder')),
                    ),
                    DropdownMenuItem<int?>(
                      value: 15,
                      child: Text(strings.t('reminder15')),
                    ),
                    DropdownMenuItem<int?>(
                      value: 60,
                      child: Text(strings.t('reminder60')),
                    ),
                    DropdownMenuItem<int?>(
                      value: 1440,
                      child: Text(strings.t('reminder1440')),
                    ),
                  ],
                  onChanged: (value) =>
                      setState(() => _reminderMinutes = value),
                ),
                const SizedBox(height: Space.l),
                TextField(
                  controller: _notesController,
                  maxLines: 3,
                  decoration: InputDecoration(
                    labelText:
                        '${strings.t('note')} (${strings.t('optional')})',
                    alignLabelWithHint: true,
                  ),
                ),
                const SizedBox(height: Space.l),
                Row(
                  children: [
                    Icon(
                      Icons.info_outline,
                      size: 14,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        strings.t(L.upcomingBody),
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontSize: 11,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: Space.l),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _start,
      firstDate: DateTime(2000),
      lastDate: DateTime(DateTime.now().year + 10),
    );
    if (picked == null) return;
    final startDelta = _end.difference(_start);
    setState(() {
      _start = DateTime(
        picked.year,
        picked.month,
        picked.day,
        _start.hour,
        _start.minute,
      );
      _end = _start.add(startDelta);
    });
  }

  Future<void> _pickTime({required bool isStart}) async {
    final value = isStart ? _start : _end;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(value),
    );
    if (picked == null) return;
    final updated = DateTime(
      value.year,
      value.month,
      value.day,
      picked.hour,
      picked.minute,
    );
    setState(() {
      if (isStart) {
        final duration = _end.difference(_start);
        _start = updated;
        _end = updated.add(duration);
      } else {
        _end = updated.isAfter(_start)
            ? updated
            : _start.add(const Duration(hours: 1));
      }
    });
  }

  Future<void> _save() async {
    final strings = context.strings;
    if (_titleController.text.trim().isEmpty) {
      setState(() => _titleMissing = true);
      return;
    }
    final now = DateTime.now();
    final existing = widget.event;
    final start = _allDay
        ? DateTime(_start.year, _start.month, _start.day)
        : _start;
    final end = _allDay
        ? DateTime(_end.year, _end.month, _end.day, 23, 59)
        : _end;

    final event = CalendarEvent(
      id: existing?.id ?? const Uuid().v4(),
      title: _titleController.text.trim(),
      notes: _notesController.text.trim().isEmpty
                ? null
                : _notesController.text.trim(),
      location: _locationController.text.trim().isEmpty
                ? null
                : _locationController.text.trim(),
      startsAt: start,
      endsAt: end,
      allDay: _allDay,
      reminderMinutesBefore: _reminderMinutes,
      createdAt: existing?.createdAt ?? now,
      updatedAt: now,
    );
    await ref.read(eventRepositoryProvider).save(event);
    // Not awaited: the event is saved, and the screen must close. Waiting on
    // the notification plugin leaves the editor open with a saved event
    // behind it, which is how the same event gets saved twice.
    unawaited(
      _syncReminder(event, locale: strings.locale.languageCode).catchError((
        Object error,
      ) {
        debugPrint('the event reminder could not be scheduled: $error');
      }),
    );
    if (!mounted) return;
    Navigator.of(context).pop();
    showToast(context, strings.t('eventSaved'));
  }

  Future<void> _syncReminder(
    CalendarEvent event, {
    required String locale,
  }) async {
    final id = stableNotificationId(event.id);
    await NotificationService.cancel(id);
    final minutes = event.reminderMinutesBefore;
    if (minutes == null) return;
    final when = event.startsAt.subtract(Duration(minutes: minutes));
    if (when.isBefore(DateTime.now())) return;

    final permissions = await NotificationService.check();
    if (!permissions.notificationsGranted) {
      await NotificationService.request();
    }
    await NotificationService.scheduleEventReminder(
      id: id,
      title: event.title,
      body: Dates.fullDate(event.startsAt, locale),
      when: when,
    );
  }
}
