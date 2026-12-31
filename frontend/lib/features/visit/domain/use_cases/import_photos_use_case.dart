import 'package:context_app/features/visit/domain/models/place_choice.dart';
import 'package:context_app/features/visit/domain/models/visit.dart';
import 'package:context_app/features/visit/domain/models/visit_photo.dart';
import 'package:context_app/features/visit/domain/services/photo_gallery.dart';
import 'package:context_app/features/visit/domain/services/visit_photo_store.dart';
import 'package:context_app/features/visit/domain/use_cases/cull_photos_use_case.dart';
import 'package:context_app/features/visit/domain/use_cases/visit_recorder.dart';

/// 把相簿裡的照片加進紀錄。
class ImportPhotosUseCase {
  const ImportPhotosUseCase({
    required this.recorder,
    required this.store,
    required this.cull,
    required this.newId,
  });

  final VisitRecorder recorder;
  final VisitPhotoStore store;
  final CullPhotosUseCase cull;
  final String Function() newId;

  /// 當時沒記到的地點，用照片補記一筆。
  Future<Visit> addPlace(PhotoGroup group, PlaceChoice place) async {
    final photos = await _import(group.photos);
    final visit = await recorder.recordPast(
      place,
      group.time ?? recorder.now(),
      photos,
    );
    await cull(visit.id, photos);
    return visit;
  }

  /// 加到已經記下的地點。
  Future<void> addToVisit(String visitId, List<GalleryPhoto> gallery) async {
    final photos = await _import(gallery);
    final visit = await recorder.edit(
      visitId,
      (visit) => visit.copyWith(photos: [...visit.photos, ...photos]),
    );
    if (visit != null) await cull(visitId, photos);
  }

  Future<List<VisitPhoto>> _import(List<GalleryPhoto> gallery) async {
    final photos = <VisitPhoto>[];
    for (final photo in gallery) {
      final id = newId();
      await store.import(id, photo.path);
      photos.add(VisitPhoto(id: id, takenAt: photo.takenAt ?? recorder.now()));
    }
    return photos;
  }
}
