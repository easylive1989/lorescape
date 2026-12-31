import 'package:context_app/features/explore/domain/models/place_location.dart';
import 'package:context_app/features/visit/domain/models/place_choice.dart';
import 'package:context_app/features/visit/domain/use_cases/visit_recorder.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../fakes/fake_visit_photo_store.dart';
import '../../../fakes/in_memory_trip_repository.dart';
import '../../../fakes/in_memory_visit_repository.dart';
import '../../../helpers/test_data.dart';
import '../../../helpers/visit_test_data.dart';

const _temple = PlaceChoice(
  name: 'Temple',
  placeId: 'wiki:1',
  location: PlaceLocation(latitude: 24, longitude: 120),
);

class _Setup {
  final visits = InMemoryVisitRepository();
  final trips = InMemoryTripRepository();
  final photos = FakeVisitPhotoStore();
  final remote = FakeVisitPhotoRemote();
  ({String id, DateTime? since})? current;
  DateTime now = DateTime(2024, 5, 1, 10);
  List<DateTime> stories = const [];
  int _ids = 0;

  late final recorder = VisitRecorder(
    visits: visits,
    trips: trips,
    photos: photos,
    photoRemote: () => remote,
    currentTrip: () async => current,
    setCurrentTripId: (id) async =>
        current = id == null ? null : (id: id, since: now),
    newId: () => 'id-${++_ids}',
    now: () => now,
    storyTimes: (_) async => stories,
  );
}

void main() {
  test('given no trip in progress, when a place is recorded, '
      'then a trip named after it is started and becomes current', () async {
    final s = _Setup();

    final visit = await s.recorder.record(_temple);

    final trip = (await s.trips.getAll()).single;
    expect(trip.name, '5/1 Temple');
    expect(visit.tripId, trip.id);
    expect(s.current?.id, trip.id);
  });

  test('given a trip in progress, when another place is recorded the next '
      'day, then it joins the same trip', () async {
    final s = _Setup();
    final first = await s.recorder.record(_temple);

    s.now = DateTime(2024, 5, 2, 9);
    final second = await s.recorder.record(const PlaceChoice(name: 'Cafe'));

    expect(second.tripId, first.tripId);
    expect(await s.trips.getAll(), hasLength(1));
  });

  test('given the last record is over three days old, when a place is '
      'recorded, then a new trip is started', () async {
    final s = _Setup();
    final first = await s.recorder.record(_temple);

    s.now = DateTime(2024, 5, 5);
    final second = await s.recorder.record(_temple);

    expect(second.tripId, isNot(first.tripId));
  });

  test('given an old ended trip was set as current again, when a place is '
      'recorded, then it joins that trip', () async {
    final s = _Setup();
    await s.trips.save(
      buildTrip(
        id: 'old',
        createdAt: DateTime(2023),
        endDate: DateTime(2023, 1, 5),
      ),
    );
    s.current = (id: 'old', since: s.now);

    expect((await s.recorder.record(_temple)).tripId, 'old');
  });

  test('given the same place within three hours, when recorded again, '
      'then the existing record is reused', () async {
    final s = _Setup();
    final first = await s.recorder.record(_temple);

    s.now = s.now.add(const Duration(hours: 1));
    expect((await s.recorder.record(_temple)).id, first.id);

    s.now = s.now.add(const Duration(hours: 3));
    expect((await s.recorder.record(_temple)).id, isNot(first.id));
  });

  test('given an auto-named trip, when its place is corrected, '
      'then the trip name follows; a user-given name does not', () async {
    final s = _Setup();
    final visit = await s.recorder.record(const PlaceChoice(name: ''));
    expect((await s.trips.getAll()).single.name, '5/1');

    await s.recorder.changePlace(visit.id, _temple);
    final trip = (await s.trips.getAll()).single;
    expect(trip.name, '5/1 Temple');

    await s.trips.save(trip.copyWith(name: 'My trip'));
    await s.recorder.changePlace(visit.id, const PlaceChoice(name: 'Cafe'));
    expect((await s.trips.getAll()).single.name, 'My trip');
  });

  test('given two edits at the same time, when both finish, '
      'then neither overwrites the other', () async {
    final s = _Setup();
    await s.visits.save(buildVisit(id: 'v'));

    await Future.wait([
      s.recorder.edit('v', (visit) => visit.copyWith(note: 'hello')),
      s.recorder.edit(
        'v',
        (visit) => visit.copyWith(photos: [...visit.photos, buildPhoto('a')]),
      ),
      s.recorder.edit(
        'v',
        (visit) => visit.copyWith(photos: [...visit.photos, buildPhoto('b')]),
      ),
    ]);

    final visit = (await s.visits.getById('v'))!;
    expect(visit.note, 'hello');
    expect(visit.photos.map((photo) => photo.id), ['a', 'b']);
  });

  test('given a failed write, when the next one runs, '
      'then the queue keeps going', () async {
    final s = _Setup();
    s.visits.saveError = StateError('disk full');
    await expectLater(s.recorder.record(_temple), throwsStateError);

    s.visits.saveError = null;
    await s.recorder.record(_temple);
    expect(await s.visits.getAll(), hasLength(1));
  });

  test('given a record with backed-up photos, when it is deleted, '
      'then local files and backups go too', () async {
    final s = _Setup();
    s.photos.ids.add('a');
    s.remote.paths.add('user/a.jpg');
    await s.visits.save(
      buildVisit(
        id: 'v',
        photos: [buildPhoto('a', remotePath: 'user/a.jpg')],
      ),
    );

    await s.recorder.delete('v');

    expect(await s.visits.getAll(), isEmpty);
    expect(s.photos.ids, isEmpty);
    expect(s.remote.paths, isEmpty);
  });

  test('given photos were filed before the place was known, when it turns out '
      'to be a place recorded earlier, then they join that record', () async {
    final s = _Setup();
    final first = await s.recorder.record(_temple);
    await s.recorder.edit(
      first.id,
      (visit) => visit.copyWith(photos: [buildPhoto('a')], note: 'First'),
    );
    s.now = s.now.add(const Duration(hours: 1));
    final unnamed = await s.recorder.record(const PlaceChoice(name: ''));
    await s.recorder.edit(
      unnamed.id,
      (visit) => visit.copyWith(photos: [buildPhoto('b')]),
    );

    final merged = await s.recorder.changePlace(
      unnamed.id,
      _temple,
      mergeSameVisit: true,
    );

    expect(merged?.id, first.id);
    final visit = (await s.visits.getAll()).single;
    expect(visit.photos.map((photo) => photo.id), ['a', 'b']);
    expect(visit.note, 'First');
  });

  test('given a story was heard yesterday, when the last record is older than '
      'that, then the trip is still in progress', () async {
    final s = _Setup();
    final visit = await s.recorder.record(_temple);

    s.now = DateTime(2024, 5, 5);
    expect(await s.recorder.activeTripId(), isNull);

    s.stories = [DateTime(2024, 5, 4)];
    expect(await s.recorder.activeTripId(), visit.tripId);
  });

  test('given two records share a photo, when one is deleted, '
      'then the photo file stays for the other', () async {
    final s = _Setup();
    s.photos.ids.addAll(['shared', 'own']);
    await s.visits.save(
      buildVisit(id: 'a', photos: [buildPhoto('shared'), buildPhoto('own')]),
    );
    await s.visits.save(buildVisit(id: 'b', photos: [buildPhoto('shared')]));

    await s.recorder.delete('a');

    expect(s.photos.ids, {'shared'});
  });
}
