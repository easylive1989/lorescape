import 'package:context_app/app/config/lorescape_tokens.dart';
import 'package:context_app/shared/widgets/lorescape/buttons.dart';
import 'package:flutter/material.dart';

const Color _barrier = Color(0x8C080818);

/// 從底部跳出來的面板，兩個平台長得一樣。內容太長時自己會捲。
Future<T?> showPanel<T>({
  required BuildContext context,
  required WidgetBuilder builder,
}) => showModalBottomSheet<T>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  backgroundColor: context.tokens.sheet,
  barrierColor: _barrier,
  elevation: 0,
  shape: RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(
      top: Radius.circular(context.tokens.rXl),
    ),
  ),
  clipBehavior: Clip.antiAlias,
  builder: (context) => Padding(
    // 鍵盤打開時整個往上推。
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
    child: SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: 20),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: context.tokens.lineStrong,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            builder(context),
          ],
        ),
      ),
    ),
  ),
);

/// 面板與區塊的標題。
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.bottom = 14});

  final String text;
  final double bottom;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: bottom),
    child: Semantics(
      header: true,
      child: Text(
        text,
        style: TextStyle(
          fontSize: 19,
          height: 1.4,
          fontWeight: FontWeight.w700,
          color: context.tokens.ink,
        ),
      ),
    ),
  );
}

/// 不能復原的動作前問一次。按了 [confirmLabel] 才回傳 true。
Future<bool> confirmAction({
  required BuildContext context,
  required String title,
  required String message,
  required String confirmLabel,
  required String cancelLabel,
  bool isDestructive = true,
}) async =>
    await showDialog<bool>(
      context: context,
      barrierColor: _barrier,
      builder: (context) => Dialog(
        backgroundColor: context.tokens.sheet,
        insetPadding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(context.tokens.rXl),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 24,
                  height: 1.3,
                  fontWeight: FontWeight.w700,
                  color: context.tokens.ink,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                message,
                style: TextStyle(
                  fontSize: 15,
                  height: 1.7,
                  color: context.tokens.ink2,
                ),
              ),
              const SizedBox(height: 20),
              BigButton(
                label: confirmLabel,
                kind: isDestructive
                    ? BigButtonKind.destructive
                    : BigButtonKind.primary,
                onPressed: () => Navigator.of(context).pop(true),
              ),
              const SizedBox(height: 4),
              BigButton(
                label: cancelLabel,
                kind: BigButtonKind.text,
                onPressed: () => Navigator.of(context).pop(false),
              ),
            ],
          ),
        ),
      ),
    ) ??
    false;
