import 'dart:async';
import 'dart:math' as math;

import 'package:context_app/app/config/lorescape_tokens.dart';
import 'package:context_app/features/explore/domain/errors/location_error.dart';
import 'package:context_app/features/explore/domain/models/place.dart';
import 'package:context_app/features/explore/domain/models/place_location.dart';
import 'package:context_app/features/explore/presentation/screens/story_search_screen.dart';
import 'package:context_app/features/explore/presentation/widgets/story_place_row.dart';
import 'package:context_app/features/explore/providers.dart';
import 'package:context_app/features/narration/providers.dart';
import 'package:context_app/shared/widgets/adaptive/adaptive_widgets.dart';
import 'package:context_app/shared/widgets/lorescape/lorescape_widgets.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';

/// 附近有故事的地方：上面地圖，下面由近到遠的清單。
class ExploreScreen extends ConsumerWidget {
  const ExploreScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final places = ref.watch(placesControllerProvider);
    // 沒有定位就沒有「附近」，直接讓人用名字找。
    if (places case AsyncError(error: final LocationError error)) {
      return StorySearchScreen(locationError: error);
    }
    final origin = ref.watch(userLocationProvider);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: statusBarStyleOf(context),
      child: Scaffold(
        body: Stack(
          children: [
            Column(
              children: [
                SizedBox(
                  height: math.min(360, MediaQuery.sizeOf(context).height / 2),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      _Map(places: places.valueOrNull ?? const []),
                      const PanelEdge(),
                    ],
                  ),
                ),
                Expanded(
                  child: _Places(places: places, origin: origin),
                ),
              ],
            ),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: TopButtons(
                leading: const BackRoundButton(onPhoto: true),
                middle: _SearchPill(
                  onTap: () => context.push('/explore/search'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SearchPill extends StatelessWidget {
  const _SearchPill({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Semantics(
      button: true,
      child: Material(
        color: tokens.paperRaised,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            height: 44,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Icon(Icons.search, size: 20, color: tokens.ink2),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'explore.search_elsewhere'.tr(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 15, color: tokens.ink2),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Places extends ConsumerWidget {
  const _Places({required this.places, required this.origin});

  final AsyncValue<List<Place>> places;
  final PlaceLocation? origin;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final hasFreeStory = ref.watch(hasFreeStoryTodayProvider);
    final bodyStyle = Theme.of(context).textTheme.bodyLarge;
    return ListView(
      padding: EdgeInsets.fromLTRB(
        20,
        4,
        20,
        MediaQuery.paddingOf(context).bottom + 32,
      ),
      children: [
        SectionTitle('explore.nearby'.tr(), bottom: 4),
        if (hasFreeStory != null)
          Text(
            (hasFreeStory ? 'explore.free_left' : 'explore.free_used').tr(),
            style: TextStyle(fontSize: 15, height: 1.5, color: tokens.ink2),
          ),
        const SizedBox(height: 8),
        ...places.when(
          loading: () => [
            const Padding(
              padding: EdgeInsets.all(32),
              child: Center(child: AdaptiveProgressIndicator()),
            ),
          ],
          error: (_, _) => [
            Text('explore.load_failed'.tr(), style: bodyStyle),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerLeft,
              child: RoundButton(
                icon: Icons.refresh,
                label: 'visit.retry'.tr(),
                tooltip: 'visit.retry'.tr(),
                onPressed: ref.read(placesControllerProvider.notifier).refresh,
              ),
            ),
          ],
          data: (places) => [
            if (places.isEmpty)
              Text('explore.nearby_empty'.tr(), style: bodyStyle),
            for (final place in places)
              StoryPlaceRow(place: place, origin: origin),
          ],
        ),
      ],
    );
  }
}

class _Map extends ConsumerStatefulWidget {
  const _Map({required this.places});

  final List<Place> places;

  @override
  ConsumerState<_Map> createState() => _MapState();
}

class _MapState extends ConsumerState<_Map> {
  final MapController _controller = MapController();
  StreamSubscription<MapEvent>? _events;

  /// 地圖被拖走了，可以改找那一帶。
  bool _isMoved = false;

  /// 太多點會擠成一團，只標最近的幾個；清單裡還是全部都有。
  static const int _maxDots = 12;

  @override
  void initState() {
    super.initState();
    _events = _controller.mapEventStream.listen((event) {
      if (_isMoved) return;
      if (event is MapEventMoveEnd || event is MapEventFlingAnimationEnd) {
        setState(() => _isMoved = true);
      }
    });
  }

  @override
  void dispose() {
    _events?.cancel();
    super.dispose();
  }

  /// 以看得到的範圍重新找。半徑取較短的一邊，找到的才會都在畫面上。
  void _searchHere() {
    final camera = _controller.camera;
    final bounds = camera.visibleBounds;
    final center = camera.center;
    const distance = Distance();
    final height = distance(
      LatLng(bounds.south, center.longitude),
      LatLng(bounds.north, center.longitude),
    );
    final width = distance(
      LatLng(center.latitude, bounds.west),
      LatLng(center.latitude, bounds.east),
    );
    setState(() => _isMoved = false);
    unawaited(
      ref
          .read(placesControllerProvider.notifier)
          .searchArea(
            center: PlaceLocation(
              latitude: center.latitude,
              longitude: center.longitude,
            ),
            radius: math.min(width, height) / 2,
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final here = ref.watch(userLocationProvider);
    final dots = widget.places.take(_maxDots).toList();
    final points = [
      for (final place in dots)
        LatLng(place.location.latitude, place.location.longitude),
    ];
    return Stack(
      fit: StackFit.expand,
      children: [
        LorescapeMap(
          mapController: _controller,
          // 署名不能被內容區的圓角蓋住，見 ADR 0005。
          attributionBottomInset: PhotoHero.panelRadius,
          fitToPoints: [
            ...points,
            if (here != null) LatLng(here.latitude, here.longitude),
          ],
          children: [
            MarkerLayer(
              markers: [
                if (here != null)
                  Marker(
                    point: LatLng(here.latitude, here.longitude),
                    width: HereDot.size,
                    height: HereDot.size,
                    child: const HereDot(),
                  ),
                // 近的疊在上面。
                for (final (index, place) in dots.indexed.toList().reversed)
                  Marker(
                    point: points[index],
                    width: 44,
                    height: 44,
                    child: Semantics(
                      button: true,
                      label: place.name,
                      excludeSemantics: true,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => context.pushNamed('config', extra: place),
                        child: Center(
                          child: SizedBox.square(
                            dimension: MapDot.sizeOf(isSelected: index == 0),
                            child: MapDot(index + 1, isSelected: index == 0),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
        if (_isMoved)
          Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: const EdgeInsets.only(
                bottom: PhotoHero.panelRadius + 24,
              ),
              child: RoundButton(
                icon: Icons.refresh,
                label: 'explore.search_here'.tr(),
                tooltip: 'explore.search_here'.tr(),
                onPhoto: true,
                onPressed: _searchHere,
              ),
            ),
          ),
      ],
    );
  }
}
