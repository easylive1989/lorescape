import 'package:context_app/app/config/lorescape_tokens.dart';
import 'package:context_app/app/config/theme_config.dart';
import 'package:flutter/material.dart';

/// 地圖上的編號圓點；選到的那個大一點。
class MapDot extends StatelessWidget {
  const MapDot(this.number, {super.key, this.isSelected = false});

  final int number;
  final bool isSelected;

  static double sizeOf({required bool isSelected}) => isSelected ? 40 : 32;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Container(
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: tokens.clay,
        border: Border.all(color: tokens.paper, width: 3),
      ),
      child: Text(
        '$number',
        textScaler: TextScaler.noScaling,
        style: numeralStyle(
          fontSize: isSelected ? 16 : 14,
          color: tokens.onClay,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

/// 地圖上「你在這裡」的點。
class HereDot extends StatelessWidget {
  const HereDot({super.key});

  static const double size = 44;

  @override
  Widget build(BuildContext context) {
    final color = context.tokens.clay;
    return Container(
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color.withValues(alpha: 0.2),
      ),
      child: Container(
        width: 18,
        height: 18,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: color,
          border: Border.all(color: Colors.white, width: 3),
        ),
      ),
    );
  }
}
