import 'package:flutter/material.dart';

import '../store/store_logo.dart';
import '../../core/i18n/tr.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/theme/icon_tones.dart';
import '../../core/utils/responsive.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/skeleton.dart';
import '../../data/app_settings.dart';
import '../../data/branch_store.dart';
import '../../data/merchant_store.dart';
import '../dashboard/payouts_screen.dart';
import '../notifications/notifications_screen.dart';
import '../payouts/payout_account_state.dart';
import '../payouts/payout_schedule_screen.dart';
import '../products/products_screen.dart';
import '../promotions/promotions_screen.dart';
import '../shell/merchant_shell.dart';
import 'branches_screen.dart';
import 'delivery_settings_screen.dart';
import 'edit_store_profile_screen.dart';
import 'help_center_screen.dart';
import 'contact_support_screen.dart';
import 'language_screen.dart';
import 'opening_hours_screen.dart';
import 'profile_state.dart';
import 'profile_widgets.dart';
import 'role_access.dart';
import 'side_menu.dart';
import 'staff_screen.dart';
import 'terms_screen.dart';
import '../../data/merchant_account.dart';

/// PF1 · Merchant — Profile (tab 4).
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  void _push(BuildContext context, Widget screen) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => screen));

  /// "ABA ••• 7710"
  static String _bankShort(PayoutAccount a) => '${a.bankId == 'other' ? a.bankName : a.bank.short} ••• ${a.last4}';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgMuted,
      appBar: MerchantBar('Profile', onBack: () => MerchantShell.backToHome(context)),
      body: LoadingGate(
        id: 'profile',
        skeleton: const ProfileSkeleton(),
        child: ListenableBuilder(
        listenable: Listenable.merge([ProfileState.instance, MerchantStore.instance, AppSettings.instance, PayoutAccountState.instance, BranchStore.instance]),
        builder: (context, _) {
          final ps = ProfileState.instance;
          final store = MerchantStore.instance;
          final branches = BranchStore.instance;
          final branch = branches.active;
          // Multi-colour pastel icon tiles (12 % light / 16 % dark), Figma PF1.
          // [needs]: rows the signed-in role can't open show a lock and explain why.
          MenuRow row(IconTone t, IconData icon, String label,
                  {String? value, bool translateValue = true, VoidCallback? onTap, Perm? needs}) =>
              MenuRow(
                icon: icon,
                label: label,
                value: RoleAccess.lockFor(needs) == null ? value : null,
                translateValue: translateValue,
                onTap: onTap == null ? null : () => RoleAccess.guard(context, needs, onTap),
                trailing: RoleAccess.lockFor(needs),
                iconFg: t.fg,
                iconBg: t.bg,
              );
          final roleBanner = RoleAccess.banner(context);
          // Phone (<600): 16 px gutter, full width. Tablet / desktop: 24 px
          // gutter and one centred 760 px column (same width as Branches and
          // Opening hours), so the MONEY rows and the metric strip never
          // stretch edge to edge. ≥ 96 px bottom clearance above the tab bar.
          return LayoutBuilder(builder: (context, box) {
          final g = box.maxWidth < Responsive.compactMax ? 16.0 : 24.0;
          final side = box.maxWidth > Responsive.pageMaxWidth + 2 * g ? (box.maxWidth - Responsive.pageMaxWidth) / 2 : g;
          final clearance = MerchantTabBar.clearance(context);
          return ListView(
            padding: EdgeInsets.fromLTRB(side, 14, side, clearance < 96 ? 96 : clearance),
            children: [
              if (roleBanner != null) ...[
                InfoNote(
                  trn(context, 'Signed in as {who}. Locked items are for the manager or owner.', {'who': roleBanner}),
                  translate: false,
                  icon: Icons.badge_outlined,
                ),
                const SizedBox(height: 12),
              ],
              _StoreCard(onEdit: () => RoleAccess.guard(context, Perm.menu, () => _push(context, const EditStoreProfileScreen()))),
              const SizedBox(height: 12),
              // The signed-in store's own numbers.
              Row(children: [
                Expanded(child: _Stat('${Accounts.current.ordersThisMonth}', 'Orders · Sep')),
                const SizedBox(width: 8),
                Expanded(child: _Stat('${Accounts.current.acceptance}%', 'Acceptance')),
                const SizedBox(width: 8),
                Expanded(child: _Stat('${Accounts.current.avgPrepMin} min', 'Avg prep')),
              ]),
              const SizedBox(height: 14),
              const GroupLabel('Store'),
              const SizedBox(height: 10),
              GroupCard(children: [
                row(IconTone.red, Icons.storefront_outlined, 'Store info & address', value: branch.zone, translateValue: false, needs: Perm.menu,
                    onTap: () => _push(context, const EditStoreProfileScreen())),
                row(IconTone.sky, Icons.location_on_outlined, 'Branches', needs: Perm.bank,
                    value: trn(context, '{n} active · {zone}', {'n': branches.activeCount, 'zone': branch.zone}), translateValue: false,
                    onTap: () => _push(context, const BranchesScreen())),
                row(IconTone.green, Icons.schedule_rounded, 'Opening hours', value: ps.hoursSummary, translateValue: false, needs: Perm.menu,
                    onTap: () => _push(context, const OpeningHoursScreen())),
                row(IconTone.purple, Icons.inventory_2_outlined, 'Menu & products', needs: Perm.menu,
                    value: trn(context, '{n} items', {'n': store.products.length}), translateValue: false,
                    onTap: () => _push(context, const ProductsScreen())),
                row(IconTone.orange, Icons.card_giftcard_rounded, 'Promotions', value: '1 active', needs: Perm.promotions, onTap: () => _push(context, const PromotionsScreen())),
                row(IconTone.blue, Icons.local_shipping_outlined, 'Delivery settings', needs: Perm.menu,
                    value: '${ps.radiusKm} km · ${ps.prepMin} ${tr(context, 'min')}', translateValue: false,
                    onTap: () => _push(context, const DeliverySettingsScreen())),
              ]),
              const SizedBox(height: 14),
              const GroupLabel('Money'),
              const SizedBox(height: 10),
              GroupCard(children: [
                row(IconTone.terracotta, Icons.trending_up_rounded, 'Revenue', needs: Perm.reports, onTap: () => MerchantShell.go(context, 3)),
                row(IconTone.green, Icons.account_balance_wallet_outlined, 'Payouts & bank', needs: Perm.bank, value: _bankShort(PayoutAccountState.instance.current), translateValue: false,
                    onTap: () => _push(context, const PayoutsScreen())),
                row(IconTone.teal, Icons.calendar_today_outlined, 'Payout schedule', needs: Perm.bank, value: switch (PayoutAccountState.instance.frequency) {
                  PayoutFrequency.daily => 'Daily',
                  PayoutFrequency.weekly => 'Weekly · Mon',
                  PayoutFrequency.monthly => 'Monthly',
                }, onTap: () => _push(context, const PayoutScheduleScreen())),
              ]),
              const SizedBox(height: 14),
              const GroupLabel('Account'),
              const SizedBox(height: 10),
              GroupCard(children: [
                row(IconTone.staff, Icons.person_outline_rounded, 'Staff & roles', needs: Perm.staff,
                    value: trn(context, '{n} people', {'n': ps.staff.length}), translateValue: false,
                    onTap: () => _push(context, const StaffScreen())),
                row(IconTone.notifications, Icons.chat_bubble_outline_rounded, 'Notifications', onTap: () => _push(context, const NotificationsScreen())),
                row(IconTone.language, Icons.language_rounded, 'Language', value: AppSettings.instance.language.label, translateValue: false,
                    onTap: () => _push(context, const LanguageScreen())),
                MenuRow(
                  icon: Icons.dark_mode_outlined,
                  iconFg: IconTone.darkMode.fg,
                  iconBg: IconTone.darkMode.bg,
                  label: 'Dark mode',
                  onTap: () => _toggleDark(context),
                  trailing: GreenSwitch(value: ps.darkMode, onChanged: (_) => _toggleDark(context)),
                ),
              ]),
              const SizedBox(height: 14),
              const GroupLabel('Support'),
              const SizedBox(height: 10),
              GroupCard(children: [
                row(IconTone.help, Icons.headset_mic_outlined, 'Help center', onTap: () => _push(context, const HelpCenterScreen())),
                row(IconTone.contact, Icons.call_outlined, 'Contact Merchant Support', onTap: () => _push(context, const ContactSupportScreen())),
                row(IconTone.terms, Icons.description_outlined, 'Terms & privacy', onTap: () => _push(context, const TermsScreen())),
              ]),
              const SizedBox(height: 14),
              Material(
                color: AppColors.bgCanvas,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: BorderSide(color: AppColors.borderDefault),
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => showSignOutSheet(context),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Icon(Icons.lock_outline_rounded, size: 18, color: AppColors.danger),
                      const SizedBox(width: 8),
                      T('Sign out', style: AppText.bodyLarge.copyWith(fontWeight: FontWeight.w700, color: AppColors.danger)),
                    ]),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text('Red Ant Merchant · v1.0.0 (build 42)',
                  textAlign: TextAlign.center, style: AppText.caption.copyWith(fontSize: 11, color: AppColors.textDisabled)),
            ],
          );
          });
        },
      ),
      ),
    );
  }

  void _toggleDark(BuildContext context) {
    final ps = ProfileState.instance;
    ps.darkMode = !ps.darkMode;
    AppSettings.instance.saveDarkMode(ps.darkMode);
    AppColors.dark = ps.darkMode;
    ps.touch();
    // Colour tokens are read at build time: rebuild every element (keeps the
    // navigation stack and all State) so the whole app switches mode.
    WidgetsBinding.instance.reassembleApplication();
    showToast(context, ps.darkMode ? 'Dark mode on' : 'Dark mode off', icon: Icons.dark_mode_outlined);
  }
}

