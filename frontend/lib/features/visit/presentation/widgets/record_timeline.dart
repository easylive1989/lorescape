import 'package:context_app/app/config/lorescape_tokens.dart';
import 'package:context_app/app/config/theme_config.dart';
import 'package:context_app/features/visit/domain/models/trip_record.dart';
import 'package:context_app/features/visit/domain/models/visit_photo.dart';
import 'package:context_app/features/visit/presentation/widgets/record_widgets.dart';
import 'package:context_app/features/visit/presentation/widgets/visit_photo_image.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

/// 時間軸上某一天的標題，例如「今天 12/31」。
class TimelineDayHeader extends StatelessWidget {
  const TimelineDayHeader({super.key, required this.label, required this.date});

  final String label;
  final DateTime date;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: '$label  ',
              style: TextStyle(fontWeight: FontWeight.w700, color: tokens.ink),
            ),
            TextSpan(
              text: '${date.month}/${date.day}',
              style: numeralStyle(fontSize: 15, color: tokens.ink2),
            ),
          ],
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 15),
        ),
      ),
    );
  }
}

/// 一個停點：左邊時間、中間的線、右邊內容。
class TimelineStop extends StatelessWidget {
  const TimelineStop({
    super.key,
    required this.stop,
    required this.onTap,
    required this.isLastOfDay,
    this.isFilled = false,
    this.children = const [],
  });

  final RecordStop stop;
  final VoidCallback onTap;

  /// 同一天的最後一個，下面不接線。
  final bool isLastOfDay;
  final bool isFilled;

  /// 地名下面的內容。
  final List<Widget> children;

  static const double _dot = 14;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final time = DateFormat('HH:mm').format(stop.time);
    return Stack(
      children: [
        if (!isLastOfDay)
          Positioned(
            left: 48 + 14 + _dot / 2 - 1,
            top: 14,
            bottom: 0,
            width: 2,
            child: ColoredBox(color: tokens.line),
          ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 48,
              child: Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  time,
                  // 欄寬是固定的。
                  textScaler: MediaQuery.textScalerOf(
                    context,
                  ).clamp(maxScaleFactor: 1.2),
                  textAlign: TextAlign.right,
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.visible,
                  style: numeralStyle(fontSize: 15, color: tokens.ink2),
                ),
              ),
            ),
            const SizedBox(width: 14),
            Container(
              margin: const EdgeInsets.only(top: 7),
              width: _dot,
              height: _dot,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isFilled ? tokens.clay : tokens.paper,
                border: Border.all(color: tokens.clay, width: 3),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(bottom: isLastOfDay ? 0 : 22),
                child: GestureDetector(
                  onTap: onTap,
                  behavior: HitTestBehavior.opaque,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Semantics(
                        button: true,
                        child: Text(
                          placeLabel(stop.name),
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(
                                fontSize: 19,
                                height: 1.45,
                                letterSpacing: 0,
                              ),
                        ),
                      ),
                      for (final child in children) ...[
                        const SizedBox(height: 8),
                        child,
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// 橫排的照片，最多三張；不足三張時維持同樣大小，不會撐成一大張。
class PhotoStrip extends StatelessWidget {
  const PhotoStrip({super.key, required this.photos});

  final List<VisitPhoto> photos;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 92,
    child: Row(
      children: [
        for (var i = 0; i < 3; i++) ...[
          if (i > 0) const SizedBox(width: 6),
          Expanded(
            child: i < photos.length
                ? RoundedPhoto(photos[i])
                : const SizedBox.shrink(),
          ),
        ],
      ],
    ),
  );
}

class RoundedPhoto extends StatelessWidget {
  const RoundedPhoto(this.photo, {super.key});

  final VisitPhoto photo;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(context.tokens.rImg),
    child: VisitPhotoImage(photo),
  );
}

/// 時間軸內的一行提示或動作，例如「幫你選好 5 張　看一下」。
class TimelineAction extends StatelessWidget {
  const TimelineAction({
    super.key,
    required this.label,
    required this.action,
    required this.onTap,
  });

  final String label;
  final String action;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    const style = TextStyle(fontSize: 15, fontWeight: FontWeight.w700);
    return Material(
      color: tokens.clayTint,
      shape: const StadiumBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: style.copyWith(color: tokens.ink),
                  ),
                ),
                const SizedBox(width: 8),
                Text(action, style: style.copyWith(color: tokens.clay)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
