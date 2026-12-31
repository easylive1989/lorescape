import 'package:context_app/features/auth/providers.dart';
import 'package:context_app/features/onboarding/providers.dart';
import 'package:context_app/shared/widgets/lorescape/lorescape_widgets.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// 第一次打開：一張照片、一句話、一顆按鈕。
class OnboardingWelcomeScreen extends ConsumerWidget {
  const OnboardingWelcomeScreen({super.key});

  static const Color _shade = Color(0xFF0A0A1C);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    Future<void> signIn() async {
      final user = await showSignInPanel(context);
      if (user == null) return;
      // 用過的人不用再看一次權限說明；寫完後 router 會自己帶去首頁。
      await ref.read(onboardingControllerProvider.notifier).completeWelcome();
    }

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: _shade,
        body: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              'assets/images/onboarding/welcome.jpg',
              fit: BoxFit.cover,
              excludeFromSemantics: true,
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    _shade.withValues(alpha: 0.1),
                    _shade.withValues(alpha: 0.9),
                  ],
                  stops: const [0.3, 0.78],
                ),
              ),
            ),
            SafeArea(
              minimum: const EdgeInsets.fromLTRB(24, 24, 24, 20),
              child: Align(
                alignment: Alignment.bottomCenter,
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      PageTitle(
                        'onboarding.welcome_title'.tr(),
                        fontSize: 36,
                        color: Colors.white,
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'onboarding.welcome_body'.tr(),
                        style: const TextStyle(
                          fontSize: 17,
                          height: 1.7,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 24),
                      BigButton(
                        label: 'onboarding.start'.tr(),
                        icon: Icons.photo_camera_outlined,
                        kind: BigButtonKind.record,
                        onPressed: () =>
                            context.push('/onboarding/permissions'),
                      ),
                      const SizedBox(height: 6),
                      BigButton(
                        label: 'onboarding.sign_in'.tr(),
                        kind: BigButtonKind.text,
                        color: Colors.white,
                        onPressed: signIn,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
