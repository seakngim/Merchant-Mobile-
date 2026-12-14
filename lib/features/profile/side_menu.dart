import 'package:flutter/material.dart';

import '../store/store_logo.dart';
import '../../core/i18n/tr.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/theme/icon_tones.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/skeleton.dart';
import '../../data/app_settings.dart';
import '../../data/branch_store.dart';
import '../../data/merchant_store.dart';
import '../auth/sign_in_screen.dart';
import '../dashboard/payouts_screen.dart';
import '../notifications/notifications_screen.dart';
import '../products/stock_screen.dart';
import '../promotions/promotions_screen.dart';
import '../shell/merchant_shell.dart';
import 'branches_screen.dart';
import 'help_center_screen.dart';
import 'language_screen.dart';
import 'opening_hours_screen.dart';
import 'profile_state.dart';
import 'profile_widgets.dart';
import 'role_access.dart';
import '../../data/merchant_account.dart';

/// MM1 · Merchant — Side menu. Use as `drawer: const MerchantSideMenu()`.
class MerchantSideMenu extends StatelessWidget {
  const MerchantSideMenu({super.key});

  /// Close the drawer, then run [action] (tab switch / push / toast).
  void _go(BuildContext context, void Function(BuildContext ctx) action) {
    final scaffold = Scaffold.maybeOf(context);
    // The context of the screen that owns the drawer survives closing it.
    final host = scaffold?.context ?? context;
    if (scaffold != null && scaffold.isDrawerOpen) {
      scaffold.closeDrawer();
    }
    action(host);
  }

  void _push(BuildContext context, Widget screen) =>
      _go(context, (ctx) => Navigator.push(ctx, MaterialPageRoute(builder: (_) => screen)));

  void _soon(BuildContext context) =>
      _go(context, (ctx) => showToast(ctx, 'Coming soon in this demo', icon: Icons.info_outline_rounded));

