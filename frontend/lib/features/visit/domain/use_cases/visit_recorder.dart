import 'dart:async';

import 'package:context_app/features/trip/domain/models/trip.dart';
import 'package:context_app/features/trip/domain/repositories/trip_repository.dart';
import 'package:context_app/features/visit/domain/models/place_choice.dart';
import 'package:context_app/features/visit/domain/models/visit.dart';
import 'package:context_app/features/visit/domain/repositories/visit_repository.dart';
import 'package:context_app/features/visit/domain/services/active_trip.dart';
import 'package:context_app/features/visit/domain/services/visit_photo_store.dart';

/// 新增與修改紀錄的唯一入口。
///
/// 所有寫入都排隊執行，而且修改一律「讀最新的一份、改、寫回」：拍照、寫心
/// 得、背景備份會同時動到同一筆，各自拿著舊的一份寫回去就會互相蓋掉。
class VisitRecorder {
  VisitRecorder({
    required this.visits,
    required this.trips,
    required this.photos,
    required this.currentTrip,
    required this.setCurrentTripId,
    required this.newId,
    this.photoRemote,
    this.onChanged,
    this.now = DateTime.now,
  });

  final VisitRepository visits;
  final TripRepository trips;
  final VisitPhotoStore photos;

  /// 可以備份時才有值；用來在刪除紀錄時一併刪掉雲端的照片。
  final VisitPhotoRemote? Function()? photoRemote;

  /// 使用者的當前旅程，以及什麼時候設的。
  final Future<({String id, DateTime? since})?> Function() currentTrip;
  final Future<void> Function(String? tripId) setCurrentTripId;
  final String Function() newId;
  final void Function()? onChanged;
  final DateTime Function() now;

  /// 這段時間內又回到同一個景點，算同一次到訪。
  static const Duration _sameVisitWindow = Duration(hours: 3);

  Future<void> _tail = Future.value();

  /// 記下一個地點，並自動歸到目前的旅程；沒有進行中的旅程就開一趟新的。
  Future<Visit> record(PlaceChoice place) => _enqueue(() async {
    final time = now();
    final all = await visits.getAll();
    final tripId = await _activeTripId(all, time);

    final placeId = place.placeId;
    if (tripId != null && placeId != null) {
      for (final visit in all) {
        if (visit.tripId == tripId &&
            visit.placeId == placeId &&
            time.difference(visit.visitedAt) < _sameVisitWindow) {
          return visit;
        }
      }
    }

    final draft = Visit(id: newId(), name: '', visitedAt: time, updatedAt: time)
        .withPlace(
          name: place.name,
          placeId: placeId,
          address: place.address,
          location: place.location,
        );
    final visit = draft.withTripId(tripId ?? await _startTrip(draft));
    await visits.save(visit);
    return visit;
  });

  /// 修改一筆紀錄。紀錄已經不在時回 null。
  Future<Visit?> edit(String id, Visit Function(Visit visit) change) =>
      _enqueue(() async {
        final visit = await visits.getById(id);
        if (visit == null) return null;
        final changed = change(visit);
        if (changed == visit) return visit;
        await visits.save(changed);
        return changed;
      });

  Future<Visit?> changePlace(String id, PlaceChoice place) =>
      _enqueue(() async {
        final visit = await visits.getById(id);
        if (visit == null) return null;
        final changed = visit.withPlace(
          name: place.name,
          placeId: place.placeId,
          address: place.address,
          // 自己取名時沒有新座標，留著原本定位到的那個。
          location: place.location ?? visit.location,
        );
        await visits.save(changed);
        await _followTripName(visit, changed);
        return changed;
      });

  Future<void> delete(String id) => _enqueue(() async {
    final visit = await visits.getById(id);
    if (visit == null) return;
    await visits.delete(id);
    for (final photo in visit.photos) {
      await photos.delete(photo.id);
    }
    final remotePaths = [for (final photo in visit.photos) ?photo.remotePath];
    final remote = photoRemote?.call();
    if (remote != null && remotePaths.isNotEmpty) {
      // 刪不掉雲端的檔案（多半是離線）不影響使用者看到的結果。
      unawaited(remote.delete(remotePaths).catchError((Object _) {}));
    }
  });

  /// 刪掉旅程時用：把裡面的地點移出來，紀錄本身留著。
  Future<void> detachFromTrip(String tripId) => _enqueue(() async {
    for (final visit in await visits.getAll()) {
      if (visit.tripId == tripId) await visits.save(visit.withTripId(null));
    }
  });

  Future<String?> _activeTripId(List<Visit> all, DateTime time) async {
    final current = await currentTrip();
    if (current == null) return null;
    final trip = await trips.getById(current.id);
    return trip != null && isTripActive(trip, all, time, since: current.since)
        ? trip.id
        : null;
  }

  Future<String> _startTrip(Visit first) async {
    final time = now();
    final trip = Trip(
      id: newId(),
      name: _autoTripName(first),
      startDate: DateTime(time.year, time.month, time.day),
      createdAt: time,
      updatedAt: time,
    );
    await trips.save(trip);
    await setCurrentTripId(trip.id);
    return trip.id;
  }

  /// 旅程名稱還是自動取的那個時，跟著地點一起改。
  Future<void> _followTripName(Visit before, Visit after) async {
    final tripId = before.tripId;
    if (tripId == null) return;
    final trip = await trips.getById(tripId);
    if (trip == null || trip.name != _autoTripName(before)) return;
    await trips.save(trip.copyWith(name: _autoTripName(after)));
  }

  static String _autoTripName(Visit visit) {
    final date = '${visit.visitedAt.month}/${visit.visitedAt.day}';
    return visit.name.isEmpty ? date : '$date ${visit.name}';
  }

  Future<T> _enqueue<T>(Future<T> Function() action) {
    final result = _tail.then((_) => action());
    _tail = result.then((_) {}, onError: (_) {});
    return result.then((value) {
      onChanged?.call();
      return value;
    });
  }
}
