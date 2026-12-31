import 'package:cached_network_image/cached_network_image.dart';
import 'package:context_app/app/config/lorescape_tokens.dart';
import 'package:context_app/features/visit/domain/models/trip_record.dart';
import 'package:context_app/features/visit/presentation/widgets/visit_photo_image.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// 「記下這裡」：全 App 唯一用強調色的按鈕。
class RecordHereButton extends StatelessWidget {
  const RecordHereButton({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return FilledButton.icon(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: tokens.record,
        foregroundColor: tokens.onRecord,
        minimumSize: const Size.fromHeight(68),
        shape: const StadiumBorder(),
        textStyle: Theme.of(
          context,
        ).textTheme.labelLarge?.copyWith(fontSize: 20, height: 1.3),
      ),
      icon: const Icon(Icons.photo_camera_outlined, size: 26),
      label: Text('visit.record_here'.tr()),
    );
  }
}

/// 疊在照片上的圓形或膠囊按鈕。
class PhotoOverlayButton extends StatelessWidget {
  const PhotoOverlayButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.label,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final String? label;

  static const Color _background = Color(0x9E0C0E18);

  @override
  Widget build(BuildContext context) {
    final label = this.label;
    return Opacity(
      opacity: onPressed == null ? 0.5 : 1,
      child: Tooltip(
        message: tooltip,
        child: Semantics(
          button: true,
          label: tooltip,
          excludeSemantics: true,
          child: Material(
            color: _background,
            shape: const StadiumBorder(),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onPressed,
              child: Container(
                height: 44,
                constraints: const BoxConstraints(minWidth: 44),
                padding: EdgeInsets.symmetric(
                  horizontal: label == null ? 0 : 18,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(icon, size: 22, color: Colors.white),
                    if (label != null) ...[
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 一趟旅程的代表畫面：最近留下的照片；沒拍照就用聽過的故事的配圖。
class TripCover extends StatelessWidget {
  const TripCover({super.key, required this.record});

  final TripRecord record;

  @override
  Widget build(BuildContext context) {
    final photo = record.keptPhotos.lastOrNull;
    if (photo != null) return VisitPhotoImage(photo);
    final imageUrl = record.stories
        .map((story) => story.place.imageUrl)
        .nonNulls
        .lastOrNull;
    if (imageUrl != null) return StoryImage(url: imageUrl);
    final tokens = context.tokens;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [tokens.inkBg3, LorescapeTokens.light.clay],
        ),
      ),
      child: const SizedBox.expand(),
    );
  }
}

class StoryImage extends StatelessWidget {
  const StoryImage({super.key, required this.url});

  final String url;

  @override
  Widget build(BuildContext context) {
    final placeholder = ColoredBox(
      color: context.tokens.paperSunk,
      child: const SizedBox.expand(),
    );
    return CachedNetworkImage(
      imageUrl: url,
      fit: BoxFit.cover,
      width: double.infinity,
      height: double.infinity,
      placeholder: (_, _) => placeholder,
      errorWidget: (_, _, _) => placeholder,
    );
  }
}

/// 滿版照片：上下加深，讓疊在上面的字和按鈕看得清楚；下緣接著圓角的內容區。
class PhotoHero extends StatelessWidget {
  const PhotoHero({
    super.key,
    required this.record,
    required this.height,
    required this.child,
  });

  final TripRecord record;
  final double height;

  /// 疊在照片左下的內容。
  final Widget child;

  static const double _sheetRadius = 28;
  static const Color _shade = Color(0xFF0A0A1C);

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    // 只在照片還墊在狀態列底下時用白字，捲過去就回到頁面自己的設定。
    value: SystemUiOverlayStyle.light,
    child: SizedBox(
      height: height,
      child: Stack(
        fit: StackFit.expand,
        children: [
          TripCover(record: record),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  _shade.withValues(alpha: 0.42),
                  _shade.withValues(alpha: 0),
                  _shade.withValues(alpha: 0),
                  _shade.withValues(alpha: 0.86),
                ],
                stops: const [0, 0.34, 0.42, 0.88],
              ),
            ),
          ),
          Align(
            alignment: Alignment.bottomLeft,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 48),
              // 高度是固定的，字放太大會蓋掉整張照片。
              child: MediaQuery.withClampedTextScaling(
                maxScaleFactor: 1.3,
                child: child,
              ),
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              height: _sheetRadius,
              decoration: BoxDecoration(
                color: context.tokens.paper,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(_sheetRadius),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

/// 一般底色的頁面，狀態列圖示該用的深淺。
SystemUiOverlayStyle statusBarStyleOf(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
    ? SystemUiOverlayStyle.light
    : SystemUiOverlayStyle.dark;

/// 還沒取名的地點用後備文字。
String placeLabel(String name) =>
    name.isEmpty ? 'visit.unnamed_place'.tr() : name;
