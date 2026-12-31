import 'package:context_app/core/utils/geo_utils.dart';
import 'package:context_app/features/explore/domain/models/place_location.dart';
import 'package:equatable/equatable.dart';

/// 從手機相簿選出來的一張。
class GalleryPhoto extends Equatable {
  const GalleryPhoto({required this.path, this.takenAt, this.location});

  /// 選取時系統複製給 App 的暫存檔，不是相簿裡的原檔。
  final String path;

  /// 照片裡沒寫（截圖、別人傳來的）時為 null。
  final DateTime? takenAt;

  /// 照片裡沒有座標時為 null。Android 的選取器一律會把座標拿掉。
  final PlaceLocation? location;

  @override
  List<Object?> get props => [path, takenAt, location];
}

/// 手機相簿。
abstract class PhotoGallery {
  /// 讓使用者選照片；取消時回空的清單。
  Future<List<GalleryPhoto>> pick();
}

/// 同一段時間、同一個地方拍的照片。
class PhotoGroup extends Equatable {
  const PhotoGroup(this.photos);

  final List<GalleryPhoto> photos;

  DateTime? get time => photos.first.takenAt;

  /// 這一組的座標；整組都沒有時為 null。
  PlaceLocation? get location =>
      photos.map((photo) => photo.location).nonNulls.firstOrNull;

  @override
  List<Object?> get props => [photos];
}

/// 隔這麼久才拍下一張，就當作到了另一個地方。
const Duration _groupGap = Duration(hours: 2);

/// 離這一組的起點這麼遠（公尺），就當作到了另一個地方。
const double _groupRadius = 300;

/// 照拍攝的時間與座標分組，由早到晚；沒有時間的照片放最後自成一組。
List<PhotoGroup> groupByPlace(List<GalleryPhoto> photos) {
  final timed = [
    for (final photo in photos)
      if (photo.takenAt != null) photo,
  ]..sort((a, b) => a.takenAt!.compareTo(b.takenAt!));
  final untimed = [
    for (final photo in photos)
      if (photo.takenAt == null) photo,
  ];
  final groups = <List<GalleryPhoto>>[];
  for (final photo in timed) {
    final last = groups.lastOrNull;
    last != null && _belongs(photo, last)
        ? last.add(photo)
        : groups.add([photo]);
  }
  if (untimed.isNotEmpty) groups.add(untimed);
  return [for (final group in groups) PhotoGroup(group)];
}

bool _belongs(GalleryPhoto photo, List<GalleryPhoto> group) {
  if (photo.takenAt!.difference(group.last.takenAt!) > _groupGap) return false;
  final here = photo.location;
  final there = PhotoGroup(group).location;
  if (here == null || there == null) return true;
  return calculateHaversineDistance(
        fromLatitude: here.latitude,
        fromLongitude: here.longitude,
        toLatitude: there.latitude,
        toLongitude: there.longitude,
      ) <=
      _groupRadius;
}
