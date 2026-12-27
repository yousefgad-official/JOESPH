import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/data/db/app_database.dart';
import 'package:joesph/data/repositories/drift_worship_repository.dart';
import 'package:joesph/domain/models/custom_dhikr.dart';

void main() {
  test('a dhikr added to the tasbeeh counts to its target once', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final worship = DriftWorshipRepository(db);

    final counter = await worship.addCounter(
      dhikrId: 'd1',
      body: 'سبحان الله وبحمده',
      target: 3,
    );
    // Adding the same words twice does not make a second counter.
    await worship.addCounter(
      dhikrId: 'd1',
      body: 'سبحان الله وبحمده',
      target: 3,
    );
    expect((await worship.watchCounters().first).length, 1);

    await worship.countOn(counter.id);
    await worship.countOn(counter.id);
    var now = (await worship.watchCounters().first).single;
    expect(now.count, 2);

    await worship.countOn(counter.id);
    now = (await worship.watchCounters().first).single;
    expect(now.count, 0, reason: 'reaching the target closes the round');
    final sessions = await worship.watchSessions().first;
    expect(sessions.single.count, 3);
  });

  test('an adhkar the user added can be edited and removed', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final worship = DriftWorshipRepository(db);
    final dhikr = CustomDhikr(
      id: 'c1',
      body: 'لا حول ولا قوة إلا بالله',
      source: 'رواه البخاري',
      target: 100,
      createdAt: DateTime(2026, 12, 27),
    );
    await worship.saveCustomDhikr(dhikr);
    expect(
      (await worship.watchCustomDhikr().first).single.source,
      'رواه البخاري',
    );

    await worship.saveCustomDhikr(
      CustomDhikr(
        id: 'c1',
        body: dhikr.body,
        source: 'رواه مسلم',
        createdAt: dhikr.createdAt,
      ),
    );
    expect(
      (await worship.watchCustomDhikr().first).single.source,
      'رواه مسلم',
    );

    await worship.deleteCustomDhikr('c1');
    expect(await worship.watchCustomDhikr().first, isEmpty);
  });
}
