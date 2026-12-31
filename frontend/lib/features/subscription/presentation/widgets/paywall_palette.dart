import 'package:context_app/app/config/lorescape_tokens.dart';
import 'package:flutter/material.dart';

/// Resolved colours for the immersive (always-dark) paywall.
///
/// The paywall stays dark regardless of the app's light theme, so its colours
/// are a projection of [LorescapeTokens] via [BuildContext.tokens], which
/// supplies [LorescapeTokens.fallback] when the extension is absent (e.g.
/// widget tests). The accent is `tokens.accentOnDark`. [lineDark] is paywall-specific and not a token.
class PaywallPalette {
  const PaywallPalette({
    required this.inkBg,
    required this.inkBgLift,
    required this.clay,
    required this.onClay,
    required this.onDark,
    required this.onDark2,
    required this.onDark3,
    required this.lineDark,
    required this.rLg,
  });

  final Color inkBg;

  /// 頂端漸層較亮的那一端。
  final Color inkBgLift;
  final Color clay;
  final Color onClay;
  final Color onDark;
  final Color onDark2;
  final Color onDark3;
  final Color lineDark;
  final double rLg;

  /// Faint clay wash used as the selected plan card fill.
  Color get claySelected => clay.withValues(alpha: 0.12);

  /// Translucent surface used by the "最划算" badge.
  Color get badgeSurface => onDark.withValues(alpha: 0.12);

  factory PaywallPalette.of(BuildContext context) {
    final t = context.tokens;
    return PaywallPalette(
      // 訂閱頁兩個主題長一樣，一律取淺色主題那組深底。
      inkBg: LorescapeTokens.light.inkBg,
      inkBgLift: LorescapeTokens.light.inkBg3,
      clay: t.accentOnDark,
      onClay: t.onAccentOnDark,
      onDark: t.onDark,
      onDark2: t.onDark2,
      onDark3: t.onDark3,
      lineDark: const Color(0x1FF1F1FC),
      rLg: t.rLg,
    );
  }
}
