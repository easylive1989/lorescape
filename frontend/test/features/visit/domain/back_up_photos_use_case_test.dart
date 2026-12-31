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
      'then its backup is removed unless it is the only copy', () async {
    store.ids.add('here');
    remote.paths.addAll(['here.jpg', 'elsewhere.jpg']);
    await visits.save(
      buildVisit(
        id: 'v',
        photos: [
          buildPhoto('here', kept: false, remotePath: 'here.jpg'),
          buildPhoto('elsewhere', kept: false, remotePath: 'elsewhere.jpg'),
        ],
      ),
    );

    await backUp();

    expect(remote.paths, {'elsewhere.jpg'});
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
