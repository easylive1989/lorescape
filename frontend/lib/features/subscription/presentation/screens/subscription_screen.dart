import 'package:context_app/app/config/lorescape_tokens.dart';
import 'package:context_app/app/config/theme_config.dart';
import 'package:context_app/features/auth/providers.dart';
import 'package:context_app/features/subscription/domain/models/subscription_plan.dart';
import 'package:context_app/features/subscription/providers.dart';
import 'package:context_app/shared/widgets/adaptive/adaptive_widgets.dart';
import 'package:context_app/shared/widgets/lorescape/lorescape_widgets.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logging/logging.dart';
import 'package:url_launcher/url_launcher.dart' as url_launcher;

typedef UrlLauncher = Future<bool> Function(Uri uri);

final _log = Logger('SubscriptionScreen');

/// 故事方案。買成或恢復成功時以 true 離開。
class SubscriptionScreen extends ConsumerStatefulWidget {
  const SubscriptionScreen({super.key, UrlLauncher? launchUrl})
    : _launchUrl = launchUrl ?? url_launcher.launchUrl;

  final UrlLauncher _launchUrl;

  @override
  ConsumerState<SubscriptionScreen> createState() => _SubscriptionScreenState();
}

class _SubscriptionScreenState extends ConsumerState<SubscriptionScreen> {
  bool _isBusy = false;

  /// 可以買的方案，年、月、週；還在讀時為 null，讀不到為空。
  List<SubscriptionPlan>? _plans;
  SubscriptionPeriod? _selected;

  @override
  void initState() {
    super.initState();
    _loadPlans();
  }

  Future<void> _loadPlans() async {
    setState(() => _plans = null);
    var plans = const <SubscriptionPlan>[];
    try {
      plans = await ref.read(subscriptionServiceProvider).getAvailablePlans();
    } catch (e, stack) {
      _log.warning('Could not load plans', e, stack);
    }
    if (!mounted) return;
    setState(() {
      _plans = [...plans]
        ..sort((a, b) => b.period.index.compareTo(a.period.index));
      _selected = _plans!.firstOrNull?.period;
    });
  }

