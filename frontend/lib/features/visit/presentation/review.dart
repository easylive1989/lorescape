import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

/// 旅程結束後一個地點接一個地點整理的進度。
class ReviewProgress {
  const ReviewProgress({
    required this.tripId,
    required this.visitIds,
    required this.index,
  });

  final String tripId;
  final List<String> visitIds;
  final int index;

  bool get isLast => index == visitIds.length - 1;
}

/// 從第 [index] 個地點開始整理。[replace] 是整理完一個、換下一個。
void openReview(
  BuildContext context, {
  required String tripId,
  required List<String> visitIds,
  int index = 0,
  bool replace = false,
}) {
  final location = '/visit/${visitIds[index]}';
  final progress = ReviewProgress(
    tripId: tripId,
    visitIds: visitIds,
    index: index,
  );
  replace
      ? context.pushReplacement(location, extra: progress)
      : context.push(location, extra: progress);
}
