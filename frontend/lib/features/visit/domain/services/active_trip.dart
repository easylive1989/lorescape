import 'package:context_app/features/trip/domain/models/trip.dart';
import 'package:context_app/features/visit/domain/models/visit.dart';

/// 隔這麼久沒有新紀錄，就當作上一趟已經結束。
const Duration kTripIdleLimit = Duration(days: 3);

/// 現在是不是還在 [trip] 這趟旅程裡。
///
/// 使用者填了結束日期就照日期；沒填則看最後一次記錄（一筆都沒有時看旅程建
/// 立的時間）距離現在多久。
///
/// [since] 是使用者把它設為「現在這趟」的時間。舊旅程被重新打開時，之前的
/// 結束日期與閒置時間都不算數，從那一刻重新起算。
bool isTripActive(
  Trip trip,
  Iterable<Visit> visits,
  DateTime now, {
  DateTime? since,
}) {
  final end = trip.endDate;
  if (end != null) {
    final endOfTrip = DateTime(end.year, end.month, end.day + 1);
    if (now.isBefore(endOfTrip)) return true;
    if (since == null || since.isBefore(endOfTrip)) return false;
  }
  var last = trip.createdAt;
  if (since != null && since.isAfter(last)) last = since;
  for (final visit in visits) {
    if (visit.tripId == trip.id && visit.visitedAt.isAfter(last)) {
      last = visit.visitedAt;
    }
  }
  return now.difference(last) < kTripIdleLimit;
}