  void _showMessage(String key) => ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(content: Text(key.tr())));

  Future<void> _run(String errorKey, Future<void> Function() action) async {
    setState(() => _isBusy = true);
    try {
      await action();
    } catch (e, stack) {
      _log.warning('Subscription action failed', e, stack);
      if (mounted) _showMessage(errorKey);
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _purchase(SubscriptionPeriod period) async {
    final service = ref.read(subscriptionServiceProvider);
    if (ref.read(signedInUserProvider) == null) {
      // 購買要掛在正式帳號上，換手機或重裝後才找得回來。
      final user = await showSignInPanel(
        context,
        message: 'subscription.sign_in_first'.tr(),
      );
      if (user == null || !mounted) return;
      // 買之前就要認得這個帳號，購買事件才會記到同一個人身上。
      await _run('subscription.purchase_failed', () async {
        await service.logIn(user.id);
        await _completePurchase(period);
      });
      return;
    }
    await _run('subscription.purchase_failed', () => _completePurchase(period));
  }

  Future<void> _completePurchase(SubscriptionPeriod period) async {
    final result = await ref.read(subscriptionServiceProvider).purchase(period);
    if (result != null && result.isPremium && mounted) {
      Navigator.of(context).pop(true);
    }
  }

  Future<void> _restore() => _run('subscription.purchase_failed', () async {
    final result = await ref
        .read(subscriptionServiceProvider)
        .restorePurchases();
    if (!mounted) return;
    result.isPremium
        ? Navigator.of(context).pop(true)
        : _showMessage('subscription.no_purchases_found');
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final plans = _plans;
    final selected = _selected;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: statusBarStyleOf(context),
      child: Scaffold(
        body: Stack(
          children: [
            ListView(
              padding: const EdgeInsets.only(bottom: 16),
              children: [
                PhotoHero(
                  image: Image.asset(
                    'assets/images/subscription/stories.jpg',
                    fit: BoxFit.cover,
                    excludeFromSemantics: true,
                  ),
                  height: 300,
                  child: PageTitle(
                    'subscription.hero_title'.tr(),
                    fontSize: 32,
                    color: Colors.white,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'subscription.hero_body'.tr(),
                        style: TextStyle(
                          fontSize: 15,
                          height: 1.7,
                          color: tokens.ink,
                        ),
                      ),
                      const SizedBox(height: 16),
                      if (plans == null)
                        const Padding(
                          padding: EdgeInsets.all(40),
                          child: Center(child: AdaptiveProgressIndicator()),
                        )
                      else if (plans.isEmpty)
                        _LoadFailed(onRetry: _loadPlans)
                      else
                        for (final plan in plans)
                          _PlanRow(
                            plan: plan,
                            isSelected: plan.period == selected,
                            onTap: _isBusy
                                ? null
                                : () => setState(() => _selected = plan.period),
                          ),
                      const SizedBox(height: 4),
                      Text(
                        'subscription.auto_renew_notice'.tr(),
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 13, color: tokens.ink2),
                      ),
                      LegalLinks(onOpen: widget._launchUrl),
                    ],
                  ),
                ),
              ],
            ),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: TopButtons(
                leading: const BackRoundButton(onPhoto: true, isClose: true),
                actions: [
                  RoundButton(
                    icon: Icons.history,
                    label: 'subscription.restore'.tr(),
                    tooltip: 'subscription.restore'.tr(),
                    onPhoto: true,
                    onPressed: _isBusy ? null : _restore,
                  ),
                ],
              ),
            ),
          ],
        ),
        bottomNavigationBar: BottomActions([
          BigButton(
            label: selected == null
                ? 'subscription.subscribe'.tr()
                : 'subscription.subscribe_${selected.name}'.tr(),
            isBusy: _isBusy,
            onPressed: selected == null ? null : () => _purchase(selected),
          ),
          BigButton(
            label: 'subscription.stay_free'.tr(),
            kind: BigButtonKind.text,
            onPressed: () => Navigator.of(context).maybePop(),
          ),
        ]),
      ),
    );
  }
}

class _LoadFailed extends StatelessWidget {
  const _LoadFailed({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 16),
    child: Column(
      children: [
        Text(
          'subscription.plan_load_failed'.tr(),
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyLarge,
        ),
        const SizedBox(height: 12),
        RoundButton(
          icon: Icons.refresh,
          label: 'visit.retry'.tr(),
          tooltip: 'visit.retry'.tr(),
          onPressed: onRetry,
        ),
      ],
    ),
  );
}

class _PlanRow extends StatelessWidget {
  const _PlanRow({
    required this.plan,
    required this.isSelected,
    required this.onTap,
  });

  final SubscriptionPlan plan;
  final bool isSelected;
  final VoidCallback? onTap;

  String? get _note {
    if (plan.freeTrialDays case final days?) {
      return 'subscription.free_trial_days'.tr(namedArgs: {'days': '$days'});
    }
    if (plan.isBestValue) return 'subscription.badge_best_value'.tr();
    return plan.period == SubscriptionPeriod.weekly
        ? 'subscription.weekly_note'.tr()
        : null;
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final note = _note;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: MergeSemantics(
        child: Semantics(
          button: true,
          selected: isSelected,
          child: Material(
            color: isSelected ? tokens.clayTint : tokens.paperRaised,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(tokens.rLg),
              side: BorderSide(
                color: isSelected ? tokens.clay : tokens.line,
                width: 2,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              child: Container(
                constraints: const BoxConstraints(minHeight: 66),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                child: Row(
                  children: [
                    CheckMark(isSelected),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'subscription.plan_${plan.period.name}'.tr(),
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              color: tokens.ink,
                            ),
                          ),
                          if (note != null)
                            Text(
                              note,
                              style: TextStyle(
                                fontSize: 14,
                                color: tokens.ink2,
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      plan.priceString,
                      style: numeralStyle(
                        fontSize: 20,
                        color: tokens.ink,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
