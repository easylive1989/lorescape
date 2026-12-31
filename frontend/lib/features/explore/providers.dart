import 'dart:convert';

import 'package:context_app/features/explore/domain/use_cases/search_nearby_places_use_case.dart';
import 'package:context_app/features/explore/data/services/geolocator_service.dart';
import 'package:context_app/features/explore/data/services/wikidata_landmark_query_service.dart';
import 'package:context_app/features/explore/data/services/wikipedia_places_service.dart';
import 'package:context_app/features/explore/data/services/hive_places_cache_service.dart';
import 'package:context_app/features/explore/data/services/map_tile_cache_service.dart';
import 'package:flutter/foundation.dart' show Brightness;
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:context_app/features/explore/domain/repositories/places_repository.dart';
import 'package:context_app/features/explore/domain/services/location_service.dart';
import 'package:context_app/features/explore/data/repositories/places_repository_impl.dart';
import 'package:context_app/features/explore/data/repositories/caching_places_repository.dart';
import 'package:context_app/features/explore/domain/models/place.dart';
import 'package:context_app/features/explore/domain/models/place_location.dart';
import 'package:context_app/features/settings/domain/models/language.dart';
import 'package:context_app/features/settings/providers.dart';
import 'package:vector_map_tiles/vector_map_tiles.dart';
import 'package:vector_tile_renderer/vector_tile_renderer.dart'
    show ThemeReader;

// Feature 公開介面：providers.dart 得 re-export 精選元件供他 feature 使用。
export 'presentation/widgets/lorescape_map.dart';

// Infrastructure Providers
final locationServiceProvider = Provider<LocationService>((ref) {
  return GeolocatorService();
});

final wikipediaPlacesServiceProvider = Provider<WikipediaPlacesService>((ref) {
  return WikipediaPlacesService();
});

final wikidataLandmarkQueryServiceProvider =
    Provider<WikidataLandmarkQueryService>((ref) {
      return WikidataLandmarkQueryService();
    });

final placesRepositoryProvider = Provider<PlacesRepository>((ref) {
  final service = ref.watch(wikipediaPlacesServiceProvider);
  final landmarkService = ref.watch(wikidataLandmarkQueryServiceProvider);
  final cacheService = ref.watch(placesCacheServiceProvider);
  final apiRepository = PlacesRepositoryImpl(
    service,
    landmarkService: landmarkService,
  );
  return CachingPlacesRepository(apiRepository, cacheService);
});

final placesCacheServiceProvider = Provider<HivePlacesCacheService>((ref) {
  return HivePlacesCacheService();
});

// Map Providers

/// OpenFreeMap 的上游 style JSON。**不要改成硬編 tile URL**——tile 路徑帶著
/// 每週重建的日期段（例如 `/planet/20260621_080001_pt/{z}/{x}/{y}.pbf`），
/// 必須由 style/TileJSON 在執行期解析。選型與授權義務見
/// `docs/adr/0005-map-tile-provider.md`。
const String kMapStyleUrl = 'https://tiles.openfreemap.org/styles/positron';

/// 重新上色成我們色票的本地樣式（淺色、深色各一份），由
/// `tool/build_map_style.py` 從上游 positron 產生。
String lorescapeStyleAsset(Brightness brightness) =>
    'assets/map/lorescape_style_${brightness.name}.json';

final mapTileCacheServiceProvider = Provider<MapTileCacheService>((ref) {
  return const MapTileCacheService();
});

/// 目前樣式的版本（內容雜湊，兩份樣式共用，由 `tool/build_map_style.py` 寫入
/// `metadata.version`）。用來隔離 tile 快取目錄，見 [mapCacheFolderProvider]。
final mapStyleVersionProvider = FutureProvider<String>((ref) async {
  ref.keepAlive();
  final json =
      jsonDecode(
            await rootBundle.loadString(lorescapeStyleAsset(Brightness.light)),
          )
          as Map<String, dynamic>;
  return (json['metadata'] as Map<String, dynamic>?)?['version'] as String? ??
      'unknown';
});

