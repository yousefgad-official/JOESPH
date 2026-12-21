import 'dart:async';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:joesph/app/app.dart';
import 'package:joesph/app/providers.dart';
import 'package:joesph/core/location/device_location.dart';
import 'package:joesph/data/db/app_database.dart';
import 'package:joesph/data/repositories/drift_category_repository.dart';
import 'package:joesph/data/repositories/drift_settings_repository.dart';
import 'package:joesph/features/worship/adhkar_library.dart';
import 'package:joesph/domain/models/app_settings.dart';
import 'package:material_ui/material_ui.dart';

/// The device, answering with whatever this test sets, so every state the
/// screen can be in is driven through the real prayer tab.
class _ScriptedDevice implements LocationService {
  _ScriptedDevice(this.answer);

  LocationAttempt answer;
  int reads = 0;
  int appSettingsOpened = 0;
  int locationSettingsOpened = 0;

  @override
  Future<LocationAttempt> readOnce() async {
    reads += 1;
    return answer;
  }

  @override
  Future<void> openAppSettings() async => appSettingsOpened += 1;

  @override
  Future<void> openLocationSettings() async => locationSettingsOpened += 1;
}

/// A device that is asked and never answers: the dialog stays open, or the
/// app was put in the background while it was up. The screen has to leave the
/// reading state on its own instead of spinning for ever.
class _SilentDevice implements LocationService {
  int reads = 0;
  int appSettingsOpened = 0;

  @override
  Future<LocationAttempt> readOnce() {
    reads += 1;
    return Completer<LocationAttempt>().future;
  }

  @override
  Future<void> openAppSettings() async => appSettingsOpened += 1;

  @override
  Future<void> openLocationSettings() async {}
}

class _ScriptedNamer implements PlaceNamer {
  _ScriptedNamer(this.name);

  final String? name;

  @override
  Future<String?> cityNameFor(double latitude, double longitude) async => name;
}

const _mansouraFix = LocationFix(latitude: 31.0409, longitude: 31.3785);

