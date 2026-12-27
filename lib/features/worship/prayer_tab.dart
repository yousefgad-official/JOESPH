import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/format/numerals.dart';
import '../../core/format/dates.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/l10n/keys.dart';
import '../../core/location/device_location.dart';
import '../../core/prayer/prayer_cities.dart';
import '../../core/prayer/prayer_location.dart';
import '../../core/prayer/prayer_times.dart';
import '../../core/theme/tokens.dart';
import '../../domain/models/app_settings.dart';
import '../common/section_card.dart';
import 'location_control.dart';

/// Prayer times, the Hijri date and the Qibla direction, all worked out on the
/// device. No network, no server, and every screen says the times are a
/// calculation rather than a mosque's announcement.
class PrayerTab extends ConsumerStatefulWidget {
  const PrayerTab({super.key, this.now});

  /// The moment the screen reads the clock at. Left null in the app; a test
  /// sets it to stand at a particular time of day.
  final DateTime? now;

  @override
  ConsumerState<PrayerTab> createState() => _PrayerTabState();
}

class _PrayerTabState extends ConsumerState<PrayerTab> {
  Timer? _ticker;
  late DateTime _now = widget.now ?? DateTime.now();

  /// What the last press of "use my location" ended in. Idle until the user
  /// asks, and nothing here reads the device on its own.
  LocationControlState _location = const LocationControlState.idle();

