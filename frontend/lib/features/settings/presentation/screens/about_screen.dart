import 'package:context_app/app/config/legal_urls.dart';
import 'package:context_app/features/analytics/providers.dart';
import 'package:context_app/features/auth/providers.dart';
import 'package:context_app/features/settings/presentation/widgets/account_actions.dart';
import 'package:context_app/shared/widgets/lorescape/lorescape_widgets.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

/// 關於與隱私：使用統計、條款、地圖資料來源。
class AboutScreen extends ConsumerWidget {
  const AboutScreen({super.key});

  static Future<void> _open(String url) =>
      launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sharesUsage = ref.watch(analyticsConsentProvider).valueOrNull ?? true;
    final setSharesUsage = ref
        .read(analyticsConsentProvider.notifier)
        .setEnabled;
    return PlainPage(
      title: 'settings.about'.tr(),
      children: [
        RowCard(
          children: [
            LineRow(
              title: 'settings.analytics_consent.title'.tr(),
              subtitle: 'settings.analytics_consent.subtitle'.tr(),
              hasDivider: false,
              trailing: LineSwitch(
                value: sharesUsage,
                onChanged: setSharesUsage,
              ),
              onTap: () => setSharesUsage(!sharesUsage),
            ),
          ],
        ),
        const SizedBox(height: 16),
        RowCard(
          children: [
            LineRow(
              title: 'subscription.terms'.tr(),
              hasDivider: false,
              trailing: const NextHint(),
              onTap: () => _open(LegalUrls.termsOfUse),
            ),
            LineRow(
              title: 'subscription.privacy'.tr(),
              trailing: const NextHint(),
              onTap: () => _open(LegalUrls.privacyPolicy),
            ),
            // 授權義務，不是裝飾：地圖出處要讓人找得到，見 ADR 0005。
            LineRow(
              key: const Key('settings-map-source'),
              title: 'settings_map.source_title'.tr(),
              subtitle: 'settings_map.source_body'.tr(),
              trailing: const NextHint(),
              onTap: () => _open('https://www.openstreetmap.org/copyright'),
            ),
          ],
        ),
        // 沒登入的人看不到「帳號與備份」，但手機上的資料和匿名帳號一樣要能刪。
        if (ref.watch(signedInUserProvider) == null) ...[
          const SizedBox(height: 16),
          const RowCard(
            children: [
              ClearLocalDataRow(hasDivider: false),
              DeleteAccountRow(),
            ],
          ),
        ],
      ],
    );
  }
}
