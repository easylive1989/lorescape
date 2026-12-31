import 'package:context_app/app/config/lorescape_tokens.dart';
import 'package:context_app/shared/widgets/lorescape/lorescape_widgets.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

/// 做故事的進度：做完的打勾，正在做的轉圈，還沒做的空著。
class StoryMaking extends StatelessWidget {
  const StoryMaking({super.key, required this.steps, required this.current});

  final List<String> steps;

  /// 正在做第幾步。
  final int current;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Semantics(
      liveRegion: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final (index, step) in steps.indexed)
            Padding(
              padding: const EdgeInsets.only(bottom: 22),
              child: Row(
                children: [
                  if (index < current)
                    const CheckMark(true)
                  else
                    SizedBox.square(
                      dimension: 26,
                      child: CircularProgressIndicator(
                        value: index == current ? null : 1,
                        strokeWidth: 3,
                        color: index == current ? tokens.clay : tokens.line,
                        backgroundColor: index == current
                            ? tokens.clayTint
                            : null,
                      ),
                    ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      step.tr(),
                      style: TextStyle(
                        fontSize: 19,
                        height: 1.4,
                        fontWeight: FontWeight.w700,
                        color: index <= current ? tokens.ink : tokens.ink2,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
