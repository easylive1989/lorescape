import 'package:context_app/features/visit/domain/models/visit.dart';

/// 晚上提醒使用者看今天拍的照片。同時間最多只有一則。
abstract class PhotoReminder {
  /// 請使用者允許通知；回傳有沒有允許。
  Future<bool> requestPermission();

  /// 排在 [at] 提醒，蓋掉原本排的。
  Future<void> schedule(
    DateTime at, {
    required String title,
    required String body,
  });

  Future<void> cancel();

  /// 使用者點了提醒，包括因此把 App 打開的那一次。
  Stream<void> get onOpened;
}

/// 幾點提醒。
const int _reminderHour = 21;

/// 今天要不要提醒：有拍了還沒看過的照片，而且還沒到時間。不用就回傳 null。
DateTime? nextPhotoReminder(Iterable<Visit> visits, {required DateTime now}) {
  final at = DateTime(now.year, now.month, now.day, _reminderHour);
  if (!now.isBefore(at)) return null;
  final hasPhotos = visits.any((visit) {
    final time = visit.visitedAt;
    return visit.needsPhotoReview &&
        time.year == now.year &&
        time.month == now.month &&
        time.day == now.day;
  });
  return hasPhotos ? at : null;
}
