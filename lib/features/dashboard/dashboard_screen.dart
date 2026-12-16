import 'package:flutter/material.dart';

import '../store/store_logo.dart';
import '../../core/i18n/tr.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/skeleton.dart';
import '../../core/widgets/red_ant_logo.dart';
import '../../data/merchant_store.dart';
import '../../data/models.dart';
import '../notifications/notifications_screen.dart';
import '../orders/order_detail_screen.dart';
import '../orders/pending_orders_screen.dart';
import '../orders/reject_order_sheet.dart';
import '../products/add_product_screen.dart';
import '../promotions/promotions_screen.dart';
import '../products/stock_screen.dart';
import '../shell/merchant_shell.dart';
import '../../core/utils/responsive.dart';
import 'dash_widgets.dart';
import 'payouts_screen.dart';
import 'revenue_screen.dart';
import 'store_status_sheets.dart';
import '../../data/merchant_account.dart';
import '../../data/branch_store.dart';
import '../profile/profile_state.dart';

/// MD1 · Merchant — Dashboard (tab 0), with the paused (MP2) and
/// closed (MC2) states driven by [MerchantStore.status].
class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = MerchantStore.instance;
    return Scaffold(
      backgroundColor: AppColors.bgMuted,
      body: LoadingGate(
        id: 'dashboard',
        skeleton: const DashboardSkeleton(),
        child: ListenableBuilder(
        listenable: Listenable.merge([store, BranchStore.instance]),
        builder: (context, _) => LayoutBuilder(builder: (context, box) {
          // Width the dashboard really has (pane inside the rail layout).
          // Wide content (≥ 840): the dark hero becomes an inset card inside
          // the gutters; phones / small tablets keep the full-bleed header.
          final rail = box.maxWidth >= 840;
          final g = Responsive.gutter(context);
          final twoCol = box.maxWidth >= Responsive.twoColumnMinWidth;
          final header = _Header(store: store, inset: rail);
          return SingleChildScrollView(
          padding: EdgeInsets.only(bottom: MerchantTabBar.clearance(context)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            // Rail layout: the dark hero becomes a card inside the same
            // gutters as everything below, its top aligned with the rail's
            // menu button (12 px). Phones keep the full-bleed header.
            if (rail) Padding(padding: EdgeInsets.fromLTRB(g, 12, g, 0), child: header) else header,
            Padding(
              padding: EdgeInsets.fromLTRB(g, 18, g, 0),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                if (store.status != StoreStatus.open) ...[_StatusBanner(store: store), const SizedBox(height: 18)],
                // Tablet & desktop (≥ 600): sales + revenue side by side,
                // equal height; phones stack them.
                if (twoCol)
                  IntrinsicHeight(
                    child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      Expanded(child: _SalesCard(store: store)),
                      const SizedBox(width: 18),
                      const Expanded(child: _RevenueCard()),
                    ]),
                  )
                else ...[
                  _SalesCard(store: store),
                  const SizedBox(height: 18),
                  const _RevenueCard(),
                ],
                const SizedBox(height: 18),
                const SectionHead('Quick actions'),
                const SizedBox(height: 12),
                const _QuickActions(),
                const SizedBox(height: 18),
                _PendingSection(store: store),
                const SizedBox(height: 18),
                _NoticesSection(store: store),
              ]),
            ),
          ]),
        );
        }),
      ),
      ),
    );
  }
}

// ── Header (dark) ─────────────────────────────────────────────────
class _Header extends StatelessWidget {
  const _Header({required this.store, this.inset = false});
  final MerchantStore store;

  /// Rail layout: a card with all corners rounded and no status-bar spacer.
  final bool inset;

  String _greeting(BuildContext context) {
    final h = DateTime.now().hour;
    final key = h < 12 ? 'Good morning, {name}' : (h < 18 ? 'Good afternoon, {name}' : 'Good evening, {name}');
    return trn(context, key, {'name': Accounts.current.storeShort});
  }

