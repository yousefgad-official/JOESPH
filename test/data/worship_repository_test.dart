import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/data/db/app_database.dart';
import 'package:joesph/data/repositories/drift_worship_repository.dart';

void main() {
  late AppDatabase db;
  late DriftWorshipRepository repository;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repository = DriftWorshipRepository(db);
  });

  tearDown(() => db.close());

  final today = DateTime(2026, 12, 17, 9);

  test('counting a dhikr adds up for the day and starts fresh the next day',
      () async {
    await repository.incrementDhikr('m-asbahna', today);
    await repository.incrementDhikr('m-asbahna', today);

    final day = await repository.watchDay(today).first;
    expect(day['m-asbahna'], 2);

    final tomorrow = await repository
        .watchDay(today.add(const Duration(days: 1)))
        .first;
    expect(tomorrow['m-asbahna'], isNull);

    final stillToday = await repository.watchDay(today).first;
    expect(stillToday['m-asbahna'], 2);
  });

  test('resetting the day clears only that day', () async {
    await repository.incrementDhikr('m-asbahna', today);
    await repository.incrementDhikr(
      'm-asbahna',
      today.add(const Duration(days: 1)),
    );

    await repository.resetDay(today);

    expect((await repository.watchDay(today).first), isEmpty);
    expect(
      (await repository.watchDay(today.add(const Duration(days: 1))).first)[
          'm-asbahna'],
      1,
    );
  });

  test('a favourite toggles on and off', () async {
    await repository.toggleFavourite('s-bismika');
    expect(await repository.watchFavourites().first, {'s-bismika'});

    await repository.toggleFavourite('s-bismika');
    expect(await repository.watchFavourites().first, isEmpty);
  });

  test('the counter keeps a lifetime total and closes a session at the target',
      () async {
    await repository.setTarget(3);
    await repository.incrementTasbeeh();
    await repository.incrementTasbeeh();
    var state = await repository.watchTasbeeh().first;
    expect(state.count, 2);
    expect(state.target, 3);
    expect(state.isComplete, isFalse);

    await repository.incrementTasbeeh();
    state = await repository.watchTasbeeh().first;
    expect(state.count, 0);
    expect(state.lifetime, 3);

    final sessions = await repository.watchSessions().first;
    expect(sessions, hasLength(1));
    expect(sessions.single.target, 3);
    expect(sessions.single.count, 3);
  });

  test('changing the target restarts the round but not the lifetime total',
      () async {
    await repository.setTarget(100);
    await repository.incrementTasbeeh();
    await repository.setTarget(33);

    final state = await repository.watchTasbeeh().first;
    expect(state.target, 33);
    expect(state.count, 0);
    expect(state.lifetime, 1);
  });
}
