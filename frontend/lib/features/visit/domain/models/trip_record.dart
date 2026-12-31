import 'package:context_app/core/utils/wall_clock.dart';
import 'package:context_app/features/journey/domain/models/journey_entry.dart';
import 'package:context_app/features/trip/domain/models/trip.dart';
import 'package:context_app/features/visit/domain/models/visit.dart';
import 'package:context_app/features/visit/domain/models/visit_photo.dart';
import 'package:context_app/features/visit/domain/services/active_trip.dart';

/// 時間軸上的一個停點。
sealed class RecordStop {
  const RecordStop();

  String get id;
  DateTime get time;
  String get name;
  (double, double)? get coordinates;
}

/// 使用者記下的地點，連同當天在那裡聽過的故事。
class VisitStop extends RecordStop {
  const VisitStop(this.visit, {this.stories = const []});

  final Visit visit;
  final List<JourneyEntry> stories;

  @override
  String get id => visit.id;

  @override
  DateTime get time => visit.visitedAt;

  @override
  String get name => visit.name;

  @override
  (double, double)? get coordinates {
    final location = visit.location;
    return location == null ? null : (location.latitude, location.longitude);
  }
}

/// 只聽了故事、沒有另外記下地點的停點（含改版前的舊紀錄）。
class StoryStop extends RecordStop {
  const StoryStop(this.entry);

  final JourneyEntry entry;

  @override
  String get id => entry.id;

  @override
  DateTime get time => wallClock(entry.createdAt);

  @override
  String get name => entry.place.name;

  @override
  (double, double)? get coordinates {
    final place = entry.place;
    final latitude = place.latitude;
    final longitude = place.longitude;
    return latitude == null || longitude == null ? null : (latitude, longitude);
  }
}

/// 同一天的停點。
class RecordDay {
  const RecordDay({required this.date, required this.stops});

  final DateTime date;
  final List<RecordStop> stops;
}

/// 一趟旅程與裡面的所有停點。[trip] 為 null 代表不屬於任何旅程的那些。
class TripRecord {
  const TripRecord({
    required this.trip,
    required this.stops,
    required this.isActive,
  });

  final Trip? trip;

  /// 依時間由早到晚。
  final List<RecordStop> stops;
  final bool isActive;

  List<VisitPhoto> get keptPhotos => [
    for (final stop in stops)
      if (stop is VisitStop) ...stop.visit.keptPhotos,
  ];

  List<JourneyEntry> get stories => [
    for (final stop in stops)
      ...switch (stop) {
        VisitStop(:final stories) => stories,
        StoryStop(:final entry) => [entry],
      },
  ];

  List<Visit> get visits => [
    for (final stop in stops)
      if (stop case VisitStop(:final visit)) visit,
  ];

  /// 還沒整理過的地點，由早到晚。
  List<Visit> get visitsToReview => [
    for (final visit in visits)
      if (visit.needsPhotoReview) visit,
  ];

  /// 使用者選的封面；沒選過、或那張已經不在時用最後留下的一張。
  VisitPhoto? get cover {
    final photos = keptPhotos;
    return photos
            .where((photo) => photo.id == trip?.coverPhotoId)
            .firstOrNull ??
        photos.lastOrNull;
  }

  /// 填的日期之外還有紀錄（補記、改過時間）時，以紀錄為準。
  DateTime? get startDate {
    final first = stops.firstOrNull?.time;
    final start = trip?.startDate;
    if (start == null) return first ?? trip?.createdAt;
    return first != null && first.isBefore(start) ? first : start;
  }

  DateTime? get endDate {
    final start = startDate;
    final last = stops.lastOrNull?.time ?? start;
    final end = trip?.endDate ?? last;
    if (end == null || last == null) return end;
    return end.isBefore(last) ? last : end;
  }

  DateTime get lastActivity =>
      stops.lastOrNull?.time ??
      trip?.createdAt ??
      DateTime.fromMillisecondsSinceEpoch(0);

  /// [day] 是這趟旅程的第幾天，從 1 開始。
  int dayNumber(DateTime day) {
    final start = startDate ?? day;
    // 用 UTC 日期相減，日光節約時間切換那天才不會少算一天。
    return DateTime.utc(
          day.year,
          day.month,
          day.day,
        ).difference(DateTime.utc(start.year, start.month, start.day)).inDays +
        1;
  }

  List<RecordDay> get days {
    final byDate = <DateTime, List<RecordStop>>{};
    for (final stop in stops) {
      final time = stop.time;
      byDate
          .putIfAbsent(DateTime(time.year, time.month, time.day), () => [])
          .add(stop);
    }
    return [
      for (final MapEntry(:key, :value) in byDate.entries)
        RecordDay(date: key, stops: value),
    ];
  }
}

/// 在某一筆紀錄的地點聽過的故事。
List<JourneyEntry> storiesOf(List<TripRecord> records, String visitId) => [
  for (final record in records)
    for (final stop in record.stops)
      if (stop case VisitStop(
        :final visit,
        :final stories,
      ) when visit.id == visitId)
        ...stories,
];

/// 把旅程、紀錄與故事組成首頁與旅程頁要的樣子，最近有動靜的在前。
List<TripRecord> buildTripRecords({
  required List<Trip> trips,
  required List<Visit> visits,
  required List<JourneyEntry> stories,
  required String? currentTripId,
  required DateTime now,
  DateTime? currentSince,
}) {
  final tripIds = {for (final trip in trips) trip.id};
  // 指向已經不存在的旅程時，當作不屬於任何旅程，才不會整筆看不到。
  String? tripIdOf(String? id) => tripIds.contains(id) ? id : null;

  final storiesByVisit = <String, List<JourneyEntry>>{};
  final loose = <JourneyEntry>[];
  for (final story in stories) {
    final visit = visits
        .where(
          (visit) =>
              visit.placeId == story.place.id &&
              tripIdOf(visit.tripId) == tripIdOf(story.tripId) &&
              _sameDay(visit.visitedAt, story.createdAt),
        )
        .firstOrNull;
    visit == null
        ? loose.add(story)
        : storiesByVisit.putIfAbsent(visit.id, () => []).add(story);
  }

  final stopsByTrip = <String?, List<RecordStop>>{};
  void add(String? tripId, RecordStop stop) =>
      stopsByTrip.putIfAbsent(tripIdOf(tripId), () => []).add(stop);
  for (final visit in visits) {
    add(
      visit.tripId,
      VisitStop(visit, stories: storiesByVisit[visit.id] ?? const []),
    );
  }
  for (final story in loose) {
    add(story.tripId, StoryStop(story));
  }
  for (final stops in stopsByTrip.values) {
    stops.sort((a, b) => a.time.compareTo(b.time));
  }

  final records = [
    for (final trip in trips)
      TripRecord(
        trip: trip,
        stops: stopsByTrip[trip.id] ?? const [],
        isActive:
            trip.id == currentTripId &&
            isTripActive(
              trip,
              (stopsByTrip[trip.id] ?? const []).map((stop) => stop.time),
              now,
              since: currentSince,
            ),
      ),
    if (stopsByTrip[null] case final stops?)
      TripRecord(trip: null, stops: stops, isActive: false),
  ];
  return records..sort((a, b) {
    if (a.isActive != b.isActive) return a.isActive ? -1 : 1;
    return b.lastActivity.compareTo(a.lastActivity);
  });
}

bool _sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;