  @override
  Widget build(BuildContext context) {
    final top = inset ? 0.0 : MediaQuery.paddingOf(context).top;
    return ClipRRect(
      borderRadius: inset ? BorderRadius.circular(24) : const BorderRadius.vertical(bottom: Radius.circular(28)),
      child: Container(
        color: AppColors.bgInverse,
        child: Stack(children: [
          // Brand-red glow, top right (Figma "Ellipse").
          Positioned(
            right: -150,
            top: -170,
            child: IgnorePointer(
              child: Container(
                width: 420,
                height: 420,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(colors: [Color(0xCCAC2125), Color(0x00AC2125)]),
                ),
              ),
            ),
          ),
          Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            SizedBox(height: top + (inset ? 12 : 8)),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: inset ? 20 : 16, vertical: 4),
              child: Row(children: [
                // No hamburger here: phones / tablets navigate with the bottom
                // tab bar; desktop (≥ 1024) has the rail's menu toggle.
                const RedAntLogoTile(size: 40),
                const Spacer(),
                _AvailabilityPill(status: store.status, onTap: () => _onPill(context)),
                const SizedBox(width: 10),
                SquareButton(
                  icon: Icons.notifications_none_rounded,
                  dark: true,
                  tooltip: 'Notifications',
                  badge: store.unreadCount,
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => NotificationsScreen())),
                ),
                const SizedBox(width: 10),
                _Avatar(onTap: () => MerchantShell.go(context, 4)),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(_greeting(context), style: AppText.h2.copyWith(color: Colors.white)),
                const SizedBox(height: 4),
                Row(children: [
                  Icon(Icons.location_on_outlined, size: 14, color: AppColors.slate400),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      '${ProfileState.instance.storeName} · ${BranchStore.instance.active.name} · ${dayMonth(context, 23, 'Sep', wd: 'Wed')}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.label.copyWith(fontWeight: FontWeight.w500, color: AppColors.slate400),
                    ),
                  ),
                ]),
              ]),
            ),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: inset ? 20 : 16),
              child: _ShiftCard(store: store),
            ),
            const SizedBox(height: 20),
          ]),
        ]),
      ),
    );
  }

  void _onPill(BuildContext context) {
    if (store.status == StoreStatus.open) {
      showStoreStatusSheet(context);
    } else {
      reopenStore(context);
    }
  }
}

class _AvailabilityPill extends StatelessWidget {
  const _AvailabilityPill({required this.status, required this.onTap});
  final StoreStatus status;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final (String label, Color dot, Color fg) = switch (status) {
      StoreStatus.open => ('OPEN', AppColors.green400, AppColors.success),
      StoreStatus.paused => ('PAUSED', const Color(0xFFF59E0B), AppColors.warning),
      StoreStatus.closed => ('CLOSED', AppColors.slate700, AppColors.dark ? AppColors.slate400 : AppColors.slate700),
    };
    return Semantics(
      button: true,
      label: tr(context, 'Store availability'),
      child: Material(
        color: AppColors.bgCanvas,
        shape: const StadiumBorder(),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(4, 4, 12, 4),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
                child: const Icon(Icons.power_settings_new_rounded, size: 15, color: Colors.white),
              ),
              const SizedBox(width: 8),
              Text(tr(context, label), style: AppText.caption.copyWith(fontWeight: FontWeight.w800, color: fg, letterSpacing: 0.6)),
            ]),
          ),
        ),
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: tr(context, 'Profile'),
        child: GestureDetector(
          onTap: onTap,
          child: SizedBox(
            width: 40,
            height: 40,
            child: Stack(clipBehavior: Clip.none, children: [
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.slate700, width: 2),
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF0EA5E9), Color(0xFF0369A1)],
                    stops: [0, 0.71],
                  ),
                ),
                // Store logo (from Edit store profile) or the "HC" initials.
                child: StoreLogo(
                  size: 36,
                  circle: true,
                  fallback: Text(Accounts.current.initials, style: AppText.bodyStrong.copyWith(color: Colors.white, fontWeight: FontWeight.w700)),
                ),
              ),
              Positioned(
                left: 29,
                top: 29,
                child: Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: AppColors.green400,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.bgInverse, width: 2),
                  ),
                ),
              ),
            ]),
          ),
        ),
      );
}

