import 'package:context_app/features/visit/domain/models/visit_photo.dart';
import 'package:context_app/features/visit/domain/services/photo_picker.dart';
import 'package:context_app/features/visit/domain/use_cases/visit_recorder.dart';

/// 剛加進紀錄的照片，先幫使用者挑過一輪。
class CullPhotosUseCase {
  const CullPhotosUseCase({required this.recorder, required this.analyzer});

  final VisitRecorder recorder;
  final PhotoAnalyzer analyzer;

  /// 只在 [photos]（這一批）之間互相比較，之前留下的不動。
  Future<void> call(String visitId, List<VisitPhoto> photos) async {
    if (photos.length < 2) return;
    final qualities = <String, PhotoQuality>{};
    for (final photo in photos) {
      final quality = await analyzer.analyze(photo.id);
      if (quality != null) qualities[photo.id] = quality;
    }
    final kept = {
      for (final photo in const PhotoPicker().pick(photos, qualities))
        photo.id: photo.kept,
    };
    if (!kept.containsValue(false)) return;
    await recorder.edit(
      visitId,
      (visit) => visit.copyWith(
        photos: [
          for (final photo in visit.photos)
            // 只拿掉，不點回來：挑的這幾秒裡使用者可能已經自己拿掉了。
            photo.withKept(photo.kept && (kept[photo.id] ?? true)),
        ],
        photosReviewed: false,
      ),
    );
  }
}
