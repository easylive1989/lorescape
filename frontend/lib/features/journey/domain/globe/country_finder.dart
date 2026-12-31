import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// 由座標找出在哪一個國家，不需要連網。
///
/// 資料由 `tool/build_countries.py` 從 Natural Earth 50m 產生。國界簡化過，
/// 海邊的點可能剛好落在界外，所以也接受 [_shoreDistance] 以內最近的那一國。
class CountryFinder {
  const CountryFinder(this._rings);

  /// 國碼對應的外環；每條環是 `[lng, lat, lng, lat, ...]`。
  final Map<String, List<List<double>>> _rings;

  static const String assetPath = 'assets/geo/countries_50m.json';

  /// 約 20 公里（度）。
  static const double _shoreDistance = 0.2;

  static CountryFinder parse(String source) {
    final json = jsonDecode(source) as Map<String, dynamic>;
    return CountryFinder({
      for (final MapEntry(:key, :value) in json.entries)
        key: [
          for (final ring in value as List)
            [for (final number in ring as List) (number as num).toDouble()],
        ],
    });
  }

  /// 解析放在背景 isolate，避免擋住第一幀。
  static Future<CountryFinder> load(AssetBundle bundle) async =>
      compute(parse, await bundle.loadString(assetPath));

  /// 國碼；在公海上、離哪一國都遠時回 null。
  String? find(double latitude, double longitude) {
    final inside = <String, double>{};
    String? nearest;
    var nearestDistance = _shoreDistance * _shoreDistance;
    for (final MapEntry(key: code, value: rings) in _rings.entries) {
      for (final ring in rings) {
        if (_contains(ring, longitude, latitude)) {
          inside[code] = _extent(ring);
        } else {
          final distance = _squaredDistance(ring, longitude, latitude);
          if (distance < nearestDistance) {
            nearestDistance = distance;
            nearest = code;
          }
        }
      }
    }
    if (inside.isEmpty) return nearest;
    // 賴索托這種國中國的位置同時也在外面那一國的外環裡，取小的那個。
    return inside.entries.reduce((a, b) => a.value <= b.value ? a : b).key;
  }

  static bool _contains(List<double> ring, double x, double y) {
    var isInside = false;
    var j = ring.length - 2;
    for (var i = 0; i < ring.length; j = i, i += 2) {
      final yi = ring[i + 1];
      final yj = ring[j + 1];
      if ((yi > y) != (yj > y) &&
          x < (ring[j] - ring[i]) * (y - yi) / (yj - yi) + ring[i]) {
        isInside = !isInside;
      }
    }
    return isInside;
  }

  static double _squaredDistance(List<double> ring, double x, double y) {
    var best = double.infinity;
    for (var i = 0; i + 3 < ring.length; i += 2) {
      final dx = ring[i + 2] - ring[i];
      final dy = ring[i + 3] - ring[i + 1];
      final length = dx * dx + dy * dy;
      final t = length == 0
          ? 0.0
          : (((x - ring[i]) * dx + (y - ring[i + 1]) * dy) / length).clamp(
              0.0,
              1.0,
            );
      final gapX = x - ring[i] - t * dx;
      final gapY = y - ring[i + 1] - t * dy;
      final distance = gapX * gapX + gapY * gapY;
      if (distance < best) best = distance;
    }
    return best;
  }

  /// 外接矩形的面積，用來比誰比較小。
  static double _extent(List<double> ring) {
    var minX = ring[0], maxX = ring[0], minY = ring[1], maxY = ring[1];
    for (var i = 0; i < ring.length; i += 2) {
      if (ring[i] < minX) minX = ring[i];
      if (ring[i] > maxX) maxX = ring[i];
      if (ring[i + 1] < minY) minY = ring[i + 1];
      if (ring[i + 1] > maxY) maxY = ring[i + 1];
    }
    return (maxX - minX) * (maxY - minY);
  }
}
