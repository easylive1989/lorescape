import 'package:context_app/app/config/lorescape_tokens.dart';
import 'package:context_app/features/auth/providers.dart';
import 'package:context_app/features/settings/presentation/widgets/backup_status_card.dart';
import 'package:context_app/features/settings/presentation/widgets/language_panel.dart';
import 'package:context_app/features/settings/providers.dart';
import 'package:context_app/features/subscription/providers.dart';
import 'package:context_app/features/visit/providers.dart';
import 'package:context_app/shared/widgets/lorescape/lorescape_widgets.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// 「我的」：備份、故事方案與幾個設定。
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  Future<void> _setReminder(
    BuildContext context,
    WidgetRef ref,
    bool isOn,
  ) async {
    final preference = ref.read(photoReminderEnabledProvider.notifier);
    final messenger = ScaffoldMessenger.of(context);
    if (isOn && !await ref.read(photoReminderProvider).requestPermission()) {
      messenger.showSnackBar(
        SnackBar(content: Text('settings.reminder_denied'.tr())),
      );
      return;
    }
    await preference.set(isOn);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isPremium = ref.watch(isPremiumProvider);
    final hasReminder = ref.watch(photoReminderEnabledProvider);
    final followsSystem = ref.watch(followsSystemLanguageProvider);
    return PlainPage(
      title: 'settings.title'.tr(),
      children: [
        if (ref.watch(signedInUserProvider) == null)
          const _SignInCard()
        else
          BackupStatusCard(onTap: () => context.push('/settings/account')),
        const SizedBox(height: 16),
        RowCard(
          children: [
            LineRow(
              icon: Icons.headphones_outlined,
              title: 'settings.plan'.tr(),
              hasDivider: false,
              trailing: isPremium
                  ? Text(
                      'settings.plan_unlimited'.tr(),
                      style: TextStyle(
                        fontSize: 15,
                        color: context.tokens.ink2,
                      ),
                    )
                  : NextHint('settings.plan_free'.tr()),
              // 訂閱中的人不該再看到推銷，也不該重複買。
              onTap: isPremium ? null : () => context.push('/subscription'),
            ),
            LineRow(
              icon: Icons.photo_library_outlined,
              title: 'settings.reminder'.tr(),
              subtitle: 'settings.reminder_body'.tr(),
              trailing: LineSwitch(
                value: hasReminder,
                onChanged: (isOn) => _setReminder(context, ref, isOn),
              ),
              onTap: () => _setReminder(context, ref, !hasReminder),
            ),
          ],
        ),
        const SizedBox(height: 16),
        RowCard(
          children: [
            LineRow(
              icon: Icons.language,
              title: 'settings.language'.tr(),
              hasDivider: false,
              trailing: NextHint(
                followsSystem
                    ? 'settings.language_system'.tr()
                    : languageName(context.locale),
              ),
              onTap: () => showLanguagePanel(context),
            ),
            LineRow(
              icon: Icons.info_outline,
              title: 'settings.about'.tr(),
              subtitle: 'settings.about_body'.tr(),
              trailing: const NextHint(),
              onTap: () => context.push('/settings/about'),
            ),
          ],
        ),
        const SizedBox(height: 24),
        Text(
          'Lorescape ${ref.watch(appVersionStringProvider).valueOrNull ?? ''}',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 13, color: context.tokens.ink2),
        ),
      ],
    );
  }
}

/// 還沒登入時，先講清楚資料只在這台手機上。
class _SignInCard extends StatelessWidget {
  const _SignInCard();

  @override
  Widget build(BuildContext context) => TintCard(
    children: [
      Row(
        children: [
          Icon(Icons.cloud_outlined, size: 24, color: context.tokens.clay),
          const SizedBox(width: 10),
          Expanded(child: SectionTitle('settings.local_only'.tr(), bottom: 0)),
        ],
      ),
      const SizedBox(height: 4),
      Text(
        'settings.local_only_body'.tr(),
        style: TextStyle(fontSize: 15, height: 1.6, color: context.tokens.ink2),
      ),
      const SizedBox(height: 14),
      BigButton(
        label: 'settings.sign_in_backup'.tr(),
        onPressed: () => showSignInPanel(context),
      ),
    ],
  );
}