class _StoreCard extends StatelessWidget {
  const _StoreCard({required this.onEdit});
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final ps = ProfileState.instance;
    final open = MerchantStore.instance.status.name == 'open';
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(children: [
        Row(children: [
          SizedBox(
            width: 64,
            height: 64,
            child: Stack(clipBehavior: Clip.none, children: [
              StoreLogo(
                size: 60,
                radius: 18,
                fallback: Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(color: AppColors.actionPrimary, borderRadius: BorderRadius.circular(18)),
                  child: const Icon(Icons.storefront_outlined, size: 28, color: Colors.white),
                ),
              ),
              Positioned(
                left: 46,
                top: 46,
                child: Container(
                  width: 18,
                  height: 18,
                  decoration: BoxDecoration(
                    color: open ? AppColors.success : AppColors.warning,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.bgCanvas, width: 3),
                  ),
                ),
              ),
            ]),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Flexible(
                  child: Text(ps.storeName, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.h3),
                ),
                const SizedBox(width: 6),
                Icon(Icons.verified_user_outlined, size: 16, color: AppColors.info),
              ]),
              const SizedBox(height: 3),
              Text('${tr(context, Accounts.current.categoryLine)} · ${tr(context, 'Phnom Penh')}',
                  maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: AppText.caption.copyWith(fontWeight: FontWeight.w400)),
              const SizedBox(height: 5),
              const _ActiveBranchPill(),
              const SizedBox(height: 5),
              Row(children: [
                Icon(Icons.star_border_rounded, size: 14, color: AppColors.star),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                      trn(context, '{r} · {n} reviews · ID {id}',
                          {'r': Accounts.current.rating.toStringAsFixed(1), 'n': Accounts.current.reviews, 'id': Accounts.current.id}),
                      maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: AppText.caption.copyWith(color: AppColors.textBody)),
                ),
              ]),
            ]),
          ),
        ]),
        const SizedBox(height: 14),
        Material(
          color: AppColors.actionPrimarySubtle,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: onEdit,
            // 44 px tap target; icon + label stay on one line and ellipsize
            // instead of overflowing (long Khmer / large text scale).
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 44),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Icon(Icons.person_outline_rounded, size: 16, color: AppColors.textLink),
                  const SizedBox(width: 6),
                  Flexible(
                    child: T('Edit store profile',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.bodyStrong.copyWith(fontWeight: FontWeight.w700, color: AppColors.textLink)),
                  ),
                ]),
              ),
            ),
          ),
        ),
      ]),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.value, this.label);
  final String value, label;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.bgCanvas,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.borderDefault),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          // Scales down rather than overflowing on narrow phones (<360 px).
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(value.endsWith(' min') ? '${value.split(' ').first} ${tr(context, 'min')}' : value,
                maxLines: 1, style: AppText.title.copyWith(fontSize: 17)),
          ),
          const SizedBox(height: 2),
          Text(tr(context, label), maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.caption.copyWith(fontSize: 11, fontWeight: FontWeight.w400)),
        ]),
      );
}

/// "Toul Kork · Main branch" — the branch being managed; tap to switch.
class _ActiveBranchPill extends StatelessWidget {
  const _ActiveBranchPill();

  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: BranchStore.instance, builder: (context, _) => _pill(context));

  Widget _pill(BuildContext context) {
    final b = BranchStore.instance.active;
    final text = b.isMainBranch ? '${b.name} · ${tr(context, 'Main branch')}' : b.name;
    return Semantics(
      button: true,
      label: trn(context, 'Active branch: {name}', {'name': text}),
      child: GestureDetector(
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const BranchesScreen())),
        child: Container(
          padding: const EdgeInsets.fromLTRB(8, 3, 6, 3),
          decoration: BoxDecoration(color: AppColors.actionPrimarySubtle, borderRadius: BorderRadius.circular(999)),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.location_on_outlined, size: 12, color: AppColors.textLink),
            const SizedBox(width: 4),
            Flexible(
              child: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: AppText.caption.copyWith(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.textLink)),
            ),
            Icon(Icons.expand_more_rounded, size: 14, color: AppColors.textLink),
          ]),
        ),
      ),
    );
  }
}
