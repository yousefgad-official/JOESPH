import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/core/lock/pin_lock.dart';
import 'package:joesph/data/db/app_database.dart';
import 'package:joesph/data/repositories/drift_note_repository.dart';
import 'package:joesph/domain/models/note.dart';

void main() {
  test(
    'a locked note keeps its hash and only the right PIN opens it',
    () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final repository = DriftNoteRepository(db);
      final lock = PinLock.create('4821');
      await repository.save(
        Note(
          id: 'n1',
          title: 'سر',
          body: 'نص',
          lockHash: lock.hash,
          lockSalt: lock.salt,
          createdAt: DateTime(2026, 12, 27),
          updatedAt: DateTime(2026, 12, 27),
        ),
      );

      final stored = (await repository.watch().first).single;
      expect(stored.isLocked, isTrue);
      expect(stored.body, 'نص');
      final check = PinLock(hash: stored.lockHash!, salt: stored.lockSalt!);
      expect(check.matches('4821'), isTrue);
      expect(check.matches('1111'), isFalse);
    },
  );
}