/// 讀取並快取地圖樣式。
///
/// 兩邊各司其職：**配色**來自本地 asset（我們控制，才能對上設計稿），
/// **tile 來源與 sprites** 仍交給上游 `StyleReader` 解析——那段包含每週變動的
/// tile 路徑，寫死會在下次重建時壞掉。
///
/// 讀取會打數個網路請求，故以 provider 快取、全 App 只讀一次。
final mapStyleProvider = FutureProvider.family<Style, Brightness>((
  ref,
  brightness,
) async {
  ref.keepAlive();
  final upstream = await StyleReader(uri: kMapStyleUrl).read();
  final localJson =
      jsonDecode(await rootBundle.loadString(lorescapeStyleAsset(brightness)))
          as Map<String, dynamic>;
  final theme = ThemeReader().read(localJson);
  // 只保留本地樣式真的會用到的 source。上游 positron 還帶著一個 Natural Earth
  // 的 raster source（`ne2_shaded`），我們的樣式沒有任何圖層引用它，全部照收
  // 會讓 App 白白下載一堆永遠不會顯示的 PNG（2026-07-21 在快取目錄裡實際看到）。
  final providers = TileProviders({
    for (final source in theme.tileSources)
      if (upstream.providers.tileProviderBySource[source] case final provider?)
        source: provider,
  });
  return Style(
    name: localJson['name'] as String?,
    theme: theme,
    providers: providers,
    sprites: upstream.sprites,
  );
});

// Filter Providers

/// 使用者目前位置，由 [PlacesController] 在載入附近地點時更新
final userLocationProvider = StateProvider<PlaceLocation?>((ref) => null);

/// Wikipedia geosearch 的半徑上限（公尺）。API 硬性限制，傳更大會被拒絕。
const double kMaxSearchRadiusMeters = 10000.0;

/// 搜尋半徑下限（公尺）。地圖放到街區級時可視半徑只剩一兩百公尺，照實傳會
/// 一個景點都搜不到，看起來像壞掉；給一個保底範圍。
const double kMinSearchRadiusMeters = 500.0;

// Use Case Providers
final searchNearbyPlacesUseCaseProvider = Provider<SearchNearbyPlacesUseCase>((
  ref,
) {
  final locationService = ref.watch(locationServiceProvider);
  final repository = ref.watch(placesRepositoryProvider);
  return SearchNearbyPlacesUseCase(locationService, repository);
});

// UI-facing Providers
final placesControllerProvider =
    AsyncNotifierProvider<PlacesController, List<Place>>(() {
      return PlacesController();
    });

class PlacesController extends AsyncNotifier<List<Place>> {
  @override
  Future<List<Place>> build() async {
    return _loadNearbyPlaces(ref.watch(currentLanguageProvider));
  }

  Future<List<Place>> _loadNearbyPlaces(Language language) async {
    final result = await ref
        .read(searchNearbyPlacesUseCaseProvider)
        .execute(language: language, radius: kMaxSearchRadiusMeters);
    ref.read(userLocationProvider.notifier).state = result.userLocation;
    return result.places;
  }

  /// 重新找附近的地點，例如剛打開定位之後。
  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(
      () => _loadNearbyPlaces(ref.read(currentLanguageProvider)),
    );
  }

  /// 以地圖目前的可視範圍搜尋：中心取地圖中心，半徑取可視範圍換算值。
  ///
  /// 與 [refresh] 的差別是**不需要定位權限**——中心由呼叫端給，不去問
  /// LocationService。使用者可以把地圖拖到任何地方，再找那一帶的故事。
  Future<void> searchArea({
    required PlaceLocation center,
    required double radius,
  }) async {
    final language = ref.read(currentLanguageProvider);
    final clamped = radius.clamp(
      kMinSearchRadiusMeters,
      kMaxSearchRadiusMeters,
    );
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      final repository = ref.read(placesRepositoryProvider);
      final places = await repository.getNearbyPlaces(
        center,
        language: language,
        radius: clamped,
      );
      return sortPlacesByDistanceFrom(places, center);
    });
  }
}

/// 用名字找地點，不需要定位。空字串沒有結果。
final placeSearchProvider = FutureProvider.autoDispose
    .family<List<Place>, String>((ref, query) async {
      if (query.isEmpty) return const [];
      return ref
          .watch(placesRepositoryProvider)
          .searchPlaces(query, language: ref.watch(currentLanguageProvider));
    });
