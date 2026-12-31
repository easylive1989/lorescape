import 'dart:io';

import 'package:context_app/app/config/lorescape_tokens.dart';
import 'package:context_app/features/explore/domain/models/place_location.dart';
import 'package:context_app/features/explore/domain/use_cases/search_nearby_places_use_case.dart';
import 'package:context_app/features/explore/providers.dart';
import 'package:context_app/features/settings/providers.dart';
import 'package:context_app/features/visit/domain/models/place_choice.dart';
import 'package:context_app/features/visit/domain/services/photo_gallery.dart';
import 'package:context_app/features/visit/presentation/controllers/record_controller.dart';
import 'package:context_app/features/visit/presentation/screens/place_picker_screen.dart';
import 'package:context_app/features/visit/presentation/widgets/record_widgets.dart';
import 'package:context_app/features/visit/providers.dart';
import 'package:context_app/shared/widgets/lorescape/lorescape_widgets.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:logging/logging.dart';

final _log = Logger('ImportPhotosScreen');

/// 從相簿補記：照片照時間和地點分好，勾要的就好。
///
/// 加完後回傳最後一個地點的紀錄 id。
class ImportPhotosScreen extends ConsumerStatefulWidget {
  const ImportPhotosScreen({super.key, required this.photos});

  final List<GalleryPhoto> photos;

  @override
  ConsumerState<ImportPhotosScreen> createState() => _ImportPhotosScreenState();
}

class _GroupState {
  _GroupState(this.group, {required this.isChecked});

  final PhotoGroup group;

  bool isChecked;
  bool isLocating = false;
  PlaceChoice? place;

  int get count => group.photos.length;
}

class _ImportPhotosScreenState extends ConsumerState<ImportPhotosScreen> {
  late final List<_GroupState> _groups = _group(widget.photos);
  bool _isSaving = false;

  /// 不知道在哪裡的先不勾，讓使用者自己決定。Android 選來的照片一律沒有座標，
  /// 那時全部先勾，不然每一組都得多按一次。
  static List<_GroupState> _group(List<GalleryPhoto> photos) {
    final groups = groupByPlace(photos);
    final hasLocation = groups.any((group) => group.location != null);
    return [
      for (final group in groups)
        _GroupState(group, isChecked: !hasLocation || group.location != null),
    ];
  }

  @override
  void initState() {
    super.initState();
    _findPlaces();
  }

  /// 近到可以直接當作「就在這裡」的距離（公尺），與相機頁相同。
  static const double _hereRadius = 300;

  Future<void> _findPlaces() async {
    final repository = ref.read(placesRepositoryProvider);
    final language = ref.read(currentLanguageProvider);
    for (final state in _groups) {
      final location = state.group.location;
      if (location == null) continue;
      setState(() => state.isLocating = true);
      PlaceChoice? found;
      try {
        final nearest = sortPlacesByDistanceFrom(
          await repository.getNearbyPlaces(
            location,
            language: language,
            radius: 1000,
          ),
          location,
        ).firstOrNull;
        if (nearest != null &&
            distanceBetween(location, nearest.location) <= _hereRadius) {
          found = PlaceChoice.fromPlace(nearest);
        }
      } catch (e, stack) {
        // 沒有網路也能加，之後再補地名。
        _log.info('Could not look up a photo group', e, stack);
      }
      if (!mounted) return;
      setState(() {
        state.isLocating = false;
        // 查到之前使用者自己選過就不要蓋掉。
        state.place ??= found;
      });
    }
  }

  Future<void> _pickPlace(_GroupState state) async {
    final PlaceLocation? location = state.group.location;
    final choice = await context.push<PlaceChoice>(
      '/place-picker',
      extra: PlacePickerArgs(position: location, current: state.place),
    );
    if (choice == null || !mounted) return;
    setState(() {
      state.place = choice;
      state.isChecked = true;
    });
  }

