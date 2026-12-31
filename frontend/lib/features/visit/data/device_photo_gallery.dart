import 'dart:io';

import 'package:context_app/features/explore/domain/models/place_location.dart';
import 'package:context_app/features/visit/domain/services/photo_gallery.dart';
import 'package:exif/exif.dart';
import 'package:image_picker/image_picker.dart';
import 'package:logging/logging.dart';

/// 系統的照片選取器。拍攝時間與座標從檔案裡的 EXIF 讀。
class DevicePhotoGallery implements PhotoGallery {
  static final _log = Logger('DevicePhotoGallery');

  @override
  Future<List<GalleryPhoto>> pick() async {
    final files = await ImagePicker().pickMultiImage();
    return [for (final file in files) await _read(file.path)];
  }

  static Future<GalleryPhoto> _read(String path) async {
    try {
      final tags = await readExifFromFile(File(path), details: false);
      return GalleryPhoto(
        path: path,
        takenAt: parseExifTime(
          tags['EXIF DateTimeOriginal']?.printable ??
              tags['Image DateTime']?.printable,
        ),
        location: _location(tags),
      );
    } catch (e, stack) {
      // 讀不到的照片一樣可以加，只是要自己選地點。
      _log.info('Could not read photo details', e, stack);
      return GalleryPhoto(path: path);
    }
  }

  static PlaceLocation? _location(Map<String, IfdTag> tags) {
    double? axis(String name, String negativeRef) {
      final values = tags['GPS $name']?.values.toList() ?? const [];
      if (values.length < 3) return null;
      final parts = [for (final value in values) (value as Ratio).toDouble()];
      final degrees = parts[0] + parts[1] / 60 + parts[2] / 3600;
      if (!degrees.isFinite) return null;
      final isNegative =
          tags['GPS ${name}Ref']?.printable.trim() == negativeRef;
      return isNegative ? -degrees : degrees;
    }

    final latitude = axis('GPSLatitude', 'S');
    final longitude = axis('GPSLongitude', 'W');
    if (latitude == null || longitude == null) return null;
    // 有些相機定位失敗時會寫成 0, 0。
    if (latitude == 0 && longitude == 0) return null;
    return PlaceLocation(latitude: latitude, longitude: longitude);
  }
}

/// EXIF 的時間格式是 `2026:12:30 14:20:11`，不帶時區，指拍照當地的時間。
DateTime? parseExifTime(String? value) {
  final match = RegExp(
    r'^(\d{4}):(\d{2}):(\d{2}) (\d{2}):(\d{2}):(\d{2})',
  ).firstMatch(value ?? '');
  if (match == null) return null;
  final parts = [for (var i = 1; i <= 6; i++) int.parse(match[i]!)];
  // 沒設定過時間的相機會全部寫 0。
  if (parts[0] == 0 || parts[1] == 0 || parts[2] == 0) return null;
  return DateTime(parts[0], parts[1], parts[2], parts[3], parts[4], parts[5]);
}
