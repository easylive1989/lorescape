import 'package:context_app/app/config/lorescape_tokens.dart';
import 'package:flutter/material.dart';

/// 清單裡的一列：圖示、標題、說明，右邊放箭頭、開關或勾選。
class LineRow extends StatelessWidget {
  const LineRow({
    super.key,
    required this.title,
    this.subtitle,
    this.icon,
    this.trailing,
    this.onTap,
    this.hasDivider = true,
    this.isDestructive = false,
    this.isSelected,
  });

  final String title;
  final String? subtitle;
  final IconData? icon;
  final Widget? trailing;
  final VoidCallback? onTap;

  /// 上面那條分隔線；一組裡的第一列不要。
  final bool hasDivider;
  final bool isDestructive;

  /// 單選或複選的列；不為 null 時右邊自動放勾選圈。
  final bool? isSelected;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final color = isDestructive ? tokens.danger : tokens.ink;
    final subtitle = this.subtitle;
    final isSelected = this.isSelected;
    final trailing =
        this.trailing ?? (isSelected == null ? null : CheckMark(isSelected));
    return MergeSemantics(
      child: Semantics(
        button: onTap != null,
        selected: isSelected,
        child: InkWell(
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 60),
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: hasDivider
                ? BoxDecoration(
                    border: Border(top: BorderSide(color: tokens.line)),
                  )
                : null,
            child: Row(
              children: [
                if (icon != null) ...[
                  Icon(
                    icon,
                    size: 22,
                    color: isDestructive ? tokens.danger : tokens.clay,
                  ),
                  const SizedBox(width: 14),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: 17,
                          height: 1.4,
                          fontWeight: FontWeight.w700,
                          color: color,
                        ),
                      ),
                      if (subtitle != null && subtitle.isNotEmpty)
                        Text(
                          subtitle,
                          style: TextStyle(
                            fontSize: 14,
                            height: 1.5,
                            color: tokens.ink2,
                          ),
                        ),
                    ],
                  ),
                ),
                if (trailing != null) ...[
                  const SizedBox(width: 12),
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: MediaQuery.sizeOf(context).width * 0.4,
                    ),
                    child: trailing,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 列尾的箭頭，前面可以帶目前的值。
class NextHint extends StatelessWidget {
  const NextHint([this.value, Key? key]) : super(key: key);

  final String? value;

  @override
  Widget build(BuildContext context) {
    final color = context.tokens.ink2;
    final value = this.value;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (value != null)
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: TextStyle(fontSize: 15, height: 1.4, color: color),
            ),
          ),
        const SizedBox(width: 4),
        Icon(Icons.chevron_right, size: 22, color: color),
      ],
    );
  }
}

/// 圓形的勾選。
class CheckMark extends StatelessWidget {
  const CheckMark(this.isOn, {super.key});

  final bool isOn;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Container(
      width: 26,
      height: 26,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: isOn ? tokens.clay : null,
        border: Border.all(
          color: isOn ? tokens.clay : tokens.lineStrong,
          width: 2,
        ),
      ),
      child: isOn ? Icon(Icons.check, size: 16, color: tokens.onClay) : null,
    );
  }
}

/// 開關，顏色跟著設計走。
class LineSwitch extends StatelessWidget {
  const LineSwitch({super.key, required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Switch(
      value: value,
      onChanged: onChanged,
      activeThumbColor: tokens.onClay,
      activeTrackColor: tokens.clay,
      inactiveThumbColor: tokens.paper,
      inactiveTrackColor: tokens.lineStrong,
      trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
    );
  }
}

/// 圍住幾列的卡片。
class RowCard extends StatelessWidget {
  const RowCard({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Material(
    color: context.tokens.paperRaised,
    borderRadius: BorderRadius.circular(context.tokens.rLg),
    clipBehavior: Clip.antiAlias,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Column(children: children),
    ),
  );
}

/// 淡品牌色的卡片，放一頁裡最想讓人看到的那一件事。
class TintCard extends StatelessWidget {
  const TintCard({super.key, required this.children, this.onTap});

  final List<Widget> children;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: context.tokens.clayTint,
    borderRadius: BorderRadius.circular(context.tokens.rLg),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      ),
    ),
  );
}
