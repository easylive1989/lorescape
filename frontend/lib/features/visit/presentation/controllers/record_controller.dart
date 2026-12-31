import 'dart:async';
import 'dart:io';

import 'package:context_app/core/utils/geo_utils.dart';
import 'package:context_app/features/explore/domain/models/place_location.dart';
import 'package:context_app/features/explore/domain/repositories/places_repository.dart';
import 'package:context_app/features/explore/domain/services/location_service.dart';
import 'package:context_app/features/explore/domain/use_cases/search_nearby_places_use_case.dart';
import 'package:context_app/features/explore/providers.dart';
import 'package:context_app/features/settings/domain/models/language.dart';
import 'package:context_app/features/settings/providers.dart';
import 'package:context_app/features/visit/domain/models/place_choice.dart';
import 'package:context_app/features/visit/domain/models/visit.dart';
import 'package:context_app/features/visit/domain/models/visit_photo.dart';
import 'package:context_app/features/visit/domain/services/photo_picker.dart';
import 'package:context_app/features/visit/domain/services/visit_photo_store.dart';
import 'package:context_app/features/visit/domain/use_cases/visit_recorder.dart';
import 'package:context_app/features/visit/providers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logging/logging.dart';
import 'package:uuid/uuid.dart';

@immutable
class RecordState {
  const RecordState({
    this.isLocating = true,
    this.position,
    this.place,
    this.photoCount = 0,
    this.lastPhoto,
  });

  final bool isLocating;
  final PlaceLocation? position;

  /// 目前認定的地點；還沒找到、也還沒取名時為 null。
  final PlaceChoice? place;
  final int photoCount;
  final File? lastPhoto;

  RecordState copyWith({
    bool? isLocating,
    PlaceLocation? position,
    PlaceChoice? place,
    int? photoCount,
    File? lastPhoto,
  }) => RecordState(
    isLocating: isLocating ?? this.isLocating,
    position: position ?? this.position,
    place: place ?? this.place,
    photoCount: photoCount ?? this.photoCount,
    lastPhoto: lastPhoto ?? this.lastPhoto,
  );
}

/// 「記下這裡」的一次操作，從打開相機到按完成。
///
/// 不等定位：地點還沒找到時一樣可以拍，找到後再補上去。離開相機頁之後，還
/// 沒做完的部分（補地點、挑照片）會繼續在背景做完。
class RecordController extends AutoDisposeNotifier<RecordState> {
  static final _log = Logger('RecordController');

  /// 找附近景點的範圍，以及近到可以直接當作「就在這裡」的距離（公尺）。
  static const double _searchRadius = 1000;
  static const double _hereRadius = 300;

  // 頁面關掉之後 ref 就不能用了，而背景的收尾還要用到這些，build 時先拿好。
  late VisitRecorder _recorder;
  late VisitPhotoStore _store;
  late PhotoAnalyzer _analyzer;
  late LocationService _locationService;
  late PlacesRepository _places;
  late Language _language;

  bool _alive = true;
  bool _pickedByUser = false;
  PlaceChoice? _place;
  PlaceLocation? _position;
  Future<Visit>? _visit;

  /// 還沒挑過的照片。挑過一次就不再動，使用者自己改的才不會被蓋掉。
  final List<VisitPhoto> _unpicked = [];

  @override
  RecordState build() {
    ref.onDispose(() => _alive = false);
    _recorder = ref.read(visitRecorderProvider);
    _store = ref.read(visitPhotoStoreProvider);
    _analyzer = ref.read(photoAnalyzerProvider);
    _locationService = ref.read(locationServiceProvider);
    _places = ref.read(placesRepositoryProvider);
    _language = ref.read(currentLanguageProvider);
    unawaited(_locate());
    return const RecordState();
  }

