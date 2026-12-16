import 'package:flutter/material.dart';

import '../../core/i18n/tr.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/skeleton.dart';
import '../../data/merchant_store.dart';
import '../../data/mock_data.dart';
import '../../data/models.dart';
import 'order_detail_screen.dart';
import 'order_widgets.dart';
import '../shell/merchant_shell.dart';
import '../../core/utils/responsive.dart';

/// OR1 · Orders tab — New / Preparing / Ready / Completed with counts.
class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key});

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  int _tab = 0;
  bool _searching = false;
  String _query = '';
  final _search = TextEditingController();

  static const _tabs = ['New', 'Preparing', 'Ready', 'Completed'];

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<MerchantOrder> _ordersFor(int tab) {
    final s = MerchantStore.instance;
    return switch (tab) {
      0 => s.byStatus(OrderStatus.pending),
      1 => s.byStatus(OrderStatus.preparing),
      2 => s.byStatus(OrderStatus.ready),
      _ => s.orders.where((o) => o.status == OrderStatus.pickedUp || o.status == OrderStatus.completed).toList(),
    };
  }

  bool _matches(MerchantOrder o) {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return o.id.toLowerCase().contains(q) || o.customer.toLowerCase().contains(q) || o.summary.toLowerCase().contains(q);
  }

  void _toggleSearch() => setState(() {
        _searching = !_searching;
        if (!_searching) {
          _search.clear();
          _query = '';
        }
      });

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppColors.bgMuted,
        appBar: MerchantBar('Orders', onBack: () => MerchantShell.backToHome(context), actions: [
          SquareButton(icon: _searching ? Icons.close_rounded : Icons.search_rounded, tooltip: 'Search', onTap: _toggleSearch),
        ]),
        body: LoadingGate(
          id: 'orders',
          skeleton: const OrdersSkeleton(),
          child: ListenableBuilder(
          listenable: MerchantStore.instance,
          builder: (context, _) {
            final store = MerchantStore.instance;
            final list = _ordersFor(_tab).where(_matches).toList();
            final counts = [for (var i = 0; i < 4; i++) _ordersFor(i).length];
            return ListView(
              padding: EdgeInsets.fromLTRB(16, 16, 16, MerchantTabBar.clearance(context)),
              children: spaced([
                if (_searching)
                  TextField(
                    controller: _search,
                    autofocus: true,
                    onChanged: (v) => setState(() => _query = v),
                    style: AppText.bodyLarge.copyWith(color: AppColors.textPrimary),
                    decoration: InputDecoration(
                      hintText: tr(context, 'Search order number or customer'),
                      prefixIcon: Icon(Icons.search_rounded, size: 20, color: AppColors.textSecondary),
                    ),
                  ),
                // Summary
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: AppColors.bgCanvas,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.borderDefault),
                  ),
                  child: Row(children: [
                    Icon(Icons.calendar_today_outlined, size: 16, color: AppColors.textSecondary),
                    const SizedBox(width: 10),
                    Expanded(child: Text(trn(context, 'Today · {d}', {'d': Mock.today}), style: AppText.label)),
                    Text(
                      trn(context, '{n} orders · {m}', {'n': store.todayOrders, 'm': money(store.grossToday)}),
                      style: AppText.label.copyWith(color: AppColors.textLink, fontWeight: FontWeight.w700),
                    ),
                  ]),
                ),
                // Status tabs
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: AppColors.bgSubtle,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.borderDefault),
                  ),
                  child: Row(children: [
                    for (final (i, t) in _tabs.indexed) ...[
                      if (i > 0) const SizedBox(width: 4),
                      Expanded(child: _StatusTab(label: t, count: counts[i], selected: i == _tab, onTap: () => setState(() => _tab = i))),
                    ],
                  ]),
                ),
                if (list.isEmpty)
                  EmptyState(
                    icon: Icons.receipt_long_outlined,
                    title: _query.isNotEmpty ? 'No matching orders' : 'No orders here yet',
                    body: _query.isNotEmpty ? 'Try another order number or name.' : 'Orders will show up here as they move along.',
                  )
                else
                  // 1 column on phones, 2–3 on tablet / desktop.
                  ResponsiveCardGrid(children: [for (final o in list) _OrderCard(order: o)]),
              ], 12),
            );
          },
        ),
        ),
      );
}