// ── Today's orders (shift) card ───────────────────────────────────
class _ShiftCard extends StatelessWidget {
  const _ShiftCard({required this.store});
  final MerchantStore store;

  @override
  Widget build(BuildContext context) {
    final newCount = store.count(OrderStatus.pending);
    final preparing = store.count(OrderStatus.preparing);
    final ready = store.count(OrderStatus.ready);
    final completed = store.count(OrderStatus.completed) + store.count(OrderStatus.pickedUp);
    final total = store.todayOrders;
    final progress = total == 0 ? 0.0 : completed / total;

    final status = store.status;
    final String title = switch (status) {
      StoreStatus.open => trn(context, 'Store open {hours}', {'hours': '08:00 – 21:00'}),
      StoreStatus.paused => tr(context, 'New orders paused'),
      StoreStatus.closed => tr(context, 'Closed · opens tomorrow 08:00'),
    };
    final (String pill, Color pillFg, Color pillBg) = switch (status) {
      StoreStatus.open => ('OPEN', AppColors.green400, AppColors.green900),
      StoreStatus.paused => ('PAUSED', const Color(0xFFFBBF24), const Color(0xFF422006)),
      StoreStatus.closed => ('CLOSED', AppColors.slate400, AppColors.bgInverseRaised),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      decoration: BoxDecoration(
        color: AppColors.bgInverseRaised,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.slate700),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              CapsLabel('Today’s orders', color: AppColors.sky300, tracking: 1.4),
              const SizedBox(height: 4),
              Text(title, style: AppText.bodyLarge.copyWith(color: Colors.white, fontWeight: FontWeight.w600)),
            ]),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(color: pillBg, borderRadius: BorderRadius.circular(999)),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Container(width: 7, height: 7, decoration: BoxDecoration(color: pillFg, shape: BoxShape.circle)),
              const SizedBox(width: 6),
              Text(tr(context, pill), style: AppText.overline.copyWith(color: pillFg, fontWeight: FontWeight.w800, letterSpacing: 0.5)),
            ]),
          ),
        ]),
        const SizedBox(height: 14),
        Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
          Text('$total', style: AppText.display.copyWith(fontSize: 36, color: Colors.white, letterSpacing: -1, height: 1.1)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              trn(context, 'orders · {n} need action', {'n': newCount}),
              style: AppText.label.copyWith(fontWeight: FontWeight.w500, color: AppColors.slate400),
            ),
          ),
        ]),
        const SizedBox(height: 14),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: Container(
            height: 8,
            color: AppColors.slate700,
            alignment: Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: progress.clamp(0.0, 1.0),
              child: Container(decoration: BoxDecoration(color: AppColors.actionPrimary, borderRadius: BorderRadius.circular(4))),
            ),
          ),
        ),
        const SizedBox(height: 14),
        Row(children: [
          for (final (i, c) in [(newCount, 'New'), (preparing, 'Preparing'), (ready, 'Ready'), (completed, 'Completed')].indexed) ...[
            if (i > 0) const SizedBox(width: 8),
            Expanded(
              child: Material(
                color: AppColors.bgInverse,
                borderRadius: BorderRadius.circular(12),
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => MerchantShell.go(context, 1),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('${c.$1}', style: AppText.title.copyWith(fontSize: 15, color: Colors.white)),
                      const SizedBox(height: 2),
                      Text(tr(context, c.$2),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.caption.copyWith(fontSize: 11, color: AppColors.slate400)),
                    ]),
                  ),
                ),
              ),
            ),
          ],
        ]),
        const SizedBox(height: 14),
        if (status == StoreStatus.closed)
          _DarkButton(label: 'Open store', icon: Icons.power_settings_new_rounded, outlined: true, onTap: () => reopenStore(context))
        else
          Row(children: [
            Expanded(
              child: status == StoreStatus.paused
                  ? _DarkButton(label: 'Resume orders', icon: Icons.play_arrow_rounded, onTap: () => reopenStore(context))
                  : _DarkButton(label: 'Pause orders', icon: Icons.coffee_outlined, onTap: () => showPauseOrdersSheet(context)),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _DarkButton(label: 'Close store', icon: Icons.power_settings_new_rounded, outlined: true, onTap: () => showCloseStoreSheet(context)),
            ),
          ]),
      ]),
    );
  }
}