  @override
  void initState() {
    super.initState();
    // One tick a minute keeps the countdown honest without waking the device.
    _ticker = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  /// Twelve hours with a meridiem, like every other time in the app.
  String _clock(DateTime time, {required bool isArabic}) =>
      Dates.time(time, isArabic ? 'ar' : 'en');

  /// One press, one read. The point replaces the city only when the device
  /// actually answered; every refusal leaves the manual city exactly as it was
  /// and says which refusal it was.
  Future<void> _useMyLocation() async {
    if (_location.isReading) return;
    setState(() => _location = const LocationControlState.reading());
    final reader = ref.read(prayerLocationReaderProvider);
    // The service caps every step it owns, and this caps the lot: whatever
    // happens inside, the card stops saying it is reading and says why. A
    // spinner with no end is worse than a line the user can act on.
    final attempt = await reader.readOnce().timeout(
      const Duration(seconds: 60),
      onTimeout: () => const LocationRefused(LocationFailure.noAnswer),
    );
    if (!mounted) return;
    switch (attempt) {
      case final LocationFound found:
        final repository = ref.read(settingsRepositoryProvider);
        final settings = await repository.read();
        await repository.write(settingsWithDeviceLocation(settings, found));
        if (!mounted) return;
        setState(() => _location = LocationControlState.fixed(found));
      case final LocationRefused refused:
        setState(
          () => _location = LocationControlState.refused(
            refused.reason,
            detail: refused.detail,
          ),
        );
    }
  }

  Future<void> _openAppSettings() async {
    await ref.read(locationServiceProvider).openAppSettings();
  }

  Future<void> _openLocationSettings() async {
    await ref.read(locationServiceProvider).openLocationSettings();
  }

  String _remaining(DateTime target) {
    final delta = target.difference(_now);
    if (delta.isNegative) return '—';
    final hours = delta.inHours;
    final minutes = delta.inMinutes % 60;
    final strings = context.strings;
    // A countdown the user reads every day: the numbers are drawn in the
    // screen's own digits, not left as the raw ints.
    String n(int value) => Numerals.of('$value', isArabic: strings.isArabic);
    if (hours == 0) return '${n(minutes)} ${strings.t(L.minutesShort)}';
    return '${n(hours)} ${strings.t(L.hourShort)} '
        '${n(minutes)} ${strings.t(L.minutesShort)}';
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final theme = Theme.of(context);
    final settings = ref.watch(settingsProvider).value;
    final city = settings?.prayerCity ?? 'المنصورة';
    final latitude = settings?.prayerLatitude ?? 31.0409;
    final longitude = settings?.prayerLongitude ?? 31.3785;
    final locationSource =
        settings?.prayerLocationSource ?? PrayerLocationSource.manual;
    // An empty name means the device answered and the platform could not name
    // the point: the screen says so rather than inventing a city.
    final cityLabel = city.isEmpty ? strings.t(L.locationUnknownName) : city;
    final methodIndex = settings?.prayerMethodIndex ?? 0;
    final method =
        PrayerMethod.all[methodIndex.clamp(0, PrayerMethod.all.length - 1)];

    final offset = _now.timeZoneOffset;
    final times = computePrayerTimes(
      date: _now,
      latitude: latitude,
      longitude: longitude,
      utcOffset: offset,
      method: method,
    );
    final hijri = toHijri(_now);
    final bearing = qiblaBearing(latitude: latitude, longitude: longitude);

    final entries = <({String label, DateTime time, IconData icon})>[
      (
        label: strings.t(L.fajr),
        time: times.fajr,
        icon: Icons.nightlight_round,
      ),
      (
        label: strings.t(L.sunrise),
        time: times.sunrise,
        icon: Icons.wb_twilight,
      ),
      (
        label: strings.t(L.dhuhr),
        time: times.dhuhr,
        icon: Icons.light_mode_outlined,
      ),
      (label: strings.t(L.asr), time: times.asr, icon: Icons.wb_sunny_outlined),
      (
        label: strings.t(L.maghrib),
        time: times.maghrib,
        icon: Icons.wb_twilight_outlined,
      ),
      (
        label: strings.t(L.isha),
        time: times.isha,
        icon: Icons.bedtime_outlined,
      ),
    ];

    // The next prayer is the first prayer still ahead today, or Fajr tomorrow.
    // Sunrise is in the list because people want to see it, but it is not a
    // prayer: it must never be named «الصلاة القادمة», or the card reads like
    // the times are wrong.
    final next = nextPrayerMoment(
      entries: [
        for (final entry in entries)
          if (entry.label != strings.t(L.sunrise))
            (label: entry.label, time: entry.time),
      ],
      now: _now,
      fajrLabel: strings.t(L.fajr),
      tomorrowFajr: computePrayerTimes(
        date: _now.add(const Duration(days: 1)),
        latitude: latitude,
        longitude: longitude,
        // Tomorrow's own offset: on the night the clocks move, today's would
        // put the Fajr this card counts down to an hour out.
        utcOffset: DateTime(
          _now.year,
          _now.month,
          _now.day + 1,
          12,
        ).timeZoneOffset,
        method: method,
      ).fajr,
    );
    final nextLabel = next.label;
    final nextTime = next.time;

    return ListView(
      padding: EdgeInsets.only(
        bottom: MediaQuery.paddingOf(context).bottom + 112,
      ),
      children: [
        SectionCard(
          title: strings.t(L.prayerTimes),
          trailing: Text(
            // The Hijri label is built in the model as «10 رجب 1448 هـ»: a
            // string with numbers inside, so the digits are converted where it
            // is drawn, not where it is made.
            Numerals.of(hijri.label, isArabic: strings.isArabic),
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.secondary,
              fontWeight: FontWeight.w700,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.mosque_outlined,
                    size: 18,
                    color: theme.colorScheme.secondary,
                  ),
                  const SizedBox(width: Space.s),
                  Expanded(
                    child: Text(
                      '$cityLabel · ${method.label}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
              if (locationSource == PrayerLocationSource.device) ...[
                const SizedBox(height: 4),
                Padding(
                  padding: const EdgeInsetsDirectional.only(start: 26),
                  child: Text(
                    '${strings.t(L.locationFromDevice)} · '
                    '${Numerals.of('${latitude.toStringAsFixed(3)}°, ${longitude.toStringAsFixed(3)}°', isArabic: strings.isArabic)}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontSize: 11,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: Space.m),
              Container(
                padding: const EdgeInsets.all(Space.m),
                decoration: BoxDecoration(
                  color: theme.colorScheme.secondary.withValues(alpha: 0.12),
                  borderRadius: Radii.cardBorder,
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.notifications_active_outlined,
                      size: 18,
                      color: theme.colorScheme.secondary,
                    ),
                    const SizedBox(width: Space.s),
                    Expanded(
                      child: Text(
                        '${strings.t(L.nextPrayer)}'
                        ' · $nextLabel '
                        '${_clock(nextTime, isArabic: strings.isArabic)}',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Text(
                      _remaining(nextTime),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: Space.m),
              for (final entry in entries)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    children: [
                      Icon(
                        entry.icon,
                        size: 16,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: Space.s),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              entry.label,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontWeight: entry.label == nextLabel
                                    ? FontWeight.w800
                                    : FontWeight.w500,
                                color: entry.label == nextLabel
                                    ? theme.colorScheme.secondary
                                    : null,
                              ),
                            ),
                            if (entry.label == strings.t(L.sunrise))
                              Text(
                                strings.t(L.sunriseNote),
                                style: theme.textTheme.bodySmall?.copyWith(
                                  fontSize: 10,
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                          ],
                        ),
                      ),
                      Text(
                        _clock(entry.time, isArabic: strings.isArabic),
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: entry.label == nextLabel
                              ? theme.colorScheme.secondary
                              : null,
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: Space.s),
              Text(
                strings.t(L.prayerCalcNote),
                style: theme.textTheme.bodySmall?.copyWith(
                  fontSize: 11,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: Space.l),
        SectionCard(
          title: strings.t(L.qibla),
          child: Row(
            children: [
              Container(
                width: 84,
                height: 84,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: theme.colorScheme.secondary,
                    width: 2,
                  ),
                ),
                child: Transform.rotate(
                  angle: bearing * 3.1415926535 / 180,
                  child: Icon(
                    Icons.navigation,
                    size: 46,
                    color: theme.colorScheme.secondary,
                  ),
                ),
              ),
              const SizedBox(width: Space.m),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      Numerals.of(
                        '${bearing.round()}° · ${compassLabel(bearing)}',
                        isArabic: strings.isArabic,
                      ),
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      strings.t(L.qiblaNote),
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontSize: 11,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: Space.l),
        SectionCard(
          title: strings.t(L.prayerCity),
          child: Column(
            children: [
              LocationControl(
                state: _location,
                onUseLocation: _useMyLocation,
                onOpenAppSettings: _openAppSettings,
                onOpenLocationSettings: _openLocationSettings,
              ),
              const SizedBox(height: Space.m),
              DropdownButtonFormField<String>(
                initialValue: PrayerCity.all.any((c) => c.name == city)
                    ? city
                    : null,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: strings.t(L.prayerCity),
                  prefixIcon: const Icon(Icons.place_outlined),
                ),
                hint: Text(cityLabel),
                items: [
                  for (final place in PrayerCity.all)
                    DropdownMenuItem(
                      value: place.name,
                      child: Text(place.name),
                    ),
                ],
                onChanged: (value) {
                  if (value == null || settings == null) return;
                  final place = PrayerCity.all.firstWhere(
                    (c) => c.name == value,
                  );
                  // A hand-picked city is the user's own choice: it replaces an
                  // earlier device reading and is recorded as manual.
                  ref
                      .read(settingsRepositoryProvider)
                      .write(settingsWithManualCity(settings, place));
                },
              ),
              const SizedBox(height: Space.m),
              DropdownButtonFormField<int>(
                initialValue: methodIndex,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: strings.t(L.prayerMethodLabel),
                  prefixIcon: const Icon(Icons.calculate_outlined),
                ),
                items: [
                  for (var i = 0; i < PrayerMethod.all.length; i++)
                    DropdownMenuItem(
                      value: i,
                      child: Text(PrayerMethod.all[i].label),
                    ),
                ],
                onChanged: (value) {
                  if (value == null || settings == null) return;
                  ref
                      .read(settingsRepositoryProvider)
                      .write(settings.copyWith(prayerMethodIndex: value));
                },
              ),
              const SizedBox(height: Space.s),
              Text(
                strings.t(L.hijriNote),
                style: theme.textTheme.bodySmall?.copyWith(
                  fontSize: 11,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
