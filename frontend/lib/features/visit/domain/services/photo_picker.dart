import 'package:context_app/features/visit/domain/models/visit_photo.dart';

/// 一張照片的畫質指標。
class PhotoQuality {
  const PhotoQuality({required this.sharpness, required this.hash});

  /// 清晰度，越大越銳利。只在同一批照片之間比較才有意義。
  final double sharpness;

  /// 64 位元的差異雜湊（dHash）；兩張越像，不同的位元越少。
  final int hash;
}

/// 自動挑照片：連拍的同一個畫面只留最清楚的一張，糊掉的不留。
///
/// 刻意保守——多留一張頂多再點一下，誤拿掉一張使用者卻可能不會發現。
class PhotoPicker {
  const PhotoPicker();

  /// 不同的位元在這個數字以內，視為同一個畫面。
  static const int _sameSceneDistance = 8;

  /// 只有前後相隔這麼近的才算連拍；隔久了再拍同一個東西多半是故意的。
  static const Duration _burstGap = Duration(seconds: 20);

  /// 清晰度低於中位數的這個比例就當作糊掉。
  static const double _blurRatio = 0.25;

  /// 回傳標好 `kept` 的照片，順序不變。[qualities] 裡沒有的（檔案讀不到）
  /// 一律保留。
  List<VisitPhoto> pick(
    List<VisitPhoto> photos,
    Map<String, PhotoQuality> qualities,
  ) {
    final measured = photos
        .where((photo) => qualities.containsKey(photo.id))
        .toList();
    if (measured.length < 2) return photos;

    final sharpnesses = [
      for (final photo in measured) qualities[photo.id]!.sharpness,
    ]..sort();
    final blurLimit = sharpnesses[sharpnesses.length ~/ 2] * _blurRatio;

    final dropped = <String>{};
    for (final burst in _bursts(measured, qualities)) {
      final best = burst.reduce(
        (a, b) =>
            qualities[b.id]!.sharpness > qualities[a.id]!.sharpness ? b : a,
      );
      for (final photo in burst) {
        if (photo.id != best.id || qualities[photo.id]!.sharpness < blurLimit) {
          dropped.add(photo.id);
        }
      }
    }
    return [
      for (final photo in photos) photo.withKept(!dropped.contains(photo.id)),
    ];
  }

  List<List<VisitPhoto>> _bursts(
    List<VisitPhoto> photos,
    Map<String, PhotoQuality> qualities,
  ) {
    final sorted = [...photos]..sort((a, b) => a.takenAt.compareTo(b.takenAt));
    final bursts = <List<VisitPhoto>>[];
    for (final photo in sorted) {
      final last = bursts.isEmpty ? null : bursts.last.last;
      final sameScene =
          last != null &&
          photo.takenAt.difference(last.takenAt) <= _burstGap &&
          _distance(qualities[last.id]!.hash, qualities[photo.id]!.hash) <=
              _sameSceneDistance;
      sameScene ? bursts.last.add(photo) : bursts.add([photo]);
    }
    return bursts;
  }

  static int _distance(int a, int b) {
    var diff = a ^ b;
    var count = 0;
    while (diff != 0) {
      diff &= diff - 1;
      count++;
    }
    return count;
  }
}

/// 量一張照片的畫質；讀不到檔案時回 null。
abstract class PhotoAnalyzer {
  Future<PhotoQuality?> analyze(String photoId);
}