  @override
  Widget build(BuildContext context) {
    return Drawer(
      width: 312,
      backgroundColor: AppColors.bgCanvas,
      surfaceTintColor: Colors.transparent,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.only(topRight: Radius.circular(24), bottomRight: Radius.circular(24)),
      ),
      child: SafeArea(
        child: ListenableBuilder(
          listenable: Listenable.merge([MerchantStore.instance, AppSettings.instance, ProfileState.instance, BranchStore.instance]),
          builder: (context, _) {
            final store = MerchantStore.instance;
            final low = store.products.where((p) => p.lowStock).length;
            return Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                _header(context),
                const SizedBox(height: 8),
                _status(context),
                const SizedBox(height: 8),
                Expanded(
                  child: ListView(padding: EdgeInsets.zero, children: [
                    _Item(tone: IconTone.terracotta, icon: Icons.location_on_outlined, label: 'Dashboard', selected: true, onTap: () => _go(context, (ctx) => MerchantShell.go(ctx, 0))),
                    _Item(
                      tone: IconTone.green,
                      icon: Icons.description_outlined,
                      label: 'Orders',
                      badge: store.pending.isEmpty ? null : trn(context, '{n} new', {'n': store.pending.length}),
                      badgeStrong: true,
                      onTap: () => _go(context, (ctx) => MerchantShell.go(ctx, 1)),
                    ),
                    _Item(
                      tone: IconTone.purple,
                      icon: Icons.chat_bubble_outline_rounded,
                      label: 'Notifications',
                      badge: store.unreadCount == 0 ? null : '${store.unreadCount}',
                      onTap: () => _push(context, const NotificationsScreen()),
                    ),
                    const _Section('Store'),
                    _Item(tone: IconTone.red, icon: Icons.inventory_2_outlined, label: 'Menu & products', needs: Perm.menu, onTap: () => _go(context, (ctx) => MerchantShell.go(ctx, 2))),
                    _Item(
                      tone: IconTone.green,
                      icon: Icons.inventory_outlined,
                      label: 'Stock',
                      needs: Perm.menu,
                      badge: low == 0 ? null : trn(context, '{n} low', {'n': low}),
                      badgeWarning: true,
                      onTap: () => _push(context, const StockScreen()),
                    ),
                    _Item(tone: IconTone.purple, icon: Icons.card_giftcard_rounded, label: 'Promotions', needs: Perm.promotions, onTap: () => _push(context, const PromotionsScreen())),
                    _Item(tone: IconTone.sky, icon: Icons.star_border_rounded, label: 'Reviews', onTap: () => _soon(context)),
                    _Item(tone: IconTone.purple, icon: Icons.storefront_outlined, label: 'Manage branches', needs: Perm.bank, onTap: () => _push(context, const BranchesScreen())),
                    const _Section('Money'),
                    _Item(tone: IconTone.terracotta, icon: Icons.trending_up_rounded, label: 'Revenue', needs: Perm.reports, onTap: () => _go(context, (ctx) => MerchantShell.go(ctx, 3))),
                    _Item(tone: IconTone.green, icon: Icons.account_balance_wallet_outlined, label: 'Payouts', needs: Perm.bank, onTap: () => _push(context, const PayoutsScreen())),
                    const _Section('Settings'),
                    _Item(tone: IconTone.red, icon: Icons.schedule_rounded, label: 'Store hours', needs: Perm.menu, onTap: () => _push(context, const OpeningHoursScreen())),
                    _Item(tone: IconTone.green, icon: Icons.headset_mic_outlined, label: 'Help & support', onTap: () => _push(context, const HelpCenterScreen())),
                    _Item(
                      tone: IconTone.purple,
                      icon: Icons.language_rounded,
                      label: '${tr(context, 'Language')} · ${AppSettings.instance.language.label}',
                      translate: false,
                      onTap: () => _push(context, const LanguageScreen()),
                    ),
                  ]),
                ),
                const SizedBox(height: 8),
                Material(
                  color: AppColors.bgCanvas,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: AppColors.borderDefault)),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => _go(context, (ctx) => showSignOutSheet(ctx)),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 12),
                      child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                        Icon(Icons.lock_outline_rounded, size: 18, color: AppColors.danger),
                        const SizedBox(width: 10),
                        T('Sign out', style: AppText.bodyStrong.copyWith(fontWeight: FontWeight.w700, color: AppColors.danger)),
                      ]),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text('Red Ant Merchant · v1.0.0 (build 42)', style: AppText.caption.copyWith(fontSize: 11, color: AppColors.textDisabled)),
              ]),
            );
          },
        ),
      ),
    );
  }

  Widget _header(BuildContext context) => Row(children: [
        StoreLogo(
          size: 48,
          radius: 14,
          fallback: Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(color: AppColors.actionPrimary, borderRadius: BorderRadius.circular(14)),
            child: const Icon(Icons.storefront_outlined, size: 24, color: Colors.white),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(ProfileState.instance.storeName, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.title),
            Text(RoleAccess.banner(context) ?? '${BranchStore.instance.active.name} · ${tr(context, 'Merchant ID')} ${Accounts.current.id}', maxLines: 1, overflow: TextOverflow.ellipsis,
                style: AppText.caption.copyWith(fontWeight: FontWeight.w400)),
          ]),
        ),
        Material(
          color: AppColors.bgSubtle,
          borderRadius: BorderRadius.circular(10),
          child: InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: () => Navigator.maybePop(context),
            child: Tooltip(
              message: tr(context, 'Close'),
              child: SizedBox(width: 36, height: 36, child: Icon(Icons.close_rounded, size: 18, color: AppColors.textBody)),
            ),
          ),
        ),
      ]);

  Widget _status(BuildContext context) {
    final store = MerchantStore.instance;
    final ps = ProfileState.instance;
    final (String text, Color fg, Color bg) = switch (store.status.name) {
      'open' => (trn(context, 'Open until {t}', {'t': ps.today.close}), AppColors.success, AppColors.successBg),
      'paused' => (tr(context, 'New orders paused'), AppColors.warning, AppColors.warningBg),
      _ => (tr(context, 'Store closed'), AppColors.danger, AppColors.dangerBg),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12)),
      child: Row(children: [
        Container(width: 8, height: 8, decoration: BoxDecoration(color: fg, shape: BoxShape.circle)),
        const SizedBox(width: 8),
        Expanded(child: Text(text, style: AppText.caption.copyWith(fontWeight: FontWeight.w600, color: fg))),
        Icon(Icons.star_border_rounded, size: 14, color: AppColors.star),
        const SizedBox(width: 4),
        Text(Accounts.current.rating.toStringAsFixed(1), style: AppText.caption.copyWith(fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
      ]),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(0, 10, 0, 6),
        child: GroupLabel(text),
      );
}

