import 'dart:async';

import 'package:context_app/app/config/lorescape_tokens.dart';
import 'package:context_app/features/explore/domain/errors/location_error.dart';
import 'package:context_app/features/explore/domain/models/place.dart';
import 'package:context_app/features/explore/presentation/widgets/story_place_row.dart';
import 'package:context_app/features/explore/providers.dart';
import 'package:context_app/shared/widgets/adaptive/adaptive_widgets.dart';
import 'package:context_app/shared/widgets/lorescape/lorescape_widgets.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 用名字找有故事的地方：人不在現場，或沒開定位時用。
class StorySearchScreen extends ConsumerStatefulWidget {
  const StorySearchScreen({super.key, this.locationError});

  /// 因為沒有定位才來這裡的話，底下多一顆打開位置的按鈕。
  final LocationError? locationError;

  @override
  ConsumerState<StorySearchScreen> createState() => _StorySearchScreenState();
}

class _StorySearchScreenState extends ConsumerState<StorySearchScreen>
    with WidgetsBindingObserver {
  String _query = '';
  Timer? _typing;
  bool _wentToSettings = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _typing?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed || !_wentToSettings) return;
    _wentToSettings = false;
    ref.read(placesControllerProvider.notifier).refresh();
  }

  void _onChanged(String value) {
    _typing?.cancel();
    // 還在打字時先不找，停下來才送出。
    _typing = Timer(const Duration(milliseconds: 450), () => _search(value));
  }

  void _search(String value) {
    _typing?.cancel();
    setState(() => _query = value.trim());
  }

  Future<void> _turnOnLocation(LocationError error) async {
    final service = ref.read(locationServiceProvider);
    switch (error) {
      case LocationError.permissionDenied:
        if (await service.requestPermission() && mounted) {
          await ref.read(placesControllerProvider.notifier).refresh();
        }
      case LocationError.permissionDeniedForever:
        _wentToSettings = true;
        await service.openAppSettings();
      case LocationError.serviceDisabled:
        _wentToSettings = true;
        await service.openLocationSettings();
    }
  }

  @override
  Widget build(BuildContext context) {
    final locationError = widget.locationError;
    return PlainPage(
      title: 'explore.search_title'.tr(),
      subtitle: 'explore.search_body'.tr(),
      bottom: locationError == null
          ? null
          : BigButton(
              label: 'explore.turn_on_location'.tr(),
              icon: Icons.place_outlined,
              kind: BigButtonKind.tint,
              onPressed: () => _turnOnLocation(locationError),
            ),
      children: [
        TextField(
          autofocus: locationError == null,
          onChanged: _onChanged,
          onSubmitted: _search,
          textInputAction: TextInputAction.search,
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontSize: 17),
          decoration: InputDecoration(
            hintText: 'explore.search_hint'.tr(),
            prefixIcon: const Padding(
              padding: EdgeInsets.only(left: 18, right: 10),
              child: Icon(Icons.search, size: 22),
            ),
            prefixIconConstraints: const BoxConstraints(minHeight: 52),
            fillColor: context.tokens.paperRaised,
            contentPadding: const EdgeInsets.symmetric(vertical: 14),
            enabledBorder: _border(context.tokens.lineStrong),
            focusedBorder: _border(context.tokens.clay),
          ),
        ),
        const SizedBox(height: 12),
        if (_query.isNotEmpty)
          _Results(
            query: _query,
            places: ref.watch(placeSearchProvider(_query)),
          ),
      ],
    );
  }

  static OutlineInputBorder _border(Color color) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(26),
    borderSide: BorderSide(color: color, width: 2),
  );
}

class _Results extends ConsumerWidget {
  const _Results({required this.query, required this.places});

  final String query;
  final AsyncValue<List<Place>> places;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final style = Theme.of(context).textTheme.bodyLarge;
    return places.when(
      loading: () => const Padding(
        padding: EdgeInsets.all(32),
        child: Center(child: AdaptiveProgressIndicator()),
      ),
      error: (_, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 8),
          Text('explore.load_failed'.tr(), style: style),
          const SizedBox(height: 12),
          RoundButton(
            icon: Icons.refresh,
            label: 'visit.retry'.tr(),
            tooltip: 'visit.retry'.tr(),
            onPressed: () => ref.invalidate(placeSearchProvider(query)),
          ),
        ],
      ),
      data: (places) => places.isEmpty
          ? Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text('explore.empty'.tr(), style: style),
            )
          : Column(
              children: [
                for (final place in places) StoryPlaceRow(place: place),
              ],
            ),
    );
  }
}
