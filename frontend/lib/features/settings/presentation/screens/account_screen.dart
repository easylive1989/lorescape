import 'package:context_app/features/auth/providers.dart';
import 'package:context_app/features/settings/presentation/widgets/account_actions.dart';
import 'package:context_app/features/settings/presentation/widgets/backup_status_card.dart';
import 'package:context_app/features/settings/providers.dart';
import 'package:context_app/shared/widgets/lorescape/lorescape_widgets.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 帳號與備份，登入後才進得來。
class AccountScreen extends ConsumerWidget {
  const AccountScreen({super.key});

  Future<void> _signOut(BuildContext context, WidgetRef ref) async {
    final confirmed = await confirmAction(
      context: context,
      title: 'settings.sign_out_title'.tr(),
      message: 'settings.sign_out_body'.tr(),
      confirmLabel: 'settings.sign_out'.tr(),
      cancelLabel: 'settings.stay'.tr(),
      isDestructive: false,
    );
    if (!confirmed || !context.mounted) return;
    final navigator = Navigator.of(context);
    await ref.read(authServiceProvider).signOut();
    if (navigator.mounted) await navigator.maybePop();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(signedInUserProvider);
    final isWifiOnly = ref.watch(wifiOnlyUploadProvider);
    final setWifiOnly = ref.read(wifiOnlyUploadProvider.notifier).set;
    return PlainPage(
      title: 'settings.account'.tr(),
      subtitle: user?.email ?? user?.displayName,
      children: [
        const BackupStatusCard(),
        const SizedBox(height: 16),
        RowCard(
          children: [
            LineRow(
              title: 'settings.wifi_only'.tr(),
              subtitle: 'settings.wifi_only_body'.tr(),
              hasDivider: false,
              trailing: LineSwitch(value: isWifiOnly, onChanged: setWifiOnly),
              onTap: () => setWifiOnly(!isWifiOnly),
            ),
            const ClearLocalDataRow(),
          ],
        ),
        const SizedBox(height: 16),
        RowCard(
          children: [
            LineRow(
              title: 'settings.sign_out'.tr(),
              hasDivider: false,
              onTap: () => _signOut(context, ref),
            ),
            const DeleteAccountRow(),
          ],
        ),
      ],
    );
  }
}