class _DarkButton extends StatelessWidget {
  const _DarkButton({required this.label, required this.icon, required this.onTap, this.outlined = false});
  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final bool outlined;

  @override
  Widget build(BuildContext context) {
    final fg = outlined ? AppColors.red300 : Colors.white;
    return Material(
      color: outlined ? Colors.transparent : AppColors.slate700,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: outlined ? BorderSide(color: AppColors.red400, width: 1.5) : BorderSide.none,
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: SizedBox(
          height: 44,
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(icon, size: 18, color: fg),
            const SizedBox(width: 8),
            Flexible(
              child: Text(tr(context, label),
                  maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.bodyStrong.copyWith(color: fg, fontWeight: FontWeight.w700)),
            ),
          ]),
        ),
      ),
    );
  }
}

// ── MP2 / MC2 banner ──────────────────────────────────────────────
class _StatusBanner extends StatelessWidget {
  const _StatusBanner({required this.store});
  final MerchantStore store;

  @override
  Widget build(BuildContext context) {
    final paused = store.status == StoreStatus.paused;
    final busy = ordersInProgress();
    final until = pausedUntil;
    final title = paused
        ? (until == null ? tr(context, 'New orders paused') : trn(context, 'Paused until {t}', {'t': hm(until)}))
        : tr(context, 'Closed for today');
    final body = paused
        ? trn(context, 'Customers can’t order right now. {n} orders still in progress.', {'n': busy})
        : trn(context, 'Customers can’t see your menu. {n} orders still to finish.', {'n': busy});
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: paused ? AppColors.warningBg : AppColors.bgCanvas,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: paused ? (AppColors.dark ? const Color(0xFF78350F) : const Color(0xFFFDE68A)) : AppColors.borderDefault),
      ),
      child: Row(children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: paused ? AppColors.bgCanvas : AppColors.bgSubtle,
            borderRadius: BorderRadius.circular(12),
            border: paused ? null : Border.all(color: AppColors.borderDefault),
          ),
          child: Icon(paused ? Icons.schedule_rounded : Icons.storefront_outlined, size: 20, color: paused ? AppColors.warning : AppColors.textSecondary),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: AppText.title.copyWith(fontSize: 15)),
            const SizedBox(height: 2),
            Text(body, style: AppText.caption.copyWith(color: AppColors.textBody, fontWeight: FontWeight.w400, fontSize: 12.5)),
          ]),
        ),
        const SizedBox(width: 10),
        AppButton(
          label: paused ? 'Resume' : 'Open store',
          size: ButtonSize.medium,
          expand: false,
          onPressed: () => reopenStore(context),
        ),
      ]),
    );
  }
}

// ── Sales card ────────────────────────────────────────────────────
class _SalesCard extends StatelessWidget {
  const _SalesCard({required this.store});
  final MerchantStore store;

  static const _bars = <double>[32, 43, 54, 64, 49, 38, 27];
  static const _days = ['Wed', 'Thu', 'Fri', 'Sat', 'Sun', 'Mon', 'Tue'];

