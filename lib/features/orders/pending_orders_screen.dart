import 'package:flutter/material.dart';

import '../../core/i18n/tr.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/skeleton.dart';
import '../../data/merchant_store.dart';
import '../../data/models.dart';
import 'order_detail_screen.dart';
import 'order_widgets.dart';
import 'reject_order_sheet.dart';
import '../../core/utils/responsive.dart';

/// MO1 · Pending orders — live "Accept in m:ss" countdowns.
class PendingOrdersScreen extends StatefulWidget {
  const PendingOrdersScreen({super.key});

  @override
  State<PendingOrdersScreen> createState() => _PendingOrdersScreenState();
}

class _PendingOrdersScreenState extends State<PendingOrdersScreen> {
  int _filter = 0; // All / Delivery / Pickup

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppColors.bgMuted,
        appBar: const MerchantBar('Pending orders'),
        body: LoadingGate(
          id: 'pending-orders',
          skeleton: const OrdersSkeleton(),
          child: ListenableBuilder(
          listenable: MerchantStore.instance,
          builder: (context, _) {
            final all = MerchantStore.instance.pending;
            final delivery = all.where((o) => o.fulfilment == Fulfilment.delivery).toList();
            final pickup = all.where((o) => o.fulfilment == Fulfilment.pickup).toList();
            final list = [all, delivery, pickup][_filter];
            return ListView(
              padding: const EdgeInsets.only(top: 12, bottom: 32),
              children: [
                FilterChips(
                  labels: const ['All', 'Delivery', 'Pickup'],
                  counts: [all.length, delivery.length, pickup.length],
                  selected: _filter,
                  onSelected: (i) => setState(() => _filter = i),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: spaced([
                    InfoBanner(
                      icon: Icons.schedule_rounded,
                      text: tr(context, 'Orders not accepted before the timer runs out are cancelled and the customer is refunded.'),
                    ),
                    if (list.isEmpty)
                      const EmptyState(icon: Icons.inbox_outlined, title: 'No pending orders', body: 'New orders will show up here.')
                    else
                      ResponsiveCardGrid(children: [for (final o in list) PendingOrderCard(order: o)]),
                  ])),
                ),
              ],
            );
          },
        ),
        ),
      );
}

/// One MO1 card: NEW / WAITING pill, timer, customer, items, Reject / Accept.
class PendingOrderCard extends StatelessWidget {
  const PendingOrderCard({super.key, required this.order});
  final MerchantOrder order;

  @override
  Widget build(BuildContext context) {
    final o = order;
    final timerColor = o.isNew ? AppColors.actionPrimary : AppColors.textSecondary;
    return AppCard(
      radius: 18,
      borderColor: o.isNew ? AppColors.actionPrimary : AppColors.borderDefault,
      borderWidth: o.isNew ? 1.5 : 1,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => OrderDetailScreen(orderId: o.id))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: spaced([
        Row(children: [
          o.isNew
              ? Pill('NEW', fg: Colors.white, bg: AppColors.actionPrimary, radius: 10)
              : Pill('WAITING', fg: AppColors.warning, bg: AppColors.warningBg, radius: 10),
          const SizedBox(width: 8),
          Expanded(child: Text(o.id, maxLines: 1, overflow: TextOverflow.ellipsis, style: mono(14))),
          const SizedBox(width: 8),
          Icon(Icons.schedule_rounded, size: 14, color: timerColor),
          const SizedBox(width: 4),
          Text(
            o.acceptWithin > 0 ? trn(context, 'Accept in {t}', {'t': mmss(o.acceptWithin)}) : tr(context, 'Time’s up'),
            style: AppText.caption.copyWith(color: timerColor, fontWeight: FontWeight.w600),
          ),
        ]),
        Row(children: [
          InitialsAvatar(o.initials, size: 36),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(o.customer, style: AppText.bodyLarge.copyWith(fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
              Text(fulfilLine(context, o), style: AppText.caption.copyWith(fontWeight: FontWeight.w400)),
            ]),
          ),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text(money(o.total), style: AppText.h3.copyWith(fontWeight: FontWeight.w800)),
            Text(tr(context, o.payment), style: AppText.caption.copyWith(fontWeight: FontWeight.w400)),
          ]),
        ]),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(color: AppColors.bgSubtle, borderRadius: BorderRadius.circular(12)),
          child: Row(children: [
            Icon(Icons.inventory_2_outlined, size: 16, color: AppColors.textSecondary),
            const SizedBox(width: 8),
            Expanded(child: Text(o.summary, style: AppText.label.copyWith(color: AppColors.textBody, fontWeight: FontWeight.w500))),
          ]),
        ),
        Row(children: [
          Expanded(
            child: AppButton(label: 'Reject', type: ButtonType.ghost, onPressed: () => showRejectOrderSheet(context, o.id)),
          ),
          const SizedBox(width: 10),
          Expanded(child: AppButton(label: 'Accept order', onPressed: () => acceptOrder(context, o.id))),
        ]),
      ])),
    );
  }
}
