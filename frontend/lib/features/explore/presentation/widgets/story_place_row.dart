import 'package:context_app/app/config/lorescape_tokens.dart';
import 'package:context_app/core/utils/geo_utils.dart';
import 'package:context_app/features/explore/domain/models/place.dart';
import 'package:context_app/features/explore/domain/models/place_category.dart';
import 'package:context_app/features/explore/domain/models/place_location.dart';
import 'package:context_app/shared/widgets/lorescape/lorescape_widgets.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// 有故事可以聽的地點：照片、名字、是什麼樣的地方、走過去多久。
class StoryPlaceRow extends StatelessWidget {
  const StoryPlaceRow({super.key, required this.place, this.origin});

  final Place place;

  /// 從哪裡走過去；不知道時不寫距離。
  final PlaceLocation? origin;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final origin = this.origin;
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: InkWell(
          onTap: () => context.pushNamed('config', extra: place),
          borderRadius: BorderRadius.circular(tokens.rImg),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 9),
            child: Row(
              children: [
                SizedBox.square(
                  dimension: 76,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(tokens.rImg),
                    child: RemoteImage(place.primaryPhoto?.url),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        place.name,
                        style: TextStyle(
                          fontSize: 18,
                          height: 1.4,
                          fontWeight: FontWeight.w700,
                          color: tokens.ink,
                        ),
                      ),
                      Text(
                        [
                          place.category.labelKey.tr(),
                          if (origin != null) _distance(origin),
                        ].join('visit.comma'.tr()),
                        style: TextStyle(
                          fontSize: 15,
                          height: 1.5,
                          color: tokens.ink2,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _distance(PlaceLocation origin) {
    final minutes = estimateWalkingMinutes(
      fromLatitude: origin.latitude,
      fromLongitude: origin.longitude,
      toLatitude: place.location.latitude,
      toLongitude: place.location.longitude,
    ).ceil();
    if (minutes <= 60) return 'explore.walk_minutes'.tr(args: ['$minutes']);
    final meters = calculateHaversineDistance(
      fromLatitude: origin.latitude,
      fromLongitude: origin.longitude,
      toLatitude: place.location.latitude,
      toLongitude: place.location.longitude,
    );
    return 'visit.kilometers'.tr(args: [(meters / 1000).toStringAsFixed(1)]);
  }
}

extension on PlaceCategory {
  String get labelKey => switch (this) {
    PlaceCategory.historicalCultural => 'place_category.historical_cultural',
    PlaceCategory.naturalLandscape => 'place_category.natural_landscape',
    PlaceCategory.modernUrban => 'place_category.modern_urban',
    PlaceCategory.museumArt => 'place_category.museum_art',
    PlaceCategory.foodMarket => 'place_category.food_market',
  };
}
