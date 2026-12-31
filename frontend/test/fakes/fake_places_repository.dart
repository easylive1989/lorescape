import 'package:context_app/features/explore/domain/models/place.dart';
import 'package:context_app/features/explore/domain/models/place_location.dart';
import 'package:context_app/features/explore/domain/repositories/places_repository.dart';
import 'package:context_app/features/settings/domain/models/language.dart';

/// Fake [PlacesRepository] that returns seeded results.
class FakePlacesRepository implements PlacesRepository {
  List<Place> nearbyPlaces;
  List<Place> searchResults;

  /// Number of [getNearbyPlaces] invocations — useful for asserting refresh.
  int nearbyCallCount = 0;

  /// 最後一次 [getNearbyPlaces] 收到的中心與半徑。探索頁改成以地圖可視範圍
  /// 搜尋後，這兩個值就是「搜對地方、搜對範圍」的唯一觀察點。
  PlaceLocation? lastNearbyCenter;
  double? lastNearbyRadius;

  /// Number of [searchPlaces] invocations and the last query received.
  int searchCallCount = 0;
  String? lastSearchQuery;

  /// 測試可預先設定的建議清單。
  List<String> suggestions = const [];

  /// `suggestPlaceNames` 被呼叫過幾次，用來驗證 debounce。
  int suggestCallCount = 0;

  /// `suggestPlaceNames` 最後一次被呼叫時收到的語言，用來驗證呼叫端傳的
  /// 是哪一套語言判定。
  Language? lastSuggestLanguage;

  /// 模擬網路延遲。預設零；要在測試裡觀察「載入中」的畫面時設成非零值，
  /// 記得在斷言後把延遲 pump 完，否則 tear-down 會抱怨 Timer 未結束。
  Duration delay = Duration.zero;

  FakePlacesRepository({
    this.nearbyPlaces = const [],
    this.searchResults = const [],
    this.nearbyError,
  });

  /// 設了之後 [getNearbyPlaces] 會拋出它。
  final Object? nearbyError;

  @override
  Future<List<Place>> getNearbyPlaces(
    PlaceLocation location, {
    required Language language,
    required double radius,
  }) async {
    nearbyCallCount += 1;
    if (nearbyError case final error?) throw error;
    lastNearbyCenter = location;
    lastNearbyRadius = radius;
    if (delay != Duration.zero) await Future<void>.delayed(delay);
    return nearbyPlaces;
  }

  @override
  Future<List<Place>> searchPlaces(
    String query, {
    required Language language,
  }) async {
    searchCallCount += 1;
    lastSearchQuery = query;
    if (delay != Duration.zero) await Future<void>.delayed(delay);
    return searchResults;
  }

  @override
  Future<Place?> getPlaceById(
    String placeId, {
    required Language language,
  }) async {
    for (final place in [...nearbyPlaces, ...searchResults]) {
      if (place.id == placeId) return place;
    }
    return null;
  }

  @override
  Future<List<String>> suggestPlaceNames(
    String query, {
    required Language language,
  }) async {
    suggestCallCount++;
    lastSuggestLanguage = language;
    return suggestions;
  }
}