  @override
  Widget build(BuildContext context) {
    final orders = store.todayOrders;
    final avg = orders == 0 ? 0.0 : store.grossToday / orders;
    return AppCard(
      radius: 20,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(tr(context, 'Today’s sales'), style: AppText.label.copyWith(color: AppColors.textSecondary)),
              const SizedBox(height: 4),
              Wrap(crossAxisAlignment: WrapCrossAlignment.center, spacing: 8, runSpacing: 4, children: [
                Text(money(store.grossToday), style: AppText.display.copyWith(letterSpacing: -0.8)),
                const DeltaPill('12%', icon: Icons.arrow_upward_rounded, radius: 999),
              ]),
              const SizedBox(height: 4),
              Text(
                trn(context, '{n} orders · avg {avg} · vs last Wed', {'n': orders, 'avg': money(avg)}),
                style: AppText.caption.copyWith(color: AppColors.textDisabled, fontWeight: FontWeight.w400),
              ),
            ]),
          ),
          InkWell(
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RevenueScreen())),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Text(tr(context, 'Revenue'), style: AppText.label.copyWith(color: AppColors.textLink)),
                const SizedBox(width: 2),
                Icon(Icons.chevron_right_rounded, size: 18, color: AppColors.textLink),
              ]),
            ),
          ),
        ]),
        const SizedBox(height: 14),
        MiniBarChart(
          values: _bars,
          labels: [for (final d in _days) dayShort(context, d)],
          highlight: _bars.length - 1,
          topLabel: '\$${store.grossToday.round()}',
        ),
        const SizedBox(height: 14),
        const Divider(height: 1),
        const SizedBox(height: 12),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _Figure(label: 'Gross sales', value: money(store.grossToday)),
          _Figure(label: 'Commission', value: money(-store.commissionToday)),
          _Figure(label: 'Net revenue', value: money(store.netToday), color: AppColors.success),
        ]),
      ]),
    );
  }
}

class _Figure extends StatelessWidget {
  const _Figure({required this.label, required this.value, Color? color}) : _color = color;
  final String label, value;
  final Color? _color;
  Color get color => _color ?? AppColors.textPrimary;

  @override
  Widget build(BuildContext context) => Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(tr(context, label), maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.caption),
          const SizedBox(height: 2),
          // Scales down instead of overflowing in a half-width tablet card.
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(value, maxLines: 1, style: AppText.title.copyWith(fontSize: 15, color: color)),
          ),
        ]),
      );
}

// ── Revenue this week card ────────────────────────────────────────
class _RevenueCard extends StatelessWidget {
  const _RevenueCard();

  @override
  Widget build(BuildContext context) {
    void openPayouts() => Navigator.push(context, MaterialPageRoute(builder: (_) => const PayoutsScreen()));
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      onTap: openPayouts,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text(tr(context, 'Revenue this week'), style: AppText.bodyLarge.copyWith(fontWeight: FontWeight.w600))),
          Text(tr(context, 'Payouts'), style: AppText.bodyStrong.copyWith(color: AppColors.textLink)),
          Icon(Icons.chevron_right_rounded, size: 18, color: AppColors.textLink),
        ]),
        const SizedBox(height: 12),
        Wrap(crossAxisAlignment: WrapCrossAlignment.center, spacing: 8, runSpacing: 4, children: [
          Text(money(nextPayoutAmount), style: AppText.h1.copyWith(fontSize: 28)),
          DeltaPill(tr(context, '+9% vs last week')),
        ]),
        const SizedBox(height: 12),
        Text(
          trn(context, 'Net after Red Ant commission (15%) · {range}', {'range': dateRange(context, 21, 'Sep', 27, 'Sep')}),
          style: AppText.caption.copyWith(fontWeight: FontWeight.w400),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: AppColors.bgSubtle, borderRadius: BorderRadius.circular(12)),
          child: Row(children: [
            IconTile(Icons.account_balance_wallet_outlined, fg: AppColors.success, bg: AppColors.successBg, size: 36, radius: 10, iconSize: 18),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(trn(context, 'Next payout · {date}', {'date': nextPayoutDate(context)}), style: AppText.bodyStrong),
                const SizedBox(height: 2),
                Text(trn(context, 'To {bank} · {amount}', {'bank': bankLabel, 'amount': money(nextPayoutAmount)}),
                    style: AppText.caption.copyWith(fontWeight: FontWeight.w400)),
              ]),
            ),
          ]),
        ),
      ]),
    );
  }
}

// ── Quick actions ─────────────────────────────────────────────────
class _QuickActions extends StatelessWidget {
  const _QuickActions();

