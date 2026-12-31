import 'dart:math';

import 'package:context_app/app/config/lorescape_tokens.dart';
import 'package:context_app/app/config/theme_config.dart';
import 'package:context_app/features/explore/domain/models/place_location.dart';
import 'package:context_app/features/explore/domain/use_cases/search_nearby_places_use_case.dart';
import 'package:context_app/features/explore/providers.dart';
import 'package:context_app/features/settings/providers.dart';
import 'package:context_app/features/visit/domain/models/place_choice.dart';
import 'package:context_app/features/visit/presentation/controllers/record_controller.dart';
import 'package:context_app/features/visit/presentation/widgets/record_widgets.dart';
import 'package:context_app/shared/widgets/adaptive/adaptive_widgets.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';

/// 開啟換地點頁需要的資料。
class PlacePickerArgs {
  const PlacePickerArgs({required this.time, this.position, this.current});

  /// 這筆紀錄的時間，顯示在地名旁邊。
  final DateTime time;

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
  late final TextEditingController _ownName;
  PlaceChoice? _selected;

  @override
  void initState() {
    super.initState();
    final current = widget.args.current;
    final isOwnName = current != null && current.placeId == null;
    _ownName = TextEditingController(text: isOwnName ? current.name : '')
      ..addListener(() => setState(() {}));
    if (!isOwnName) _selected = current;
  }

  @override
  void dispose() {
    _ownName.dispose();
    super.dispose();
  }

  /// 自己取的名字優先；都沒有就是最近的那個。
  PlaceChoice? _choice(List<({PlaceChoice place, double meters})> nearby) {
    final ownName = _ownName.text.trim();
    if (ownName.isNotEmpty) {
      return PlaceChoice(name: ownName, location: widget.args.position);
    }
    return _selected ?? nearby.firstOrNull?.place;
  }

  void _pick(PlaceChoice place) {
    _ownName.clear();
    FocusScope.of(context).unfocus();
    setState(() => _selected = place);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final args = widget.args;
    final nearby = ref.watch(_nearbyProvider(args.position));
    final places = nearby.valueOrNull ?? const [];
    final choice = _choice(places);
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    return Scaffold(
      body: Column(
        children: [
          // 打字時把空間讓給輸入欄。
          if (!keyboardOpen)
            SizedBox(
              height: min(260, MediaQuery.sizeOf(context).height * 0.3),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  _Map(center: choice?.location ?? args.position),
                  Align(
                    alignment: Alignment.topLeft,
                    child: SafeArea(
                      bottom: false,
                      child: Padding(
                        padding: const EdgeInsets.all(8),
                        child: PhotoOverlayButton(
                          icon: Icons.close,
                          tooltip: 'visit.close'.tr(),
                          onPressed: () => context.pop(),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          Expanded(
            child: SafeArea(
              top: keyboardOpen,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // 地名跟著清單一起捲，鍵盤打開或字放大時才擠得下。
                    Expanded(
                      child: ListView(
                        padding: EdgeInsets.zero,
                        children: [
                          MediaQuery.withClampedTextScaling(
                            maxScaleFactor: 1.3,
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.baseline,
                              textBaseline: TextBaseline.alphabetic,
                              children: [
                                Expanded(
                                  child: Text(
                                    placeLabel(choice?.name ?? ''),
                                    key: const Key('picked-place'),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: Theme.of(context)
                                        .textTheme
                                        .displayMedium
                                        ?.copyWith(
                                          fontSize: 28,
                                          height: 1.3,
                                          letterSpacing: 0,
                                        ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Text(
                                  DateFormat('HH:mm').format(args.time),
                                  style: numeralStyle(
                                    fontSize: 24,
                                    color: tokens.clay,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          if (nearby.isLoading)
                            const Center(child: AdaptiveProgressIndicator())
                          else if (nearby.hasError) ...[
                            Text(
                              'visit.nearby_error'.tr(),
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                            Align(
                              alignment: Alignment.centerLeft,
                              child: TextButton(
                                onPressed: () => ref.invalidate(
                                  _nearbyProvider(args.position),
                                ),
                                child: Text('visit.retry'.tr()),
                              ),
                            ),
                          ] else if (places.isEmpty)
                            Text(
                              'visit.nearby_empty'.tr(),
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                          for (final (:place, :meters) in places)
                            _PlaceRow(
                              name: place.name,
                              meters: meters,
                              selected: place.placeId == choice?.placeId,
                              onTap: () => _pick(place),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _ownName,
                      maxLength: 60,
                      textInputAction: TextInputAction.done,
                      decoration: InputDecoration(
                        hintText: 'visit.own_name'.tr(),
                        counterText: '',
                      ),
                    ),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: choice == null || choice.name.isEmpty
                          ? null
                          : () => context.pop(choice),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(56),
                        shape: const StadiumBorder(),
                      ),
                      child: Text('visit.here'.tr()),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Map extends StatefulWidget {
  const _Map({required this.center});

  final PlaceLocation? center;

  @override
  State<_Map> createState() => _MapState();
}

class _MapState extends State<_Map> {
  final MapController _controller = MapController();
  bool _ready = false;

  static const double _zoom = 16;

  @override
  void didUpdateWidget(_Map oldWidget) {
    super.didUpdateWidget(oldWidget);
    final center = widget.center;
    if (_ready && center != null && center != oldWidget.center) {
      _controller.move(LatLng(center.latitude, center.longitude), _zoom);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final location = widget.center;
    if (location == null) return ColoredBox(color: context.tokens.paperSunk);
    final center = LatLng(location.latitude, location.longitude);
    return LorescapeMap(
      mapController: _controller,
      initialCenter: center,
      initialZoom: _zoom,
      onMapReady: () => _ready = true,
      children: [
        MarkerLayer(
          markers: [
            Marker(
              point: center,
              width: 30,
              height: 30,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: context.tokens.clay,
                  border: Border.all(color: context.tokens.paper, width: 5),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _PlaceRow extends StatelessWidget {
  const _PlaceRow({
    required this.name,
    required this.meters,
    required this.selected,
    required this.onTap,
  });

  final String name;
  final double meters;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Semantics(
      selected: selected,
      button: true,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 54),
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: tokens.line)),
          ),
          child: Row(
            children: [
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: selected ? tokens.clay : tokens.ink3,
                    width: selected ? 8 : 2,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              // 字放大到一行放不下時，距離會排到地名下面。
              Expanded(
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 12,
                  children: [
                    Text(
                      name,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: tokens.ink,
                      ),
                    ),
                    Text(
                      meters < 1000
                          ? 'visit.meters'.tr(args: ['${meters.round()}'])
                          : 'visit.kilometers'.tr(
                              args: [(meters / 1000).toStringAsFixed(1)],
                            ),
                      style: numeralStyle(fontSize: 16, color: tokens.ink2),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
