import 'package:context_app/features/journey/providers.dart';
import 'package:context_app/features/sync/providers.dart';
import 'package:context_app/features/trip/providers.dart';
import 'package:context_app/features/visit/providers.dart';
import 'package:context_app/shared/widgets/lorescape/lorescape_widgets.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

/// 清掉這台手機上的副本。登出時刻意不刪（換回原帳號資料才還在），所以共用
/// 的手機要有地方一次清乾淨。
class ClearLocalDataRow extends ConsumerWidget {
  const ClearLocalDataRow({super.key, this.hasDivider = true});

  final bool hasDivider;

  Future<void> _clear(BuildContext context, WidgetRef ref) async {
    final confirmed = await confirmAction(
      context: context,
      title: 'settings.clear_title'.tr(),
      message: 'settings.clear_local_data_confirm'.tr(),
      confirmLabel: 'settings.clear_confirm'.tr(),
      cancelLabel: 'visit.keep'.tr(),
    );
    if (!confirmed) return;
    final currentTrip = ref.read(currentTripIdProvider.notifier);
    // 排在還沒寫完的紀錄後面，不然剛清掉又被寫回來。
    await ref.read(visitWriteQueueProvider).run(() async {
      for (final store in ref.read(localOwnershipStoresProvider)) {
        await store.clearAll();
      }
    });
    await currentTrip.clear();
    if (!context.mounted) return;
    ref.invalidate(myJourneyProvider);
    ref.invalidate(tripsProvider);
    ref.invalidate(visitsProvider);
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('settings.cleared'.tr())));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) => LineRow(
    key: const ValueKey('clear_local_data_row'),
    title: 'settings.clear_local_data'.tr(),
    subtitle: 'settings.clear_local_data_subtitle'.tr(),
    hasDivider: hasDivider,
    trailing: const NextHint(),
    onTap: () => _clear(context, ref),
  );
}

/// 申請刪除帳號。App 內沒有自助刪除，由我們收到表單後處理。
class DeleteAccountRow extends StatelessWidget {
  const DeleteAccountRow({super.key});

  static final Uri _form = Uri.parse(
    'https://docs.google.com/forms/d/e/'
    '1FAIpQLSfZIMLaBq5y_quj-E28Bx1dm9aW8XNk3BhvmP1ngLUchIgX3w/viewform',
  );

  @override
  Widget build(BuildContext context) => LineRow(
    key: const ValueKey('delete_account_row'),
    title: 'settings.delete_account'.tr(),
    subtitle: 'settings.delete_account_subtitle'.tr(),
    isDestructive: true,
    onTap: () => launchUrl(_form, mode: LaunchMode.externalApplication),
  );
}
