import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:context_app/app/config/lorescape_tokens.dart';
import 'package:context_app/core/utils/share_position_origin.dart';
import 'package:context_app/features/visit/domain/models/trip_record.dart';
import 'package:context_app/features/visit/domain/models/visit_photo.dart';
import 'package:context_app/features/visit/presentation/widgets/trip_poster.dart';
import 'package:context_app/features/visit/providers.dart';
import 'package:context_app/shared/widgets/adaptive/adaptive_widgets.dart';
import 'package:context_app/shared/widgets/lorescape/lorescape_widgets.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logging/logging.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

final _log = Logger('ShareTripPanel');

/// 把整趟旅程排成一張長圖，或只用封面，分享出去。
Future<void> showShareTripPanel(BuildContext context, TripRecord record) =>
    showPanel<void>(
      context: context,
      builder: (_) => _ShareTrip(record: record),
    );

class _ShareTrip extends ConsumerStatefulWidget {
  const _ShareTrip({required this.record});

  final TripRecord record;

  @override
  ConsumerState<_ShareTrip> createState() => _ShareTripState();
}

class _ShareTripState extends ConsumerState<_ShareTrip> {
  bool _isCoverOnly = false;
  bool _hasNotes = true;
  bool _isSharing = false;

  /// 讀好的照片；還在讀時為 null。
  Map<String, ImageProvider>? _images;
  final List<GlobalKey> _pages = [];

  late final List<PosterPage> _tripPages = posterPages(widget.record);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadImages());
  }

  /// 長圖要一次畫完，照片得先全部解碼好，不然會留下空白。
  Future<void> _loadImages() async {
    final cover = widget.record.cover;
    final photos = <VisitPhoto>{
      ?cover,
      for (final page in _tripPages)
        for (final stop in page.stops) ...posterPhotos(stop),
    };
    final images = <String, ImageProvider>{};
    for (final photo in photos) {
      final file = await ref.read(
        visitPhotoFileProvider((
          id: photo.id,
          remotePath: photo.remotePath,
        )).future,
      );
      if (!mounted) return;
      if (file == null) continue;
      final image = ResizeImage(FileImage(file), width: 1080);
      var isBroken = false;
      await precacheImage(image, context, onError: (_, _) => isBroken = true);
      if (!mounted) return;
      if (!isBroken) images[photo.id] = image;
    }
    setState(() => _images = images);
  }

  List<GlobalKey> _keysFor(int count) {
    while (_pages.length < count) {
      _pages.add(GlobalKey());
    }
    return _pages.sublist(0, count);
  }

  Future<void> _share(List<GlobalKey> keys) async {
    setState(() => _isSharing = true);
    final origin = sharePositionOriginOf(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final directory = await getTemporaryDirectory();
      final files = <XFile>[];
      for (final (index, key) in keys.indexed) {
        final bytes = await _capture(key);
        final file = File('${directory.path}/lorescape_trip_${index + 1}.png');
        await file.writeAsBytes(bytes);
        files.add(XFile(file.path, mimeType: 'image/png'));
      }
      await Share.shareXFiles(files, sharePositionOrigin: origin);
    } catch (e, stack) {
      _log.warning('Could not share the trip', e, stack);
      messenger.showSnackBar(
        SnackBar(content: Text('visit.share_failed'.tr())),
      );
    } finally {
      if (mounted) setState(() => _isSharing = false);
    }
  }

  /// 單邊的上限：再大有些手機的 GPU 畫不出來。
  static const double _maxPixels = 8000;

  static Future<List<int>> _capture(GlobalKey key) async {
    final boundary =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(
      pixelRatio: min(3, _maxPixels / boundary.size.longestSide),
    );
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    return data!.buffer.asUint8List();
  }

  @override
  Widget build(BuildContext context) {
    final images = _images;
    final hasNotes = widget.record.visits.any((visit) => visit.note.isNotEmpty);
    final List<Widget> posters;
    if (images == null) {
      posters = const [];
    } else if (_isCoverOnly) {
      posters = [CoverPoster(record: widget.record, images: images)];
    } else {
      posters = [
        for (final page in _tripPages)
          TripPoster(
            record: widget.record,
            page: page,
            images: images,
            hasNotes: _hasNotes,
          ),
      ];
    }
    final keys = _keysFor(posters.length);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle('visit.share_trip'.tr(), bottom: 16),
        Center(
          child: posters.isEmpty
              ? const SizedBox(
                  height: 320,
                  child: Center(child: AdaptiveProgressIndicator()),
                )
              : _Preview(
                  children: [
                    for (final (index, poster) in posters.indexed)
                      RepaintBoundary(key: keys[index], child: poster),
                  ],
                ),
        ),
        const SizedBox(height: 18),
        _Segments(
          labels: ['visit.share_long'.tr(), 'visit.share_cover'.tr()],
          selected: _isCoverOnly ? 1 : 0,
          onSelect: (index) => setState(() => _isCoverOnly = index == 1),
        ),
        const SizedBox(height: 6),
        if (hasNotes && !_isCoverOnly)
          LineRow(
            title: 'visit.share_notes'.tr(),
            hasDivider: false,
            trailing: LineSwitch(
              value: _hasNotes,
              onChanged: (value) => setState(() => _hasNotes = value),
            ),
            onTap: () => setState(() => _hasNotes = !_hasNotes),
          ),
        const SizedBox(height: 6),
        BigButton(
          label: 'visit.share'.tr(),
          icon: Icons.ios_share,
          isBusy: _isSharing,
          onPressed: posters.isEmpty ? null : () => _share(keys),
        ),
      ],
    );
  }
}

/// 縮小的預覽。裡面照原尺寸排版，截圖時才會是完整大小。
class _Preview extends StatelessWidget {
  const _Preview({required this.children});

  final List<Widget> children;

  static const double _width = 190;
  static const double _height = 320;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return ExcludeSemantics(
      child: Container(
        width: _width,
        height: _height,
        foregroundDecoration: BoxDecoration(
          borderRadius: BorderRadius.circular(tokens.rImg),
          border: Border.all(color: tokens.line),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(tokens.rImg),
          child: SingleChildScrollView(
            child: FittedBox(
              fit: BoxFit.fitWidth,
              child: SizedBox(
                width: posterWidth,
                // 尺寸固定，不跟著使用者的字級放大。
                child: MediaQuery.withNoTextScaling(
                  child: Column(children: children),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Segments extends StatelessWidget {
  const _Segments({
    required this.labels,
    required this.selected,
    required this.onSelect,
  });

  final List<String> labels;
  final int selected;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Material(
      color: tokens.paperSunk,
      shape: const StadiumBorder(),
      clipBehavior: Clip.antiAlias,
      child: Row(
        children: [
          for (final (index, label) in labels.indexed)
            Expanded(
              child: Semantics(
                button: true,
                selected: index == selected,
                child: InkWell(
                  onTap: () => onSelect(index),
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 44),
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: ShapeDecoration(
                      color: index == selected ? tokens.clay : null,
                      shape: const StadiumBorder(),
                    ),
                    child: Text(
                      label,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: index == selected ? tokens.onClay : tokens.ink,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