  Future<void> _save() async {
    setState(() => _isSaving = true);
    final import = ref.read(importPhotosProvider);
    final messenger = ScaffoldMessenger.of(context);
    String? lastId;
    try {
      for (final state in [..._groups]) {
        if (!state.isChecked) continue;
        final place =
            state.place ??
            PlaceChoice(name: '', location: state.group.location);
        lastId = (await import.addPlace(state.group, place)).id;
        // 加好的先拿掉，中途失敗再按一次才不會重複。
        if (mounted) setState(() => _groups.remove(state));
      }
      if (mounted) context.pop(lastId);
    } catch (e, stack) {
      _log.warning('Could not import photos', e, stack);
      messenger.showSnackBar(SnackBar(content: Text('visit.save_failed'.tr())));
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final checked = _groups.where((state) => state.isChecked);
    final photoCount = checked.fold(0, (sum, state) => sum + state.count);
    return PlainPage(
      title: 'visit.import_title'.tr(),
      subtitle: 'visit.import_body'.tr(),
      bottom: BigButton(
        label: 'visit.import_action'.tr(
          namedArgs: {'places': '${checked.length}', 'photos': '$photoCount'},
        ),
        isBusy: _isSaving,
        onPressed: checked.isEmpty ? null : _save,
      ),
      children: [
        for (final state in _groups)
          _GroupView(
            key: ObjectKey(state),
            state: state,
            onToggle: _isSaving
                ? null
                : () => setState(() => state.isChecked = !state.isChecked),
            onPickPlace: _isSaving ? null : () => _pickPlace(state),
          ),
      ],
    );
  }
}

class _GroupView extends StatelessWidget {
  const _GroupView({
    super.key,
    required this.state,
    required this.onToggle,
    required this.onPickPlace,
  });

  final _GroupState state;
  final VoidCallback? onToggle;
  final VoidCallback? onPickPlace;

  String get _title {
    final place = state.place;
    if (place != null) return placeLabel(place.name);
    if (state.isLocating) return 'visit.import_locating'.tr();
    return state.group.location == null
        ? 'visit.import_unknown'.tr()
        : 'visit.unnamed_place'.tr();
  }

  String _detail(BuildContext context) {
    final time = state.group.time;
    final count = 'visit.photo_count'.tr(args: ['${state.count}']);
    if (time == null) return count;
    final locale = context.locale.toLanguageTag();
    return '${DateFormat('M/d', locale).format(time)} '
        '${DateFormat('HH:mm').format(time)}${'visit.comma'.tr()}$count';
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final photos = state.group.photos;
    final shown = photos.take(3).toList();
    return Padding(
      padding: const EdgeInsets.only(bottom: 26),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Semantics(
                  button: true,
                  hint: 'visit.change_place'.tr(),
                  child: InkWell(
                    onTap: onPickPlace,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                _title,
                                style: TextStyle(
                                  fontSize: 19,
                                  height: 1.4,
                                  fontWeight: FontWeight.w700,
                                  color: tokens.ink,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Icon(
                              Icons.edit_outlined,
                              size: 18,
                              color: tokens.ink3,
                            ),
                          ],
                        ),
                        Text(
                          _detail(context),
                          style: TextStyle(
                            fontSize: 14,
                            height: 1.5,
                            color: tokens.ink2,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Semantics(
                checked: state.isChecked,
                label: _title,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: onToggle,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 10, 0, 10),
                    child: CheckMark(state.isChecked),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          GestureDetector(
            onTap: onToggle,
            child: AnimatedOpacity(
              opacity: state.isChecked ? 1 : 0.5,
              duration: const Duration(milliseconds: 120),
              child: SizedBox(
                height: 112,
                child: Row(
                  children: [
                    for (var i = 0; i < 3; i++) ...[
                      if (i > 0) const SizedBox(width: 6),
                      Expanded(
                        child: i < shown.length
                            ? _GalleryTile(
                                photo: shown[i],
                                more: i == 2 ? photos.length - 3 : 0,
                              )
                            : const SizedBox.shrink(),
                      ),
                    ],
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

class _GalleryTile extends StatelessWidget {
  const _GalleryTile({required this.photo, required this.more});

  final GalleryPhoto photo;

  /// 後面還有幾張沒列出來。
  final int more;

  @override
  Widget build(BuildContext context) {
    final placeholder = ColoredBox(color: context.tokens.paperSunk);
    return ClipRRect(
      borderRadius: BorderRadius.circular(context.tokens.rImg),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.file(
            File(photo.path),
            fit: BoxFit.cover,
            cacheWidth: 360,
            errorBuilder: (_, _, _) => placeholder,
          ),
          if (more > 0)
            ColoredBox(
              color: const Color(0x8010101E),
              child: Center(
                child: Text(
                  '+$more',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
