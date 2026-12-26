import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/data/db/app_database.dart';
import 'package:joesph/data/repositories/drift_media_repository.dart';
import 'package:joesph/domain/models/media_item.dart';

void main() {
  late AppDatabase db;
  late DriftMediaRepository repository;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repository = DriftMediaRepository(db);
  });

  tearDown(() => db.close());

  test('adding the same path twice keeps one row', () async {
    final first = await repository.add(
      path: '/music/a.mp3',
      title: 'a.mp3',
      kind: MediaKind.audio,
    );
    final second = await repository.add(
      path: '/music/a.mp3',
      title: 'a.mp3',
      kind: MediaKind.audio,
    );

    expect(second.id, first.id);
    expect(await repository.watch().first, hasLength(1));
  });

  test('a resume position and the speed survive for the next session',
      () async {
    final item = await repository.add(
      path: '/music/long.mp3',
      title: 'long.mp3',
      kind: MediaKind.audio,
    );

    await repository.saveProgress(
      item.id,
      positionMs: 42000,
      durationMs: 120000,
      played: true,
    );
    await repository.setSpeed(item.id, 1500);

    final stored = (await repository.watch().first).single;
    expect(stored.positionMs, 42000);
    expect(stored.durationMs, 120000);
    expect(stored.speedPermille, 1500);
    expect(stored.playedCount, 1);
    expect(stored.lastPlayedAt, isNotNull);
    expect(stored.progress, closeTo(0.35, 0.001));
  });

  test('the favourites filter shows only starred items', () async {
    final one = await repository.add(
      path: '/music/one.mp3',
      title: 'one.mp3',
      kind: MediaKind.audio,
    );
    await repository.add(
      path: '/video/two.mp4',
      title: 'two.mp4',
      kind: MediaKind.video,
    );

    await repository.toggleFavourite(one.id);

    expect(await repository.watch(favouritesOnly: true).first, hasLength(1));
    expect((await repository.watch(favouritesOnly: true).first).single.id, one.id);
  });

  test('removing an item drops it from the library', () async {
    final item = await repository.add(
      path: '/music/gone.mp3',
      title: 'gone.mp3',
      kind: MediaKind.audio,
    );
    await repository.remove(item.id);
    expect(await repository.watch().first, isEmpty);
  });
}
