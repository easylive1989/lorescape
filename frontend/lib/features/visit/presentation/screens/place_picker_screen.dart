import 'dart:math';

import 'package:context_app/app/config/lorescape_tokens.dart';
import 'package:context_app/features/explore/domain/models/place_location.dart';
import 'package:context_app/features/explore/domain/use_cases/search_nearby_places_use_case.dart';
import 'package:context_app/features/explore/providers.dart';
import 'package:context_app/features/settings/providers.dart';
import 'package:context_app/features/visit/domain/models/place_choice.dart';
import 'package:context_app/features/visit/presentation/controllers/record_controller.dart';
import 'package:context_app/features/visit/presentation/widgets/place_name_panel.dart';
import 'package:context_app/shared/widgets/adaptive/adaptive_widgets.dart';
import 'package:context_app/shared/widgets/lorescape/lorescape_widgets.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';

/// 開啟換地點頁需要的資料。
class PlacePickerArgs {
  const PlacePickerArgs({this.position, this.current});

  /// 以哪裡為中心找附近的景點；還沒定位到時為 null。
  final PlaceLocation? position;

  /// 目前的地點。
  final PlaceChoice? current;
}

/// 附近可以選的景點，由近到遠。
final _nearbyProvider = FutureProvider.autoDispose
    .family<List<({PlaceChoice place, double meters})>, PlaceLocation?>((
      ref,
      position,
    ) async {
      final origin =
          position ??
          await ref.watch(locationServiceProvider).getCurrentLocation();
      final places = await ref
          .watch(placesRepositoryProvider)
          .getNearbyPlaces(
            origin,
            language: ref.watch(currentLanguageProvider),
            radius: 1000,
          );
      return [
        for (final place in sortPlacesByDistanceFrom(places, origin).take(20))
          (
            place: PlaceChoice.fromPlace(place),
            meters: distanceBetween(origin, place.location),
          ),
      ];
    });

/// 地點不對時才會用到：從附近的景點挑一個，或自己取名。
class PlacePickerScreen extends ConsumerStatefulWidget {
  const PlacePickerScreen({super.key, required this.args});

  final PlacePickerArgs args;

  @override
  ConsumerState<PlacePickerScreen> createState() => _PlacePickerScreenState();
}

class _PlacePickerScreenState extends ConsumerState<PlacePickerScreen> {
  late PlaceChoice? _selected = _isOwnName ? null : widget.args.current;

  bool get _isOwnName {
    final current = widget.args.current;
    return current != null && current.placeId == null;
  }

  Future<void> _nameIt() async {
    final name = await askPlaceName(
      context,
      initial: _isOwnName ? widget.args.current!.name : '',
    );
    if (name == null || !mounted) return;
    context.pop(PlaceChoice(name: name, location: widget.args.position));
  }

