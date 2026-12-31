import 'dart:io';

import 'package:context_app/app/config/lorescape_tokens.dart';
import 'package:context_app/features/visit/domain/models/visit_photo.dart';
import 'package:context_app/features/visit/providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 紀錄裡的一張照片，填滿給定的空間。
class VisitPhotoImage extends ConsumerStatefulWidget {
  const VisitPhotoImage(
    this.photo, {
    super.key,
    this.fit = BoxFit.cover,
    this.placeholderColor,
  });

  final VisitPhoto photo;
  final BoxFit fit;

  /// 檔案還沒讀到、或讀不到時的底色；預設跟著主題。
  final Color? placeholderColor;

  @override
  ConsumerState<VisitPhotoImage> createState() => _VisitPhotoImageState();
}

class _VisitPhotoImageState extends ConsumerState<VisitPhotoImage> {
  /// 找到過的檔案。照片備份完、路徑變了會重新查一次，這段時間畫面照舊。
  File? _file;

  @override
  void didUpdateWidget(VisitPhotoImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.photo.id != widget.photo.id) _file = null;
  }

  @override
  Widget build(BuildContext context) {
    final photo = widget.photo;
    final found = ref
        .watch(
          visitPhotoFileProvider((id: photo.id, remotePath: photo.remotePath)),
        )
        .valueOrNull;
    final file = _file = found ?? _file;
    final placeholder = ColoredBox(
      color: widget.placeholderColor ?? context.tokens.paperSunk,
      child: const SizedBox.expand(),
    );
    if (file == null) return placeholder;
    return LayoutBuilder(
      builder: (context, constraints) => Image.file(
        file,
        fit: widget.fit,
        width: double.infinity,
        height: double.infinity,
        // 相機原圖動輒上千萬畫素，照顯示大小解碼就好。直式照片填滿橫式框時
        // 高度會被裁掉，所以依寬度給即可。
        cacheWidth: constraints.maxWidth.isFinite
            ? (constraints.maxWidth * MediaQuery.devicePixelRatioOf(context))
                  .ceil()
            : null,
        gaplessPlayback: true,
        errorBuilder: (_, _, _) => placeholder,
      ),
    );
  }
}
