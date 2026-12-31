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
  DateTime get time => _wallClock(entry.createdAt);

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

  DateTime? get startDate =>
      trip?.startDate ?? stops.firstOrNull?.time ?? trip?.createdAt;

  DateTime? get endDate {
    final start = startDate;
    final end = trip?.endDate ?? stops.lastOrNull?.time ?? start;
    return start != null && end != null && end.isBefore(start) ? start : end;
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

/// 故事的時間上傳時沒帶時區，從雲端拿回來會是「數字對、但標成 UTC」。照數字
/// 當本地時間讀，跟紀錄排在一起才不會差八小時。
DateTime _wallClock(DateTime time) => time.isUtc
    ? DateTime(
        time.year,
        time.month,
        time.day,
        time.hour,
        time.minute,
        time.second,
      )
    : time;

bool _sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;