  Future<void> _locate() async {
    try {
      final position = await _locationService.getCurrentLocation();
      _position = position;
      _update((state) => state.copyWith(position: position));
      final places = sortPlacesByDistanceFrom(
        await _places.getNearbyPlaces(
          position,
          language: _language,
          radius: _searchRadius,
        ),
        position,
      );
      final nearest = places.firstOrNull;
      if (_pickedByUser) return;
      if (nearest != null &&
          distanceBetween(position, nearest.location) <= _hereRadius) {
        await _applyPlace(PlaceChoice.fromPlace(nearest));
      } else if (_visit != null) {
        // 附近沒有景點，至少把座標補上，旅程地圖才畫得出這一站。
        await _applyPlace(PlaceChoice(name: '', location: position));
      }
    } catch (e, stack) {
      // 沒有定位或沒有網路都不擋記錄，使用者可以自己取名，或之後再補。
      _log.info('Could not resolve the current place', e, stack);
    } finally {
      _update((state) => state.copyWith(isLocating: false));
    }
  }

  /// 使用者在「換地點」選的，之後定位的結果不會再蓋掉它。
  Future<void> choosePlace(PlaceChoice place) {
    _pickedByUser = true;
    return _applyPlace(place);
  }

  Future<void> _applyPlace(PlaceChoice place) async {
    _place = place;
    _update((state) => state.copyWith(place: place));
    final visit = _visit;
    if (visit != null) await _recorder.changePlace((await visit).id, place);
  }

  /// 確保這個地點已經記下，回傳那筆紀錄。
  Future<Visit> ensureRecorded() {
    final existing = _visit;
    if (existing != null) return existing;
    final place = _place ?? PlaceChoice(name: '', location: _position);
    final created = _recorder.record(
      place.location == null
          ? PlaceChoice(name: place.name, location: _position)
          : place,
    );
    // 沒存成功就放掉，下一次才會重試，而不是永遠拿到同一個錯誤。
    return _visit = created.then(
      (visit) async {
        // 存檔期間地點才找到的話，補上去。
        if (_place != null && _place != place) {
          return await _recorder.changePlace(visit.id, _place!) ?? visit;
        }
        return visit;
      },
      onError: (Object error, StackTrace stack) {
        _visit = null;
        Error.throwWithStackTrace(error, stack);
      },
    );
  }

  /// 收下剛拍的一張。
  Future<void> addPhoto(String capturedPath) async {
    final photo = VisitPhoto(id: const Uuid().v4(), takenAt: DateTime.now());
    await _store.import(photo.id, capturedPath);
    final visit = await ensureRecorded();
    await _recorder.edit(
      visit.id,
      (visit) => visit.copyWith(photos: [...visit.photos, photo]),
    );
    _unpicked.add(photo);
    final file = await _store.localFile(photo.id);
    _update(
      (state) =>
          state.copyWith(photoCount: state.photoCount + 1, lastPhoto: file),
    );
  }

  /// 離開相機時收尾：剛拍的照片先幫使用者挑過一輪。可以重複呼叫。
  Future<void> pickPhotos() async {
    final visit = _visit;
    final taken = [..._unpicked];
    _unpicked.clear();
    if (visit == null || taken.length < 2) return;
    final qualities = <String, PhotoQuality>{};
    for (final photo in taken) {
      final quality = await _analyzer.analyze(photo.id);
      if (quality != null) qualities[photo.id] = quality;
    }
    final kept = {
      for (final photo in const PhotoPicker().pick(taken, qualities))
        photo.id: photo.kept,
    };
    if (!kept.containsValue(false)) return;
    await _recorder.edit(
      (await visit).id,
      (visit) => visit.copyWith(
        photos: [
          for (final photo in visit.photos)
            photo.withKept(kept[photo.id] ?? photo.kept),
        ],
        photosReviewed: false,
      ),
    );
  }

  void _update(RecordState Function(RecordState state) change) {
    if (_alive) state = change(state);
  }
}

final recordControllerProvider =
    NotifierProvider.autoDispose<RecordController, RecordState>(
      RecordController.new,
    );

double distanceBetween(PlaceLocation a, PlaceLocation b) =>
    calculateHaversineDistance(
      fromLatitude: a.latitude,
      fromLongitude: a.longitude,
      toLatitude: b.latitude,
      toLongitude: b.longitude,
    );