  @override
  Widget build(BuildContext context) {
    final args = widget.args;
    final nearby = ref.watch(_nearbyProvider(args.position));
    final places = nearby.valueOrNull ?? const [];
    // 都還沒選就是最近的那個；自己取過名字的，不替使用者改回景點。
    final choice = _selected ?? (_isOwnName ? null : places.firstOrNull?.place);
    final current = args.current;
    return Scaffold(
      body: Column(
        children: [
          SizedBox(
            height: min(
              330,
              (MediaQuery.sizeOf(context).height * 0.39).floorToDouble(),
            ),
            child: Stack(
              fit: StackFit.expand,
              children: [
                _Map(
                  position: args.position,
                  places: [for (final (:place, meters: _) in places) place],
                  selected: choice,
                  onSelect: (place) => setState(() => _selected = place),
                ),
                const PanelEdge(),
                const Align(
                  alignment: Alignment.topLeft,
                  child: TopButtons(leading: BackRoundButton(onPhoto: true)),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              children: [
                SectionTitle('visit.where_are_you'.tr(), bottom: 8),
                if (nearby.isLoading)
                  const Padding(
                    padding: EdgeInsets.all(20),
                    child: Center(child: AdaptiveProgressIndicator()),
                  )
                else if (nearby.hasError) ...[
                  Text(
                    'visit.nearby_error'.tr(),
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton(
                      onPressed: () =>
                          ref.invalidate(_nearbyProvider(args.position)),
                      child: Text('visit.retry'.tr()),
                    ),
                  ),
                ] else if (places.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(
                      'visit.nearby_empty'.tr(),
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ),
                // 目前的地點離得遠、不在附近清單裡時，也要看得到它是選著的。
                if (current != null &&
                    current.placeId != null &&
                    !nearby.isLoading &&
                    !places.any((e) => e.place.placeId == current.placeId))
                  LineRow(
                    title: current.name,
                    hasDivider: false,
                    isSelected: choice?.placeId == current.placeId,
                    onTap: () => setState(() => _selected = current),
                  ),
                for (final (index, (:place, :meters)) in places.indexed)
                  LineRow(
                    title: place.name,
                    subtitle: distanceLabel(meters),
                    hasDivider: index > 0,
                    isSelected: place.placeId == choice?.placeId,
                    onTap: () => setState(() => _selected = place),
                  ),
                LineRow(
                  icon: Icons.edit_outlined,
                  title: 'visit.own_name'.tr(),
                  subtitle: _isOwnName ? current!.name : null,
                  trailing: const NextHint(),
                  onTap: _nameIt,
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: BottomActions([
        BigButton(
          label: 'visit.here'.tr(),
          onPressed: choice == null || choice.name.isEmpty
              ? null
              : () => context.pop(choice),
        ),
      ]),
    );
  }
}

String distanceLabel(double meters) => meters < 1000
    ? 'visit.meters'.tr(args: ['${meters.round()}'])
    : 'visit.kilometers'.tr(args: [(meters / 1000).toStringAsFixed(1)]);

class _Map extends StatefulWidget {
  const _Map({
    required this.position,
    required this.places,
    required this.selected,
    required this.onSelect,
  });

  final PlaceLocation? position;
  final List<PlaceChoice> places;
  final PlaceChoice? selected;
  final ValueChanged<PlaceChoice> onSelect;

  PlaceLocation? get center => selected?.location ?? position;

  @override
  State<_Map> createState() => _MapState();
}

class _MapState extends State<_Map> {
  final MapController _controller = MapController();
  bool _ready = false;

  static const double _zoom = 16;

  /// 再多就擠在一起了。
  static const int _maxDots = 5;

  @override
  void didUpdateWidget(_Map oldWidget) {
    super.didUpdateWidget(oldWidget);
    final center = widget.center;
    if (_ready && center != null && center != oldWidget.center) {
      _controller.move(_point(center), _zoom);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  static LatLng _point(PlaceLocation location) =>
      LatLng(location.latitude, location.longitude);

  @override
  Widget build(BuildContext context) {
    final center = widget.center;
    if (center == null) return ColoredBox(color: context.tokens.paperSunk);
    final selectedId = widget.selected?.placeId;
    final dots = widget.places.take(_maxDots).toList();
    return LorescapeMap(
      mapController: _controller,
      initialCenter: _point(center),
      initialZoom: _zoom,
      attributionBottomInset: PhotoHero.panelRadius,
      onMapReady: () => _ready = true,
      children: [
        MarkerLayer(
          markers: [
            if (widget.position case final position?)
              Marker(
                point: _point(position),
                width: HereDot.size,
                height: HereDot.size,
                child: const HereDot(),
              ),
            for (final (index, place) in dots.indexed)
              if (place.location case final location?)
                Marker(
                  point: _point(location),
                  width: MapDot.sizeOf(isSelected: place.placeId == selectedId),
                  height: MapDot.sizeOf(
                    isSelected: place.placeId == selectedId,
                  ),
                  child: GestureDetector(
                    onTap: () => widget.onSelect(place),
                    child: MapDot(
                      index + 1,
                      isSelected: place.placeId == selectedId,
                    ),
                  ),
                ),
          ],
        ),
      ],
    );
  }
}
