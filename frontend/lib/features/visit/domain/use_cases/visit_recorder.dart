import 'dart:async';

import 'package:context_app/core/utils/serial_queue.dart';
import 'package:context_app/features/trip/domain/models/trip.dart';
import 'package:context_app/features/trip/domain/repositories/trip_repository.dart';
import 'package:context_app/features/visit/domain/models/place_choice.dart';
import 'package:context_app/features/visit/domain/models/visit.dart';
import 'package:context_app/features/visit/domain/models/visit_photo.dart';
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
    SerialQueue? queue,
    this.storyTimes,
    this.photoRemote,
    this.onChanged,
    this.now = DateTime.now,
  }) : _queue = queue ?? SerialQueue();

  final VisitRepository visits;
  final TripRepository trips;
  final VisitPhotoStore photos;

  /// 可以備份時才有值；用來在刪除紀錄時一併刪掉雲端的照片。
  final VisitPhotoRemote? Function()? photoRemote;

  /// 使用者的當前旅程，以及什麼時候設的。
  final Future<({String id, DateTime? since})?> Function() currentTrip;
  final Future<void> Function(String? tripId) setCurrentTripId;
  final String Function() newId;

  /// 在某趟旅程裡聽故事的時間；聽故事也算還在旅途中。
  final Future<Iterable<DateTime>> Function(String tripId)? storyTimes;
  final void Function()? onChanged;
  final DateTime Function() now;

  /// 這段時間內又回到同一個景點，算同一次到訪。
  static const Duration _sameVisitWindow = Duration(hours: 3);

  final SerialQueue _queue;

  /// 記下一個地點，並自動歸到目前的旅程；沒有進行中的旅程就開一趟新的。
  Future<Visit> record(PlaceChoice place) => _enqueue(() async {
    final time = now();
    final all = await visits.getAll();
    var tripId = await _activeTripId(all, time);
    if (tripId == null) {
      // 事先開好、今天正好開始的旅程，或在另一台手機上記到一半的那趟。
      tripId = await _tripIdAt(all, time);
      if (tripId != null) await setCurrentTripId(tripId);
    }

    final placeId = place.placeId;
    final existing = _sameVisit(all, tripId, placeId, time);
    if (existing != null) return existing;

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

  /// 用以前拍的照片補記一個地點，歸到那段時間的旅程；沒有就開一趟新的。
  Future<Visit> recordPast(
    PlaceChoice place,
    DateTime time,
    List<VisitPhoto> photos,
  ) => _enqueue(() async {
    final all = await visits.getAll();
    final tripId = await _tripIdAt(all, time);
    final existing = _sameVisit(all, tripId, place.placeId, time);
    final draft =
        existing ??
        Visit(
          id: newId(),
          name: '',
          visitedAt: time,
          updatedAt: now(),
        ).withPlace(
          name: place.name,
          placeId: place.placeId,
          address: place.address,
          location: place.location,
        );
    final visit = draft
        .copyWith(photos: [...draft.photos, ...photos], photosReviewed: false)
        .withTripId(tripId ?? await _startTrip(draft));
    await visits.save(visit);
    return visit;
  });

  /// [time] 那時在哪一趟旅程裡；都不在時為 null。
  Future<String?> _tripIdAt(List<Visit> all, DateTime time) async {
    final activeId = await _activeTripId(all, now());
    // 進行中的那趟先看：兩趟的日期重疊時，多半是指現在這趟。
    final candidates = [...await trips.getAll()]
      ..sort((a, b) => a.id == activeId ? -1 : (b.id == activeId ? 1 : 0));
    for (final trip in candidates) {
      final times = [
        for (final visit in all)
          if (visit.tripId == trip.id) visit.visitedAt,
      ]..sort();
      final first = trip.startDate ?? times.firstOrNull;
      final last = times.lastOrNull ?? trip.startDate;
      if (first == null || last == null) continue;
      final end = trip.endDate;
      final isBeforeEnd = end == null
          ? time.difference(last) < kTripIdleLimit
          : time.isBefore(DateTime(end.year, end.month, end.day + 1));
      final startDay = DateTime(first.year, first.month, first.day);
      if (!time.isBefore(startDay) && isBeforeEnd) return trip.id;
    }
    return null;
  }

  Visit? _sameVisit(
    List<Visit> all,
    String? tripId,
    String? placeId,
    DateTime time,
  ) {
    if (tripId == null || placeId == null) return null;
    for (final visit in all) {
      if (visit.tripId == tripId &&
          visit.placeId == placeId &&
          time.difference(visit.visitedAt).abs() < _sameVisitWindow) {
        return visit;
      }
    }
    return null;
  }

  Future<Visit?> _mergeInto(Visit visit, PlaceChoice place) async {
    final others = [
      for (final other in await visits.getAll())
        if (other.id != visit.id) other,
    ];
    final target = _sameVisit(
      others,
      visit.tripId,
      place.placeId,
      visit.visitedAt,
    );
    if (target == null) return null;
    final merged = target.copyWith(
      photos: [...target.photos, ...visit.photos],
      note: [
        target.note,
        visit.note,
      ].where((note) => note.isNotEmpty).join('\n'),
    );
    await visits.save(merged);
    await visits.delete(visit.id);
    return merged;
  }

  /// 現在還在進行的旅程；沒有時為 null。
  Future<String?> activeTripId() =>
      _queue.run(() async => _activeTripId(await visits.getAll(), now()));

  /// 紀錄還在不在；排在前面還沒做完的刪除會先算進去。
  Future<bool> exists(String id) =>
      _queue.run(() async => await visits.getById(id) != null);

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

  /// 換地點。回傳換好的紀錄；紀錄已經不在時回 null。
  ///
  /// [mergeSameVisit]：剛拍照時地點還沒找到，先記了一筆沒名字的；找到後發現
  /// 就是剛才記過的那個地點，就把照片併過去，回傳原本那一筆。
  Future<Visit?> changePlace(
    String id,
    PlaceChoice place, {
    bool mergeSameVisit = false,
  }) => _enqueue(() async {
    final visit = await visits.getById(id);
    if (visit == null) return null;
    if (mergeSameVisit) {
      final merged = await _mergeInto(visit, place);
      if (merged != null) return merged;
    }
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
    // 併過地點的紀錄若被另一台手機傳回來，兩筆會指到同一批照片；還有人用的
    // 檔案不能刪。
    final shared = {
      for (final other in await visits.getAll())
        for (final photo in other.photos) photo.id,
    };
    final unused = visit.photos.where((photo) => !shared.contains(photo.id));
    for (final photo in unused) {
      await photos.delete(photo.id);
    }
    final remotePaths = [for (final photo in unused) ?photo.remotePath];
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
    return trip != null &&
            isTripActive(
              trip,
              [
                for (final visit in all)
                  if (visit.tripId == trip.id) visit.visitedAt,
                ...?await storyTimes?.call(trip.id),
              ],
              time,
              since: current.since,
            )
        ? trip.id
        : null;
  }

  Future<String> _startTrip(Visit first) async {
    final time = first.visitedAt;
    final trip = Trip(
      id: newId(),
      name: _autoTripName(first),
      startDate: DateTime(time.year, time.month, time.day),
      createdAt: now(),
      updatedAt: now(),
    );
    await trips.save(trip);
    // 補記很久以前的旅程時，不能把它當成現在這趟。
    final isRecent = now().difference(time) < kTripIdleLimit;
    final hasCurrent =
        await _activeTripId(await visits.getAll(), now()) != null;
    if (isRecent && !hasCurrent) await setCurrentTripId(trip.id);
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

  Future<T> _enqueue<T>(Future<T> Function() action) async {
    final value = await _queue.run(action);
    onChanged?.call();
    return value;
  }
}
