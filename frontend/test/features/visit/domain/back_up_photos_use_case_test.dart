import 'package:context_app/features/visit/domain/models/visit_photo.dart';
import 'package:context_app/features/visit/domain/use_cases/back_up_photos_use_case.dart';
import 'package:context_app/features/visit/domain/use_cases/visit_recorder.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../fakes/fake_visit_photo_store.dart';
import '../../../fakes/in_memory_trip_repository.dart';
import '../../../fakes/in_memory_visit_repository.dart';
import '../../../helpers/visit_test_data.dart';

void main() {
  late InMemoryVisitRepository visits;
  late FakeVisitPhotoStore store;
  late FakeVisitPhotoRemote remote;
  late FakeVisitPhotoRemote? connected;
  late BackUpPhotosUseCase backUp;

  setUp(() {
    visits = InMemoryVisitRepository();
    store = FakeVisitPhotoStore();
    connected = remote = FakeVisitPhotoRemote();
    backUp = BackUpPhotosUseCase(
      visits: visits,
      store: store,
      remote: () => connected,
      recorder: VisitRecorder(
        visits: visits,
        trips: InMemoryTripRepository(),
        photos: store,
        currentTrip: () async => null,
        setCurrentTripId: (_) async {},
        newId: () => 'x',
      ),
    );
  });

  Future<List<VisitPhoto>> photosOf(String id) async =>
      (await visits.getById(id))!.photos;

  test('given kept and dropped photos, when backing up, '
      'then only the kept ones are uploaded', () async {
    store.ids.addAll(['a', 'b']);
    await visits.save(
      buildVisit(
        id: 'v',
        photos: [buildPhoto('a'), buildPhoto('b', kept: false)],
      ),
    );

    await backUp();

    expect(remote.paths, {'user/a.jpg'});
    expect((await photosOf('v')).map((photo) => photo.remotePath), [
      'user/a.jpg',
      null,
    ]);
  });

  test('given a backed-up photo was dropped later, when backing up, '
      'then its backup stays in case it is wanted again', () async {
    remote.paths.add('a.jpg');
    await visits.save(
      buildVisit(
        id: 'v',
        photos: [buildPhoto('a', kept: false, remotePath: 'a.jpg')],
      ),
    );

    await backUp();

    expect(remote.paths, {'a.jpg'});
  });

  test('given one photo file is broken, when backing up, '
      'then the others are still uploaded', () async {
    store.ids.addAll(['broken', 'fine']);
    store.broken.add('broken');
    await visits.save(
      buildVisit(id: 'v', photos: [buildPhoto('broken'), buildPhoto('fine')]),
    );

    await backUp();

    expect(remote.paths, {'user/fine.jpg'});
  });

  test('given one photo is always refused, when backing up, '
      'then the others are still uploaded', () async {
    store.ids.addAll(['refused', 'fine']);
    remote.refused.add('refused');
    await visits.save(
      buildVisit(id: 'v', photos: [buildPhoto('refused'), buildPhoto('fine')]),
    );

    await backUp();

    expect(remote.paths, {'user/fine.jpg'});
  });

  test('given the account changes during a backup, when the next photo is up, '
      'then it is not uploaded with the old account', () async {
    store.ids.addAll(['a', 'b']);
    await visits.save(
      buildVisit(id: 'v', photos: [buildPhoto('a'), buildPhoto('b')]),
    );
    final next = FakeVisitPhotoRemote();
    remote.onUpload = () => connected = next;

    await backUp();

    expect(remote.paths, {'user/a.jpg'});
    expect(next.paths, isEmpty);
  });

  test('given a photo is backed up, when its path is recorded, '
      'then a note edited later on another phone still wins', () async {
    store.ids.add('a');
    final before = buildVisit(id: 'v', photos: [buildPhoto('a')]);
    await visits.save(before);

    await backUp();

    final after = (await visits.getById('v'))!;
    expect(after.updatedAt.isAfter(before.updatedAt), isTrue);
    expect(
      after.updatedAt.difference(before.updatedAt),
      lessThan(const Duration(seconds: 1)),
    );
  });

  test('given an upload fails, when backing up again later, '
      'then the photo is still picked up', () async {
    store.ids.add('a');
    await visits.save(buildVisit(id: 'v', photos: [buildPhoto('a')]));

    remote.uploadError = StateError('offline');
    await backUp();
    expect((await photosOf('v')).single.remotePath, isNull);

    remote.uploadError = null;
    await backUp();
    expect((await photosOf('v')).single.remotePath, 'user/a.jpg');
  });

  test('given the user is not signed in, when backing up, '
      'then nothing is uploaded', () async {
    connected = null;
    store.ids.add('a');
    await visits.save(buildVisit(id: 'v', photos: [buildPhoto('a')]));

    await backUp();

    expect(remote.paths, isEmpty);
  });
}
