import 'package:context_app/app/config/lorescape_tokens.dart';
import 'package:flutter/material.dart';

/// 按鈕的份量。一個畫面最多一個 [primary]（或 [record]）。
enum BigButtonKind {
  primary,
  tint,

  /// 強調色，只給「記下」用。
  record,

  /// 沒有底色，用在「先不要」這類退路。
  text,
  destructive,
}

/// 滿寬的大按鈕。
class BigButton extends StatelessWidget {
  const BigButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.kind = BigButtonKind.primary,
    this.icon,
    this.isBusy = false,
    this.color,
  });

  final String label;
  final VoidCallback? onPressed;
  final BigButtonKind kind;
  final IconData? icon;

  /// 忙的時候換成轉圈，而且不能再按。
  final bool isBusy;

  /// 蓋掉文字色，給疊在照片上的文字按鈕用。
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final (background, foreground) = switch (kind) {
      BigButtonKind.primary => (tokens.clay, tokens.onClay),
      BigButtonKind.tint => (tokens.clayTint, tokens.ink),
      BigButtonKind.record => (tokens.record, tokens.onRecord),
      BigButtonKind.text => (Colors.transparent, tokens.clay),
      BigButtonKind.destructive => (const Color(0xFFB3261E), Colors.white),
    };
    final color = this.color ?? foreground;
    return FilledButton(
      onPressed: isBusy ? null : onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: background,
        foregroundColor: color,
        disabledBackgroundColor: kind == BigButtonKind.text
            ? Colors.transparent
            : background.withValues(alpha: 0.45),
        disabledForegroundColor: color.withValues(alpha: 0.7),
        elevation: 0,
        minimumSize: Size.fromHeight(kind == BigButtonKind.text ? 48 : 56),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        shape: const StadiumBorder(),
        textStyle: Theme.of(context).textTheme.labelLarge?.copyWith(
          fontSize: 17,
          fontWeight: FontWeight.w700,
          height: 1.3,
        ),
      ),
      child: isBusy
          ? SizedBox.square(
              dimension: 22,
              child: CircularProgressIndicator(strokeWidth: 2.5, color: color),
            )
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 22),
                  const SizedBox(width: 8),
                ],
                Flexible(child: Text(label, textAlign: TextAlign.center)),
              ],
            ),
    );
  }
}

/// 頁面上方的圓形或膠囊按鈕。
///
/// 疊在照片或地圖上時用深色半透明底（[onPhoto]），一般頁面用區塊底色。
class RoundButton extends StatelessWidget {
  const RoundButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.label,
    this.onPhoto = false,
    this.background,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  /// 有字的話變成膠囊。
  final String? label;
  final bool onPhoto;
  final Color? background;

  static const Color _photoBackground = Color(0x9E0C0E18);

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final label = this.label;
    final color = onPhoto ? Colors.white : tokens.ink;
    return Opacity(
      opacity: onPressed == null ? 0.5 : 1,
      child: Tooltip(
        message: tooltip,
        child: Semantics(
          button: true,
          enabled: onPressed != null,
          label: tooltip,
          onTap: onPressed,
          excludeSemantics: true,
          child: Material(
            color:
                background ?? (onPhoto ? _photoBackground : tokens.paperSunk),
            shape: const StadiumBorder(),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onPressed,
              child: Container(
                height: 44,
                constraints: const BoxConstraints(minWidth: 44),
                padding: EdgeInsets.symmetric(
                  horizontal: label == null ? 0 : 16,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(icon, size: 22, color: color),
                    if (label != null) ...[
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textScaler: MediaQuery.textScalerOf(
                            context,
                          ).clamp(maxScaleFactor: 1.3),
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: color,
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
