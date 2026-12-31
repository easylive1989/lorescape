import 'dart:io';

import 'package:context_app/features/sync/data/hive_visit_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';

import '../../../helpers/visit_test_data.dart';

void main() {
  late HiveVisitRepository repo;
  String? currentUserId;
  var cleared = 0;

  setUp(() {
    Hive.init(Directory.systemTemp.createTempSync().path);
    currentUserId = null;
    cleared = 0;
    repo = HiveVisitRepository(
      currentUserId: () => currentUserId,
      onCleared: () async => cleared++,
    );
  });

  tearDown(Hive.deleteFromDisk);

  test('given a saved record, when read back, '
      'then it is unchanged and newest come first', () async {
    final older = buildVisit(id: 'a', photos: [buildPhoto('p')], note: 'hi');
    final newer = buildVisit(id: 'b', visitedAt: DateTime(2024, 2));
    await repo.save(older);
    await repo.save(newer);

    expect(await repo.getAll(), [newer, older]);
    expect(await repo.getById('a'), older);
  });

  test('given a record of another account, when reading, '
      'then it is hidden', () async {
    currentUserId = 'user-a';
    await repo.save(buildVisit());
    currentUserId = 'user-b';

    expect(await repo.getAll(), isEmpty);
    expect(await repo.getById('visit-1'), isNull);
  });

  test('given records made before signing in, when claimed, '
      'then they belong to that account', () async {
    await repo.save(buildVisit());

    expect(await repo.claimUnowned('user-a'), 1);
    currentUserId = 'user-b';
    expect(await repo.getAll(), isEmpty);
  });

  test('given one unreadable row, when reading, '
      'then the others still load', () async {
    await repo.save(buildVisit());
    await (await Hive.openBox<dynamic>('visits')).put('broken', '{oops');

    expect(await repo.getAll(), hasLength(1));
  });

  test('given local data is cleared, when done, '
      'then photo files are cleared as well', () async {
    await repo.save(buildVisit());
    await repo.clearAll();

    expect(await repo.getAll(), isEmpty);
    expect(cleared, 1);
  });
}
