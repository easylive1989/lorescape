import 'package:context_app/app/config/lorescape_tokens.dart';
import 'package:context_app/features/settings/providers.dart';
import 'package:context_app/features/sync/providers.dart';
import 'package:context_app/features/visit/domain/models/visit.dart';
import 'package:context_app/features/visit/providers.dart';
import 'package:context_app/shared/widgets/lorescape/lorescape_widgets.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 備份到哪了。同步失敗都只寫進 log，使用者只能從這裡知道。
class BackupStatusCard extends ConsumerWidget {
  const BackupStatusCard({super.key, this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final visits = ref.watch(visitsProvider).valueOrNull ?? const <Visit>[];
    final photos = [for (final visit in visits) ...visit.keptPhotos];
    final waiting = photos.where((photo) => photo.remotePath == null).length;
    final status = ref.watch(syncStatusProvider);
    final hasFailed = status != null && !status.isHealthy;
    final waitsForWifi =
        ref.watch(wifiOnlyUploadProvider) &&
        !(ref.watch(isOnWifiProvider).valueOrNull ?? false);
    final summary = 'visit.summary'.tr(
      namedArgs: {'places': '${visits.length}', 'photos': '${photos.length}'},
    );
    final String title;
    final String detail;
    if (hasFailed) {
      title = 'settings.backup_incomplete'.tr();
      detail = 'settings.backup_incomplete_body'.tr();
    } else if (waiting > 0) {
      title = 'settings.backup_waiting'.tr(args: ['$waiting']);
      detail =
          (waitsForWifi
                  ? 'settings.backup_waiting_wifi'
                  : 'settings.backup_waiting_body')
              .tr();
    } else {
      title = 'settings.backup_done'.tr();
      detail = status == null
          ? summary
          : [summary, _ago(status.finishedAt)].join('visit.comma'.tr());
    }
    return TintCard(
      onTap: onTap,
      children: [
        Row(
          children: [
            Icon(
              hasFailed
                  ? Icons.cloud_off_outlined
                  : waiting > 0
                  ? Icons.cloud_upload_outlined
                  : Icons.cloud_done_outlined,
              size: 30,
              color: context.tokens.clay,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SectionTitle(title, bottom: 0),
                  Text(
                    detail,
                    style: TextStyle(
                      fontSize: 15,
                      height: 1.5,
                      color: context.tokens.ink2,
                    ),
                  ),
                ],
              ),
            ),
            if (onTap != null) const NextHint(),
          ],
        ),
      ],
    );
  }

  static String _ago(DateTime time) {
    final minutes = DateTime.now().difference(time).inMinutes;
    if (minutes < 1) return 'settings.just_now'.tr();
    if (minutes < 60) return 'settings.minutes_ago'.tr(args: ['$minutes']);
    return 'settings.hours_ago'.tr(args: ['${minutes ~/ 60}']);
  }
}
