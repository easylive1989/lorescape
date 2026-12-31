import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _kCurrentTripIdKey = 'current_trip_id';
const _kCurrentTripSinceKey = 'current_trip_since';

/// 管理使用者設定的「當前旅程」id，並持久化到 SharedPreferences。
///
/// 狀態為 `null` 代表目前沒有進行中的旅程，新建立的條目會進到「未分類」。
class CurrentTripIdNotifier extends Notifier<String?> {
  /// 從 SharedPreferences 讀完為止。剛開 App 就要用到當前旅程的地方得先等
  /// 它，否則會誤以為沒有進行中的旅程。
  late Future<void> loaded;

  /// 什麼時候把這趟設為當前旅程；沒有當前旅程或舊版存的資料沒有這個時間時
  /// 為 null。
  DateTime? since;

  bool _changed = false;

  @override
  String? build() {
    loaded = _loadFromPrefs();
    return null;
  }

  /// 將當前旅程設為 [tripId]。傳 `null` 代表結束當前旅程。
  Future<void> setCurrentTripId(String? tripId) async {
    _changed = true;
    since = tripId == null ? null : DateTime.now();
    state = tripId;
    final prefs = await SharedPreferences.getInstance();
    if (tripId == null) {
      await prefs.remove(_kCurrentTripIdKey);
      await prefs.remove(_kCurrentTripSinceKey);
    } else {
      await prefs.setString(_kCurrentTripIdKey, tripId);
      await prefs.setInt(_kCurrentTripSinceKey, since!.millisecondsSinceEpoch);
    }
  }

  /// 清除當前旅程（等同 `setCurrentTripId(null)`）。
  Future<void> clear() => setCurrentTripId(null);

  Future<void> _loadFromPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_kCurrentTripIdKey);
    // 讀取期間使用者已經換過旅程的話，不要用舊的蓋回去。
    if (!_changed && saved != null && saved.isNotEmpty) {
      final millis = prefs.getInt(_kCurrentTripSinceKey);
      since = millis == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(millis);
      state = saved;
    }
  }
}