class _Item extends StatelessWidget {
  const _Item({
    required this.tone,
    required this.icon,
    required this.label,
    required this.onTap,
    this.selected = false,
    this.badge,
    this.badgeStrong = false,
    this.badgeWarning = false,
    this.translate = true,
    this.needs,
  });

  /// Permission the signed-in role needs; locked items show a lock.
  final Perm? needs;
  final IconTone tone;
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool selected, badgeStrong, badgeWarning, translate;
  final String? badge;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? AppColors.actionPrimary : AppColors.textPrimary;
    Widget trailing;
    final lock = RoleAccess.lockFor(needs);
    if (lock != null) {
      trailing = lock;
    } else if (badge != null) {
      final (Color bfg, Color bbg) = badgeStrong
          ? (Colors.white, AppColors.actionPrimary)
          : badgeWarning
              ? (AppColors.warning, AppColors.warningBg)
              : (AppColors.actionPrimary, AppColors.actionPrimarySubtle);
      trailing = Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(color: bbg, borderRadius: BorderRadius.circular(10)),
        child: Text(badge!, style: AppText.overline.copyWith(color: bfg, letterSpacing: 0)),
      );
    } else {
      trailing = Icon(Icons.chevron_right_rounded, size: 16, color: AppColors.textDisabled);
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Material(
        color: selected ? AppColors.actionPrimarySubtle : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => RoleAccess.guard(context, needs, onTap),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
            child: Row(children: [
              // Soft pastel multi-colour badge (12 % light / 16 % dark), Figma MM1.
              IconTile(icon, fg: tone.fg, bg: tone.bg, size: 30, iconSize: 17, radius: 9),
              const SizedBox(width: 12),
              Expanded(
                child: Text(translate ? tr(context, label) : label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.body.copyWith(color: fg, fontWeight: selected ? FontWeight.w700 : FontWeight.w500)),
              ),
              trailing,
            ]),
          ),
        ),
      ),
    );
  }
}

/// MM2 · Sign out sheet (card). Confirms, then returns to Sign in.
Future<void> showSignOutSheet(BuildContext context) async {
  final ok = await showCardSheet<bool>(
    context,
    builder: (ctx) {
      final waiting = MerchantStore.instance.pending.length;
      return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const SheetTitleRow(
          'Sign out of Merchant Center?',
          subtitle: 'Your store stays open. New orders will still ring on other signed-in devices.',
          icon: Icons.lock_outline_rounded,
        ),
        if (waiting > 0) ...[
          const SizedBox(height: 16),
          InfoNote(
            trn(ctx, '{n} orders are waiting. Sign out only if someone else is handling them.', {'n': waiting}),
            translate: false,
            icon: Icons.warning_amber_rounded,
            fg: AppColors.warning,
            bg: AppColors.warningBg,
          ),
        ],
        const SizedBox(height: 18),
        AppButton(label: 'Sign out', onPressed: () => Navigator.pop(ctx, true)),
        const SizedBox(height: 8),
        SheetTextButton('Stay signed in', onTap: () => Navigator.pop(ctx, false)),
      ]);
    },
  );
  if (ok == true && context.mounted) {
    LoadingGate.reset(); // next sign-in loads the screens again
    AppSettings.instance.endSession(); // a reload now opens Sign in
    Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const SignInScreen()),
      (_) => false,
    );
  }
}