void main() {
  late AppDatabase db;
  late DriftSettingsRepository settings;

  // The adhkar are an asset, and an asset load is real file IO a widget test
  // does not run. Read straight from the file the app ships, so the section
  // renders instead of holding a loading frame for ever.
  final chapters = AdhkarLibrary.parse(
    File(AdhkarLibrary.assetPath).readAsStringSync(),
  );

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await DriftCategoryRepository(db).ensureDefaults();
    settings = DriftSettingsRepository(db);
  });

  tearDown(() => db.close());

  Future<void> openPrayerTab(
    WidgetTester tester, {
    required LocationService device,
    String? cityName,
  }) async {
    tester.view.physicalSize = const Size(1100, 2600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 2));
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          splashDurationProvider.overrideWithValue(Duration.zero),
          locationServiceProvider.overrideWithValue(device),
          placeNamerProvider.overrideWithValue(_ScriptedNamer(cityName)),
          adhkarLibraryProvider.overrideWith((ref) => chapters),
        ],
        child: const JoesphApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('الأذكار والتسبيح').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('الصلاة').first);
    await tester.pumpAndSettle();
  }

  testWidgets('a granted position becomes the calculation reference', (
    tester,
  ) async {
    final device = _ScriptedDevice(const LocationFound(_mansouraFix));
    await openPrayerTab(tester, device: device, cityName: 'المنصورة');

    await tester.tap(find.text('استخدم موقعي'));
    await tester.pumpAndSettle();

    expect(device.reads, 1, reason: 'one press, one read');
    expect(
      find.textContaining('المواقيت والقبلة محسوبة من موقعك الحالي'),
      findsOneWidget,
    );
    // The Arabic screen writes the numbers in Arabic-Indic digits, like every
    // other number it draws.
    expect(find.textContaining('٣١.٠٤١°'), findsOneWidget);

    final stored = await settings.read();
    expect(stored.prayerLocationSource, PrayerLocationSource.device);
    expect(stored.prayerLatitude, closeTo(31.0409, 1e-9));
    expect(stored.prayerLongitude, closeTo(31.3785, 1e-9));
    expect(stored.prayerCity, 'المنصورة');
  });

  testWidgets('an unnamed position says the name is unknown and still counts', (
    tester,
  ) async {
    final device = _ScriptedDevice(const LocationFound(_mansouraFix));
    await openPrayerTab(tester, device: device);

    await tester.tap(find.text('استخدم موقعي'));
    await tester.pumpAndSettle();

    expect(find.textContaining('اسم المدينة مش معروف'), findsWidgets);

    final stored = await settings.read();
    expect(stored.prayerLocationSource, PrayerLocationSource.device);
    expect(stored.prayerCity, isEmpty);
    expect(stored.prayerLatitude, closeTo(31.0409, 1e-9));
  });

  testWidgets('a permanently refused permission offers the app settings', (
    tester,
  ) async {
    final device = _ScriptedDevice(
      const LocationRefused(LocationFailure.deniedForever),
    );
    await openPrayerTab(tester, device: device);

    await tester.tap(find.text('استخدم موقعي'));
    await tester.pumpAndSettle();

    expect(find.textContaining('إذن الموقع مقفول للتطبيق'), findsOneWidget);
    await tester.tap(find.text('افتح إعدادات التطبيق'));
    await tester.pumpAndSettle();
    expect(device.appSettingsOpened, 1);

    // The manual city is untouched: a refusal changes nothing.
    final stored = await settings.read();
    expect(stored.prayerLocationSource, PrayerLocationSource.manual);
    expect(stored.prayerCity, 'المنصورة');
  });

  testWidgets(
    'location switched off on the device offers the location settings',
    (tester) async {
      final device = _ScriptedDevice(
        const LocationRefused(LocationFailure.servicesDisabled),
      );
      await openPrayerTab(tester, device: device);

      await tester.tap(find.text('استخدم موقعي'));
      await tester.pumpAndSettle();

      expect(
        find.textContaining('خدمات الموقع مقفولة على الجهاز'),
        findsOneWidget,
      );
      await tester.tap(find.text('افتح إعدادات الموقع'));
      await tester.pumpAndSettle();
      expect(device.locationSettingsOpened, 1);
    },
  );

  testWidgets('a device that never answers stops saying it is reading', (
    tester,
  ) async {
    final device = _SilentDevice();
    await openPrayerTab(tester, device: device);

    await tester.tap(find.text('استخدم موقعي'));
    await tester.pump();
    expect(
      find.text('بيقرا موقعك...'),
      findsWidgets,
      reason: 'the press starts the read',
    );

    // The backstop the card puts on the whole read. Without it the card says
    // "reading" until the app is killed, which is worse than a line the user
    // can act on.
    await tester.pump(const Duration(seconds: 61));
    await tester.pump();

    expect(device.reads, 1, reason: 'one press, one read');
    expect(
      find.text('بيقرا موقعك...'),
      findsNothing,
      reason: 'a spinner with no end is not an answer',
    );
    expect(find.textContaining('مفيش رد على طلب الإذن'), findsOneWidget);
    await tester.tap(find.text('افتح إعدادات التطبيق'));
    await tester.pump();
    expect(device.appSettingsOpened, 1);

    // Nothing was recorded: silence is not a position.
    final stored = await settings.read();
    expect(stored.prayerLocationSource, PrayerLocationSource.manual);
    expect(stored.prayerCity, 'المنصورة');
  });

  testWidgets('a refused permission keeps the manual city and can be retried', (
    tester,
  ) async {
    final device = _ScriptedDevice(
      const LocationRefused(LocationFailure.denied),
    );
    await openPrayerTab(tester, device: device);

    await tester.tap(find.text('استخدم موقعي'));
    await tester.pumpAndSettle();

    expect(find.textContaining('الإذن مرفوض'), findsOneWidget);
    expect(find.text('افتح إعدادات التطبيق'), findsNothing);
    expect(find.text('افتح إعدادات الموقع'), findsNothing);

    final stored = await settings.read();
    expect(stored.prayerLocationSource, PrayerLocationSource.manual);

    // A plain refusal is not final: the same button asks again.
    await tester.tap(find.text('استخدم موقعي'));
    await tester.pumpAndSettle();
    expect(device.reads, 2);
  });

  testWidgets('a manual city picked after the device wins and is recorded', (
    tester,
  ) async {
    final device = _ScriptedDevice(const LocationFound(_mansouraFix));
    await openPrayerTab(tester, device: device, cityName: 'المنصورة');

    await tester.tap(find.text('استخدم موقعي'));
    await tester.pumpAndSettle();
    expect(
      (await settings.read()).prayerLocationSource,
      PrayerLocationSource.device,
    );

    // Pick Cairo from the list by hand.
    await tester.tap(find.byIcon(Icons.place_outlined));
    await tester.pumpAndSettle();
    await tester.tap(find.text('القاهرة').last);
    await tester.pumpAndSettle();

    final stored = await settings.read();
    expect(stored.prayerCity, 'القاهرة');
    expect(stored.prayerLocationSource, PrayerLocationSource.manual);
    expect(stored.prayerLatitude, closeTo(30.0444, 1e-9));
    expect(stored.prayerLongitude, closeTo(31.2357, 1e-9));
  });

  testWidgets('nothing is read from the device until the button is pressed', (
    tester,
  ) async {
    final device = _ScriptedDevice(const LocationFound(_mansouraFix));
    await openPrayerTab(tester, device: device, cityName: 'المنصورة');

    expect(device.reads, 0);
    expect(find.text('استخدم موقعي'), findsOneWidget);
  });
}