  @override
  Widget build(BuildContext context) {
    void push(Widget w) => Navigator.push(context, MaterialPageRoute(builder: (_) => w));
    final items = <(IconData, Color, Color, String, VoidCallback)>[
      (Icons.inventory_2_outlined, AppColors.actionPrimary, AppColors.actionPrimarySubtle, 'Add product', () => push(AddProductScreen())),
      (Icons.tune_rounded, AppColors.warning, AppColors.warningBg, 'Stock', () => push(StockScreen())),
      (Icons.card_giftcard_rounded, AppColors.info, AppColors.infoBg, 'Promotions', () => push(const PromotionsScreen())),
      (Icons.account_balance_wallet_outlined, AppColors.violet, AppColors.violetBg, 'Payouts', () => push(const PayoutsScreen())),
    ];
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      for (final (i, a) in items.indexed) ...[
        if (i > 0) const SizedBox(width: 8),
        Expanded(
          child: AppCard(
            radius: 16,
            padding: const EdgeInsets.fromLTRB(6, 14, 6, 12),
            onTap: a.$5,
            child: Column(children: [
              IconTile(a.$1, fg: a.$2, bg: a.$3, size: 44, radius: 14, iconSize: 22),
              const SizedBox(height: 8),
              Text(
                tr(context, a.$4),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: AppText.caption.copyWith(fontSize: 11.5, fontWeight: FontWeight.w600, color: AppColors.textBody),
              ),
            ]),
          ),
        ),
      ],
    ]);
  }
}

// ── Pending orders ────────────────────────────────────────────────
class _PendingSection extends StatelessWidget {
  const _PendingSection({required this.store});
  final MerchantStore store;

  @override
  Widget build(BuildContext context) {
    final pending = store.pending;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SectionHead(
        'Pending orders',
        badge: pending.isEmpty ? null : trn(context, '{n} waiting', {'n': pending.length}),
        action: 'See all',
        onAction: () => Navigator.push(context, MaterialPageRoute(builder: (_) => PendingOrdersScreen())),
      ),
      const SizedBox(height: 12),
      if (pending.isEmpty)
        const AppCard(
          padding: EdgeInsets.zero,
          child: EmptyState(
            icon: Icons.inbox_outlined,
            title: 'No pending orders',
            body: 'New orders will show up here — keep the app open to hear them.',
          ),
        )
      else
        for (final (i, o) in pending.take(2).indexed) ...[
          if (i > 0) const SizedBox(height: 12),
          _PendingCard(order: o, first: i == 0),
        ],
    ]);
  }
}

class _PendingCard extends StatelessWidget {
  const _PendingCard({required this.order, required this.first});
  final MerchantOrder order;
  final bool first;

  void _accept(BuildContext context) {
    final id = order.id;
    MerchantStore.instance.accept(id);
    showToast(context, trn(context, 'Order {id} accepted', {'id': id}));
    Navigator.push(context, MaterialPageRoute(builder: (_) => OrderDetailScreen(orderId: id)));
  }

  @override
  Widget build(BuildContext context) {
    final o = order;
    final timerColor = first ? AppColors.actionPrimary : AppColors.textSecondary;
    return AppCard(
      radius: 18,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      borderColor: first ? AppColors.actionPrimary : AppColors.borderDefault,
      borderWidth: first ? 1.5 : 1,
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => OrderDetailScreen(orderId: o.id))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          first
              ? Pill('NEW', fg: Colors.white, bg: AppColors.actionPrimary, radius: 10)
              : Pill('WAITING', fg: AppColors.warning, bg: AppColors.warningBg, radius: 10),
          const SizedBox(width: 8),
          Text(o.id, style: mono(14)),
          const Spacer(),
          Icon(Icons.schedule_rounded, size: 14, color: timerColor),
          const SizedBox(width: 4),
          Text(trn(context, 'Accept in {t}', {'t': mmss(o.acceptWithin)}), style: AppText.caption.copyWith(fontWeight: FontWeight.w600, color: timerColor)),
        ]),
        const SizedBox(height: 12),
        Row(children: [
          InitialsAvatar(o.initials, size: 36),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(o.customer, style: AppText.bodyStrong.copyWith(fontSize: 15)),
              const SizedBox(height: 2),
              Text('${tr(context, o.fulfilmentLabel)} · ${tr(context, o.distance)}',
                  maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.caption.copyWith(fontWeight: FontWeight.w400)),
            ]),
          ),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text(money(o.total), style: AppText.h3.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 2),
            Text(tr(context, o.payment), style: AppText.caption.copyWith(fontWeight: FontWeight.w400)),
          ]),
        ]),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(color: AppColors.bgSubtle, borderRadius: BorderRadius.circular(12)),
          child: Row(children: [
            Icon(Icons.inventory_2_outlined, size: 16, color: AppColors.textSecondary),
            const SizedBox(width: 8),
            Expanded(child: Text(o.summary, style: AppText.label.copyWith(fontWeight: FontWeight.w500, color: AppColors.textBody))),
          ]),
        ),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(
            child: AppButton(
              label: 'Reject',
              type: ButtonType.ghost,
              size: ButtonSize.medium,
              onPressed: () => showRejectOrderSheet(context, o.id),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(child: AppButton(label: 'Accept order', size: ButtonSize.medium, onPressed: () => _accept(context))),
        ]),
      ]),
    );
  }
}

