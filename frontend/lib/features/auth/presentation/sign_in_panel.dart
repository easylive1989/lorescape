import 'package:context_app/app/config/legal_urls.dart';
import 'package:context_app/app/config/lorescape_tokens.dart';
import 'package:context_app/features/auth/domain/models/auth_user.dart';
import 'package:context_app/features/auth/domain/services/auth_service.dart';
import 'package:context_app/features/auth/providers.dart';
import 'package:context_app/shared/widgets/lorescape/lorescape_widgets.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

/// 請使用者登入，全 App 共用這一個面板。登入成功回傳帳號，不登入回傳 null。
///
/// [message] 說明為什麼現在要登入；不給就講備份的好處。
Future<AuthUser?> showSignInPanel(BuildContext context, {String? message}) =>
    showPanel<AuthUser>(
      context: context,
      builder: (_) => _SignIn(message: message),
    );

class _SignIn extends ConsumerStatefulWidget {
  const _SignIn({this.message});

  final String? message;

  @override
  ConsumerState<_SignIn> createState() => _SignInState();
}

class _SignInState extends ConsumerState<_SignIn> {
  bool _isBusy = false;
  bool _hasFailed = false;

  Future<void> _signIn(Future<AuthUser> Function() signIn) async {
    setState(() {
      _isBusy = true;
      _hasFailed = false;
    });
    try {
      final user = await signIn();
      if (mounted) Navigator.of(context).pop(user);
    } on AuthCancelledException {
      // 自己取消的，留在原地就好。
    } catch (_) {
      _hasFailed = true;
    }
    if (mounted) setState(() => _isBusy = false);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final service = ref.read(authServiceProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PageTitle('auth.panel_title'.tr(), fontSize: 24),
        const SizedBox(height: 8),
        Text(
          widget.message ?? 'auth.panel_body'.tr(),
          style: TextStyle(fontSize: 15, height: 1.7, color: tokens.ink2),
        ),
        const SizedBox(height: 20),
        _ProviderButton(
          key: const ValueKey('sign_in_apple'),
          icon: Icon(Icons.apple, size: 26, color: tokens.ink),
          label: 'settings.sign_in_apple'.tr(),
          onPressed: _isBusy ? null : () => _signIn(service.signInWithApple),
        ),
        const SizedBox(height: 10),
        _ProviderButton(
          key: const ValueKey('sign_in_google'),
          icon: Image.asset(
            'assets/images/google_logo.png',
            width: 20,
            height: 20,
          ),
          label: 'settings.sign_in_google'.tr(),
          onPressed: _isBusy ? null : () => _signIn(service.signInWithGoogle),
        ),
        if (_hasFailed)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(
              'settings.sign_in_failed'.tr(),
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 15, color: tokens.danger),
            ),
          ),
        const SizedBox(height: 6),
        BigButton(
          label: 'auth.not_now'.tr(),
          kind: BigButtonKind.text,
          onPressed: () => Navigator.of(context).pop(),
        ),
        const _Agreement(),
      ],
    );
  }
}

class _ProviderButton extends StatelessWidget {
  const _ProviderButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final Widget icon;
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: icon,
      label: Text(label),
      style: OutlinedButton.styleFrom(
        backgroundColor: tokens.paperRaised,
        foregroundColor: tokens.ink,
        side: BorderSide(color: tokens.lineStrong),
        shape: const StadiumBorder(),
        minimumSize: const Size.fromHeight(56),
        textStyle: Theme.of(context).textTheme.labelLarge?.copyWith(
          fontSize: 17,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _Agreement extends StatelessWidget {
  const _Agreement();

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Text(
        'auth.agreement'.tr(),
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 13, color: context.tokens.ink2),
      ),
      const LegalLinks(),
    ],
  );
}

/// 服務條款與隱私權政策的連結。
class LegalLinks extends StatelessWidget {
  const LegalLinks({super.key, this.onOpen = _launch});

  final Future<void> Function(Uri uri) onOpen;

  static Future<void> _launch(Uri uri) =>
      launchUrl(uri, mode: LaunchMode.externalApplication);

  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.center,
    children: [
      for (final (key, url) in [
        ('subscription.terms', LegalUrls.termsOfUse),
        ('subscription.privacy', LegalUrls.privacyPolicy),
      ])
        TextButton(
          onPressed: () => onOpen(Uri.parse(url)),
          child: Text(
            key.tr(),
            style: TextStyle(
              fontSize: 13,
              color: context.tokens.ink2,
              decoration: TextDecoration.underline,
            ),
          ),
        ),
    ],
  );
}
