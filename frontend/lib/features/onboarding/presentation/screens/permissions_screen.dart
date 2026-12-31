import 'package:context_app/app/config/lorescape_tokens.dart';
import 'package:context_app/features/onboarding/providers.dart';
import 'package:context_app/features/visit/providers.dart';
import 'package:context_app/shared/widgets/lorescape/lorescape_widgets.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 系統跳出權限詢問之前，先說清楚要拿來做什麼。真正的詢問在打開相機時。
class PermissionsScreen extends ConsumerWidget {
  const PermissionsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // 寫完後 router 會自己離開這裡，不用另外導頁。
    Future<void> finish({required bool startsRecording}) {
      if (startsRecording) {
        ref.read(homeRequestProvider.notifier).state = HomeRequest.record;
      }
      return ref.read(onboardingControllerProvider.notifier).completeWelcome();
    }

    return PlainPage(
      isClose: true,
      horizontal: 24,
      bottom: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          BigButton(
            label: 'onboarding.allow'.tr(),
            onPressed: () => finish(startsRecording: true),
          ),
          const SizedBox(height: 4),
          BigButton(
            label: 'onboarding.not_now'.tr(),
            kind: BigButtonKind.text,
            onPressed: () => finish(startsRecording: false),
          ),
        ],
      ),
      children: [
        const SizedBox(height: 32),
        PageTitle('onboarding.permissions_title'.tr()),
        const SizedBox(height: 34),
        _Permission(
          icon: Icons.place_outlined,
          title: 'onboarding.location'.tr(),
          body: 'onboarding.location_body'.tr(),
        ),
        const SizedBox(height: 34),
        _Permission(
          icon: Icons.photo_camera_outlined,
          title: 'onboarding.camera'.tr(),
          body: 'onboarding.camera_body'.tr(),
        ),
        const SizedBox(height: 34),
        Text(
          'onboarding.without_permissions'.tr(),
          style: TextStyle(
            fontSize: 15,
            height: 1.7,
            color: context.tokens.ink2,
          ),
        ),
      ],
    );
  }
}

class _Permission extends StatelessWidget {
  const _Permission({
    required this.icon,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: tokens.clayTint,
          ),
          child: Icon(icon, size: 24, color: tokens.clay),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionTitle(title, bottom: 2),
              Text(
                body,
                style: TextStyle(fontSize: 15, height: 1.6, color: tokens.ink2),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
