import 'package:context_app/app/config/lorescape_tokens.dart';
import 'package:context_app/app/config/theme_config.dart';
import 'package:context_app/features/visit/domain/models/visit_photo.dart';
import 'package:context_app/features/visit/presentation/widgets/visit_photo_image.dart';
import 'package:context_app/features/visit/providers.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:photo_view/photo_view.dart';
import 'package:photo_view/photo_view_gallery.dart';

/// 放大一張一張看，決定留不留。
Future<void> showVisitPhotos(
  BuildContext context, {
  required String visitId,
  required List<VisitPhoto> photos,
  int index = 0,
}) => Navigator.of(context, rootNavigator: true).push(
  MaterialPageRoute<void>(
    fullscreenDialog: true,
    settings: const RouteSettings(name: 'visit_photos'),
    builder: (_) =>
        VisitPhotosScreen(visitId: visitId, photos: photos, index: index),
  ),
);

class VisitPhotosScreen extends ConsumerStatefulWidget {
  const VisitPhotosScreen({
    super.key,
    required this.visitId,
    required this.photos,
    this.index = 0,
  });

  final String visitId;

  /// 打開時要看的照片；中途改了留不留，順序和張數都不變。
  final List<VisitPhoto> photos;
  final int index;

  @override
  ConsumerState<VisitPhotosScreen> createState() => _VisitPhotosScreenState();
}

class _VisitPhotosScreenState extends ConsumerState<VisitPhotosScreen> {
  late final PageController _pages = PageController(initialPage: widget.index);
  late final ScrollController _strip = ScrollController(
    initialScrollOffset: _stripOffset(widget.index),
  );
  late int _index = widget.index;
  late final Map<String, bool> _kept = {
    for (final photo in widget.photos) photo.id: photo.kept,
  };

  static const double _thumbWidth = 44;
  static const double _thumbGap = 6;

  static double _stripOffset(int index) =>
      (index - 2).clamp(0, double.infinity) * (_thumbWidth + _thumbGap);

  @override
  void dispose() {
    _pages.dispose();
    _strip.dispose();
    super.dispose();
  }

  void _onPageChanged(int index) {
    setState(() => _index = index);
    if (!_strip.hasClients) return;
    _strip.animateTo(
      _stripOffset(index).clamp(0, _strip.position.maxScrollExtent),
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOut,
    );
  }

  Future<void> _decide(bool keep) async {
    final id = widget.photos[_index].id;
    setState(() => _kept[id] = keep);
    if (_index < widget.photos.length - 1) {
      _pages.nextPage(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    } else {
      Navigator.of(context).pop();
    }
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref
          .read(visitRecorderProvider)
          .edit(
            widget.visitId,
            (visit) => visit.copyWith(
              photos: [
                for (final photo in visit.photos)
                  photo.id == id ? photo.withKept(keep) : photo,
              ],
            ),
          );
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text('visit.save_failed'.tr())));
    }
  }

  @override
  Widget build(BuildContext context) {
    // 看照片永遠是深底，不跟著主題變。
    const tokens = LorescapeTokens.light;
    final photos = widget.photos;
    final isKept = _kept[photos[_index].id] ?? true;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: tokens.inkBg,
        body: SafeArea(
          child: Column(
            children: [
              Row(
                children: [
                  IconButton(
                    padding: const EdgeInsets.all(16),
                    tooltip: 'visit.close'.tr(),
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close, size: 26),
                    color: Colors.white,
                  ),
                  Expanded(
                    child: Text(
                      '${_index + 1} / ${photos.length}',
                      textAlign: TextAlign.center,
                      style: numeralStyle(
                        fontSize: 16,
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 58),
                ],
              ),
              Expanded(
                child: PhotoViewGallery.builder(
                  pageController: _pages,
                  itemCount: photos.length,
                  onPageChanged: _onPageChanged,
                  backgroundDecoration: BoxDecoration(color: tokens.inkBg),
                  builder: (context, index) =>
                      PhotoViewGalleryPageOptions.customChild(
                        minScale: PhotoViewComputedScale.contained,
                        maxScale: PhotoViewComputedScale.contained * 4,
                        child: VisitPhotoImage(
                          photos[index],
                          fit: BoxFit.contain,
                          placeholderColor: tokens.inkBg2,
                        ),
                      ),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: 60,
                child: ListView.separated(
                  controller: _strip,
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 2,
                  ),
                  itemCount: photos.length,
                  separatorBuilder: (_, _) => const SizedBox(width: _thumbGap),
                  itemBuilder: (context, index) => _Thumb(
                    photo: photos[index],
                    isCurrent: index == _index,
                    onTap: () => _pages.jumpToPage(index),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
                child: MediaQuery.withClampedTextScaling(
                  maxScaleFactor: 1.3,
                  child: Row(
                    children: [
                      Expanded(
                        child: _DecideButton(
                          label: 'visit.drop'.tr(),
                          isSelected: !isKept,
                          onPressed: () => _decide(false),
                          background: tokens.inkBg3,
                          foreground: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _DecideButton(
                          label: 'visit.keep_it'.tr(),
                          isSelected: isKept,
                          onPressed: () => _decide(true),
                          background: tokens.accentOnDark,
                          foreground: tokens.onAccentOnDark,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Thumb extends StatelessWidget {
  const _Thumb({
    required this.photo,
    required this.isCurrent,
    required this.onTap,
  });

  final VisitPhoto photo;
  final bool isCurrent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: GestureDetector(
      onTap: onTap,
      child: Container(
        width: _VisitPhotosScreenState._thumbWidth,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isCurrent ? Colors.white : Colors.transparent,
            width: 2,
          ),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Opacity(
            opacity: isCurrent ? 1 : 0.45,
            child: VisitPhotoImage(photo),
          ),
        ),
      ),
    ),
  );
}

/// 目前的決定前面會有勾。
class _DecideButton extends StatelessWidget {
  const _DecideButton({
    required this.label,
    required this.isSelected,
    required this.onPressed,
    required this.background,
    required this.foreground,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onPressed;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) => Semantics(
    selected: isSelected,
    child: FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: background,
        foregroundColor: foreground,
        minimumSize: const Size.fromHeight(64),
        shape: const StadiumBorder(),
        textStyle: Theme.of(
          context,
        ).textTheme.labelLarge?.copyWith(fontSize: 19),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (isSelected) ...[
            const Icon(Icons.check, size: 22),
            const SizedBox(width: 8),
          ],
          Flexible(child: Text(label)),
        ],
      ),
    ),
  );
}
