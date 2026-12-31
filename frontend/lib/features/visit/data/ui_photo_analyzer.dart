import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:context_app/features/visit/domain/services/photo_picker.dart';
import 'package:context_app/features/visit/domain/services/visit_photo_store.dart';
import 'package:logging/logging.dart';

/// 用縮小過的灰階圖量清晰度與畫面雜湊，全程在手機上，不上傳。
class UiPhotoAnalyzer implements PhotoAnalyzer {
  UiPhotoAnalyzer(this._store);

  static final _log = Logger('UiPhotoAnalyzer');
  static const int _width = 384;
  static const int _hashColumns = 9;
  static const int _hashRows = 8;

  final VisitPhotoStore _store;

  @override
  Future<PhotoQuality?> analyze(String photoId) async {
    try {
      final file = await _store.localFile(photoId);
      if (file == null) return null;
      final codec = await ui.instantiateImageCodec(
        await file.readAsBytes(),
        targetWidth: _width,
      );
      final image = (await codec.getNextFrame()).image;
      codec.dispose();
      final data = await image.toByteData();
      final (width, height) = (image.width, image.height);
      image.dispose();
      if (data == null) return null;
      final gray = _toGray(data.buffer.asUint8List(), width * height);
      return PhotoQuality(
        sharpness: _sharpness(gray, width, height),
        hash: _differenceHash(gray, width, height),
      );
    } catch (e, stack) {
      _log.warning('Failed to analyze photo $photoId', e, stack);
      return null;
    }
  }

  static Float32List _toGray(Uint8List rgba, int length) {
    final gray = Float32List(length);
    for (var i = 0, p = 0; i < length; i++, p += 4) {
      gray[i] = 0.299 * rgba[p] + 0.587 * rgba[p + 1] + 0.114 * rgba[p + 2];
    }
    return gray;
  }

  /// Laplacian 的變異數：邊緣越銳利數值越大。
  static double _sharpness(Float32List gray, int width, int height) {
    var sum = 0.0;
    var squared = 0.0;
    var count = 0;
    for (var y = 1; y < height - 1; y++) {
      for (var x = 1; x < width - 1; x++) {
        final i = y * width + x;
        final value =
            4 * gray[i] -
            gray[i - 1] -
            gray[i + 1] -
            gray[i - width] -
            gray[i + width];
        sum += value;
        squared += value * value;
        count++;
      }
    }
    if (count == 0) return 0;
    final mean = sum / count;
    return squared / count - mean * mean;
  }

  /// dHash：縮成 9×8 格，每格跟右邊那格比亮暗，得到 64 個位元。
  static int _differenceHash(Float32List gray, int width, int height) {
    double cell(int column, int row) {
      final left = column * width ~/ _hashColumns;
      final right = (column + 1) * width ~/ _hashColumns;
      final top = row * height ~/ _hashRows;
      final bottom = (row + 1) * height ~/ _hashRows;
      var sum = 0.0;
      for (var y = top; y < bottom; y++) {
        for (var x = left; x < right; x++) {
          sum += gray[y * width + x];
        }
      }
      return sum / ((right - left) * (bottom - top));
    }

    var hash = 0;
    for (var row = 0; row < _hashRows; row++) {
      for (var column = 0; column < _hashColumns - 1; column++) {
        hash <<= 1;
        if (cell(column, row) > cell(column + 1, row)) hash |= 1;
      }
    }
    return hash;
  }
}
