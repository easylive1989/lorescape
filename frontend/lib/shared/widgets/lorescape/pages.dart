import 'package:context_app/app/config/lorescape_tokens.dart';
import 'package:context_app/shared/widgets/lorescape/buttons.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// 一般底色的頁面，狀態列圖示該用的深淺。
SystemUiOverlayStyle statusBarStyleOf(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
    ? SystemUiOverlayStyle.light
    : SystemUiOverlayStyle.dark;

/// 頁面最上面那一排按鈕：左邊離開，右邊動作。
class TopButtons extends StatelessWidget {
  const TopButtons({
    super.key,
    this.leading,
    this.middle,
    this.actions = const [],
  });

  final Widget? leading;
  final Widget? middle;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => SafeArea(
    bottom: false,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Row(
        children: [
          ?leading,
          if (middle != null)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: middle,
              ),
            ),
          if (middle == null)
            Expanded(
              child: SizedBox(
                height: 44,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  spacing: 10,
                  children: [
                    for (final action in actions) Flexible(child: action),
                  ],
                ),
              ),
            )
          else
            for (final (index, action) in actions.indexed) ...[
              if (index > 0) const SizedBox(width: 10),
              action,
            ],
        ],
      ),
    ),
  );
}

/// 返回上一頁；沒有上一頁（例如從通知打開）時回首頁由呼叫端決定。
class BackRoundButton extends StatelessWidget {
  const BackRoundButton({
    super.key,
    this.onPhoto = false,
    this.isClose = false,
    this.onPressed,
  });

  final bool onPhoto;
  final bool isClose;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => RoundButton(
    icon: isClose ? Icons.close : Icons.arrow_back,
    tooltip: isClose ? 'visit.close'.tr() : 'visit.back'.tr(),
    onPhoto: onPhoto,
    onPressed: onPressed ?? () => Navigator.of(context).maybePop(),
  );
}

/// 沒有大照片的頁面：上面返回，接著大標題與內容，底部可以固定按鈕。
class PlainPage extends StatelessWidget {
  const PlainPage({
    super.key,
    required this.children,
    this.title,
    this.subtitle,
    this.isClose = false,
    this.onBack,
    this.middle,
    this.actions = const [],
    this.bottom,
    this.horizontal = 20,
    this.controller,
  });

  final String? title;
  final String? subtitle;
  final bool isClose;
  final VoidCallback? onBack;
  final Widget? middle;
  final List<Widget> actions;
  final List<Widget> children;

  /// 固定在底部的按鈕，自己不會捲走。
  final Widget? bottom;
  final double horizontal;
  final ScrollController? controller;

  @override
  Widget build(BuildContext context) {
    final title = this.title;
    final subtitle = this.subtitle;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: statusBarStyleOf(context),
      child: Scaffold(
        body: Column(
          children: [
            TopButtons(
              leading: BackRoundButton(isClose: isClose, onPressed: onBack),
              middle: middle,
              actions: actions,
            ),
            Expanded(
              child: ListView(
                controller: controller,
                padding: EdgeInsets.fromLTRB(
                  horizontal,
                  8,
                  horizontal,
                  bottom == null
                      ? MediaQuery.paddingOf(context).bottom + 32
                      : 24,
                ),
                children: [
                  if (title != null) PageTitle(title),
                  if (subtitle != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        subtitle,
                        style: TextStyle(
                          fontSize: 15,
                          height: 1.6,
                          color: context.tokens.ink2,
                        ),
                      ),
                    ),
                  if (title != null || subtitle != null)
                    const SizedBox(height: 16),
                  ...children,
                ],
              ),
            ),
          ],
        ),
        bottomNavigationBar: bottom == null ? null : BottomActions([bottom!]),
      ),
    );
  }
}

class PageTitle extends StatelessWidget {
  const PageTitle(this.text, {super.key, this.fontSize = 30, this.color});

  final String text;
  final double fontSize;
  final Color? color;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(
      text,
      style: Theme.of(context).textTheme.displayMedium?.copyWith(
        fontSize: fontSize,
        height: 1.3,
        letterSpacing: 0,
        color: color,
      ),
    ),
  );
}

/// 固定在畫面底部的按鈕區。
class BottomActions extends StatelessWidget {
  const BottomActions(this.children, {super.key});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: context.tokens.paper,
    child: SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(20, 12, 20, 16),
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.5,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (index, child) in children.indexed) ...[
              if (index > 0) const SizedBox(height: 4),
              child,
            ],
          ],
        ),
      ),
    ),
  );
}

/// 滿版照片：上下加深，讓疊在上面的字和按鈕看得清楚；下緣接著圓角的內容區。
class PhotoHero extends StatelessWidget {
  const PhotoHero({
    super.key,
    required this.image,
    required this.height,
    required this.child,
    this.hasPanel = true,
  });

  final Widget image;
  final double height;

  /// 疊在照片左下的內容。
  final Widget child;

  /// 下緣要不要蓋上內容區的圓角。
  final bool hasPanel;

  static const double panelRadius = 28;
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
          image,
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  _shade.withValues(alpha: 0.6),
                  _shade.withValues(alpha: 0.1),
                  _shade.withValues(alpha: 0.12),
                  _shade.withValues(alpha: 0.88),
                ],
                stops: const [0, 0.36, 0.46, 0.86],
              ),
            ),
          ),
          Align(
            alignment: Alignment.bottomLeft,
            child: Padding(
              padding: EdgeInsets.fromLTRB(24, 0, 24, hasPanel ? 48 : 24),
              // 高度是固定的，字放太大會蓋掉整張照片。
              child: MediaQuery.withClampedTextScaling(
                maxScaleFactor: 1.3,
                child: DefaultTextStyle.merge(
                  style: const TextStyle(
                    fontSize: 15,
                    height: 1.5,
                    color: Colors.white,
                  ),
                  child: child,
                ),
              ),
            ),
          ),
          if (hasPanel)
            Align(
              alignment: Alignment.bottomCenter,
              child: Container(
                height: panelRadius,
                decoration: BoxDecoration(
                  color: context.tokens.paper,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(panelRadius),
                  ),
                ),
              ),
            ),
        ],
      ),
    ),
  );
}

/// 地圖在上、內容在下的頁面，兩者之間的圓角交界。放在地圖區塊的最底層。
class PanelEdge extends StatelessWidget {
  const PanelEdge({super.key});

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.bottomCenter,
    child: IgnorePointer(
      child: Container(
        height: PhotoHero.panelRadius,
        decoration: BoxDecoration(
          color: context.tokens.paper,
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(PhotoHero.panelRadius),
          ),
        ),
      ),
    ),
  );
}
