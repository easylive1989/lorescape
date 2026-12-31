import 'package:context_app/features/settings/providers.dart';
import 'package:context_app/shared/widgets/lorescape/lorescape_widgets.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 語言用它自己的名字寫，看不懂現在畫面語言的人也找得到。
String languageName(Locale locale) =>
    locale.languageCode == 'en' ? 'English' : '繁體中文';

Future<void> showLanguagePanel(BuildContext context) => showPanel<void>(
  context: context,
  builder: (panel) => Consumer(
    builder: (_, ref, _) {
      final followsSystem = ref.watch(followsSystemLanguageProvider);
      Future<void> choose(Future<void> Function() change) async {
        Navigator.of(panel).pop();
        await change();
        ref.invalidate(followsSystemLanguageProvider);
      }

      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionTitle('settings.language'.tr(), bottom: 6),
          LineRow(
            title: 'settings.language_system'.tr(),
            hasDivider: false,
            isSelected: followsSystem,
            onTap: () => choose(() async {
              await context.resetLocale();
              // 上一步會順便把手機的語言存成使用者的選擇，這裡再拿掉。
              if (context.mounted) await context.deleteSaveLocale();
            }),
          ),
          for (final locale in context.supportedLocales)
            LineRow(
              title: languageName(locale),
              isSelected: !followsSystem && locale == context.locale,
              onTap: () => choose(() => context.setLocale(locale)),
            ),
        ],
      );
    },
  ),
);
