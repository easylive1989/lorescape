import 'package:context_app/features/explore/domain/models/place_location.dart';
import 'package:context_app/features/visit/domain/models/trip_record.dart';
import 'package:context_app/features/visit/domain/models/visit.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/test_data.dart';
import '../../../helpers/visit_test_data.dart';

void main() {
  final now = DateTime(2024, 5, 3, 12);

  test('given a record with a note, photos and coordinates, when saved and '
      'read back, then nothing is lost and times are stored in UTC', () {
    final visit = buildVisit(
      placeId: 'wiki:1',
      note: 'hi',
      location: const PlaceLocation(latitude: 24.5, longitude: 120.5),
      photos: [buildPhoto('a', kept: false, remotePath: 'u/a.jpg')],
      photosReviewed: true,
    );
    expect(Visit.fromJson(visit.toJson()), visit);
    expect(visit.toJson()['visited_at'], endsWith('Z'));
  });

  test('given trips, records and stories, when building, then stories heard '
      'at a recorded place are folded into it and the rest stand alone', () {
    final records = buildTripRecords(
      trips: [buildTrip(id: 't', createdAt: DateTime(2024, 5, 1))],
      visits: [
        buildVisit(
          id: 'late',
          tripId: 't',
          visitedAt: DateTime(2024, 5, 2, 15),
        ),
        buildVisit(
          id: 'temple',
          tripId: 't',
          placeId: 'wiki:1',
          visitedAt: DateTime(2024, 5, 1, 9),
        ),
      ],
      stories: [
        buildJourneyEntry(
          id: 'heard-there',
          tripId: 't',
          place: buildPlace(id: 'wiki:1'),
          createdAt: DateTime(2024, 5, 1, 9, 30),
        ),
        buildJourneyEntry(
          id: 'alone',
          tripId: 't',
          place: buildPlace(id: 'wiki:2'),
          createdAt: DateTime(2024, 5, 2, 10),
        ),
      ],
      currentTripId: 't',
      now: now,
    );

    final record = records.single;
    expect(record.isActive, isTrue);
    expect(record.stops.map((stop) => stop.id), ['temple', 'alone', 'late']);
    expect((record.stops.first as VisitStop).stories.single.id, 'heard-there');
    expect(record.days.map((day) => record.dayNumber(day.date)), [1, 2]);
  });

  test('given entries whose trip is gone, when building, '
      'then they appear as uncategorized instead of vanishing', () {
    final records = buildTripRecords(
      trips: const [],
      visits: [buildVisit(tripId: 'deleted')],
      stories: const [],
      currentTripId: 'deleted',
      now: now,
    );
    expect(records.single.trip, isNull);
    expect(records.single.stops, hasLength(1));
  });

  test('given several trips, when building, '
      'then the one in progress comes first, then the most recent', () {
    final records = buildTripRecords(
      trips: [
        buildTrip(id: 'old', createdAt: DateTime(2024, 1)),
        buildTrip(id: 'recent', createdAt: DateTime(2024, 5, 3)),
        buildTrip(id: 'current', createdAt: DateTime(2024, 5, 2)),
      ],
      visits: const [],
      stories: const [],
      currentTripId: 'current',
      now: now,
    );
    expect(records.map((record) => record.trip!.id), [
      'current',
      'recent',
      'old',
    ]);
  });

  test('given a story came back from the cloud with its local time marked as '
      'UTC, when building, then it keeps the hour it was heard at', () {
    final records = buildTripRecords(
      trips: [buildTrip(id: 't', createdAt: DateTime(2024, 5, 1))],
      visits: const [],
      stories: [
        buildJourneyEntry(tripId: 't', createdAt: DateTime.utc(2024, 5, 1, 23)),
      ],
      currentTripId: null,
      now: now,
    );
    expect(records.single.stops.single.time, DateTime(2024, 5, 1, 23));
  });
}