class _StatusTab extends StatelessWidget {
  const _StatusTab({required this.label, required this.count, required this.selected, required this.onTap});
  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        selected: selected,
        button: true,
        child: Material(
          color: selected ? AppColors.bgCanvas : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          elevation: selected ? 1 : 0,
          shadowColor: const Color(0x14000000),
          child: InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 7),
              child: Column(children: [
                Text('$count', style: AppText.title.copyWith(fontSize: 15, color: selected ? AppColors.textLink : AppColors.textPrimary)),
                const SizedBox(height: 1),
                Text(tr(context, label),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.caption.copyWith(
                      fontSize: 11,
                      color: selected ? AppColors.actionPrimary : AppColors.textSecondary,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                    )),
              ]),
            ),
          ),
        ),
      );
}

/// OR1 list card.
class _OrderCard extends StatelessWidget {
  const _OrderCard({required this.order});
  final MerchantOrder order;

  @override
  Widget build(BuildContext context) {
    final o = order;
    final rider = firstName(riderOf(o));
    final (String pill, Color pillFg, Color pillBg, IconData icon, Color color, String status) = switch (o.status) {
      OrderStatus.pending => (
          'NEW',
          AppColors.actionPrimary,
          AppColors.actionPrimarySubtle,
          Icons.schedule_rounded,
          o.isNew ? AppColors.actionPrimary : AppColors.warning,
          o.acceptWithin > 0 ? trn(context, 'Accept in {t}', {'t': mmss(o.acceptWithin)}) : tr(context, 'Time’s up'),
        ),
      OrderStatus.preparing => (
          'PREPARING',
          AppColors.warning,
          AppColors.warningBg,
          Icons.local_fire_department_outlined,
          AppColors.warning,
          trn(context, 'Preparing · ready by {t}', {'t': readyBy(o)}),
        ),
      OrderStatus.ready => (
          'READY',
          AppColors.success,
          AppColors.successBg,
          Icons.pedal_bike_rounded,
          AppColors.success,
          trn(context, 'Ready · waiting for {name}', {'name': rider}),
        ),
      OrderStatus.pickedUp => (
          'PICKED UP',
          AppColors.infoText,
          AppColors.infoBg,
          Icons.pedal_bike_rounded,
          AppColors.info,
          trn(context, 'On the way with {name}', {'name': rider}),
        ),
      OrderStatus.completed => (
          'DONE',
          AppColors.textSecondary,
          AppColors.bgMuted,
          Icons.check_circle_outline_rounded,
          AppColors.textSecondary,
          tr(context, 'Delivered'),
        ),
      OrderStatus.rejected => (
          'REJECTED',
          AppColors.danger,
          AppColors.dangerBg,
          Icons.cancel_outlined,
          AppColors.danger,
          tr(context, 'Order rejected'),
        ),
    };
    final highlight = o.status == OrderStatus.pending && o.isNew;
    return AppCard(
      radius: 16,
      borderColor: highlight ? AppColors.actionPrimary : AppColors.borderDefault,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => OrderDetailScreen(orderId: o.id))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: spaced([
        Row(children: [
          Pill(pill, fg: pillFg, bg: pillBg, radius: 6),
          const SizedBox(width: 8),
          // Long translated pills (Khmer/Chinese) or big fonts: the ID shrinks
          // with an ellipsis instead of overflowing the row.
          Expanded(child: Text(o.id, maxLines: 1, overflow: TextOverflow.ellipsis, style: mono(13, weight: FontWeight.w700))),
          const SizedBox(width: 8),
          Text(o.placedAt, style: AppText.caption.copyWith(color: AppColors.textDisabled)),
        ]),
        Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${o.customer} · ${fulfilLine(context, o)}', maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.label),
              const SizedBox(height: 2),
              Text(o.summary, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.caption.copyWith(fontWeight: FontWeight.w400)),
            ]),
          ),
          const SizedBox(width: 8),
          Text(money(o.total), style: AppText.title.copyWith(fontSize: 15)),
        ]),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(color: AppColors.bgSubtle, borderRadius: BorderRadius.circular(10)),
          child: Row(children: [
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 6),
            Expanded(child: Text(status, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.caption.copyWith(color: color, fontWeight: FontWeight.w600))),
            Icon(Icons.chevron_right_rounded, size: 16, color: AppColors.textDisabled),
          ]),
        ),
      ], 8)),
    );
  }
}