// ── Notifications preview ─────────────────────────────────────────
class _NoticesSection extends StatelessWidget {
  const _NoticesSection({required this.store});
  final MerchantStore store;

  static (IconData, Color, Color) _style(NoticeKind k) => switch (k) {
        NoticeKind.order => (Icons.receipt_long_outlined, AppColors.success, AppColors.successBg),
        NoticeKind.stock => (Icons.inventory_2_outlined, AppColors.warning, AppColors.warningBg),
        NoticeKind.payment => (Icons.account_balance_wallet_outlined, AppColors.info, AppColors.infoBg),
        NoticeKind.review => (Icons.star_outline_rounded, AppColors.violet, AppColors.violetBg),
        NoticeKind.store => (Icons.storefront_outlined, AppColors.textSecondary, AppColors.bgMuted),
      };

  @override
  Widget build(BuildContext context) {
    final list = store.notices.take(3).toList();
    final unread = store.unreadCount;
    void openAll() => Navigator.push(context, MaterialPageRoute(builder: (_) => NotificationsScreen()));
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SectionHead(
        'Notifications',
        badge: unread == 0 ? null : trn(context, '{n} new', {'n': unread}),
        action: 'View all',
        onAction: openAll,
      ),
      const SizedBox(height: 12),
      if (list.isEmpty)
        const AppCard(
          padding: EdgeInsets.zero,
          child: EmptyState(icon: Icons.notifications_none_rounded, title: 'You’re all caught up'),
        )
      else
        AppCard(
          radius: 20,
          padding: EdgeInsets.zero,
          child: Column(children: [
            for (final (i, n) in list.indexed)
              InkWell(
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => NotificationDetailScreen(noticeId: n.id))),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    border: i < list.length - 1 ? Border(bottom: BorderSide(color: AppColors.borderDefault)) : null,
                  ),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    () {
                      final s = _style(n.kind);
                      return IconTile(s.$1, fg: s.$2, bg: s.$3, size: 38, radius: 12, iconSize: 18);
                    }(),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(tr(context, n.title), maxLines: 1, overflow: TextOverflow.ellipsis,
                            style: AppText.bodyStrong.copyWith(
                                fontWeight: n.unread ? FontWeight.w700 : FontWeight.w600,
                                color: n.unread ? AppColors.textPrimary : AppColors.textBody)),
                        const SizedBox(height: 2),
                        Text(tr(context, n.body), maxLines: 2, overflow: TextOverflow.ellipsis, style: AppText.caption.copyWith(fontWeight: FontWeight.w400)),
                      ]),
                    ),
                    const SizedBox(width: 8),
                    // Timestamp only — no unread dot. Unread rows read as
                    // unread through the bolder title and darker time.
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(tr(context, n.time),
                          maxLines: 1,
                          style: AppText.caption.copyWith(
                              fontSize: 11,
                              fontWeight: n.unread ? FontWeight.w600 : FontWeight.w400,
                              color: n.unread ? AppColors.textSecondary : AppColors.textDisabled)),
                    ),
                  ]),
                ),
              ),
          ]),
        ),
    ]);
  }
}
