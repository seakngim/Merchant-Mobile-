import 'package:flutter/material.dart';

import '../../core/i18n/tr.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/skeleton.dart';
import '../../data/merchant_store.dart';
import 'dash_widgets.dart';
import 'payouts_screen.dart';

/// One period of mock revenue data.
class _Rev {
  const _Rev({
    required this.gross,
    required this.delta,
    required this.bars,
    required this.labels,
    required this.dayLabels,
    required this.highlight,
    required this.orders,
    required this.cash,
    required this.top,
  });
  final double gross, cash;
  final String delta;
  final List<double> bars;
  final List<String> labels;
  final bool dayLabels;
  final int highlight, orders;
  final List<(String, int)> top;

  double get commission => double.parse((gross * MerchantStore.commissionRate).toStringAsFixed(2));
  double get net => gross - commission;
  double get online => gross - cash;
}

const _periods = [
  _Rev(
    gross: 486.20,
    delta: '+12% vs last Wed',
    bars: [46, 58, 64, 72, 60, 52, 40],
    labels: ['Thu', 'Fri', 'Sat', 'Sun', 'Mon', 'Tue', 'Wed'],
    dayLabels: true,
    highlight: 6,
    orders: 24,
    cash: 198.40,
    top: [('Butter croissant', 28), ('Iced latte', 19), ('Birthday cake (M)', 14), ('Macarons (6)', 9)],
  ),
  _Rev(
    gross: 2727.53,
    delta: '+9% vs last week',
    bars: [62, 66, 75, 100, 80, 71, 51],
    labels: ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'],
    dayLabels: true,
    highlight: 2,
    orders: 142,
    cash: 1118.30,
    top: [('Almond croissant', 24), ('Croissant', 19), ('Iced latte', 16), ('Red velvet slice', 11)],
  ),
  _Rev(
    gross: 10432.80,
    delta: '+6% vs August',
    bars: [2280, 2510, 2930, 2712],
    labels: ['Wk 1', 'Wk 2', 'Wk 3', 'Wk 4'],
    dayLabels: false,
    highlight: 3,
    orders: 548,
    cash: 4277.45,
    top: [('Almond croissant', 22), ('Croissant', 18), ('Iced latte', 15), ('Birthday cake (M)', 12)],
  ),
];

// ── MR1 · Revenue ─────────────────────────────────────────────────
class RevenueScreen extends StatefulWidget {
  const RevenueScreen({super.key});

  @override
  State<RevenueScreen> createState() => _RevenueScreenState();
}

class _RevenueScreenState extends State<RevenueScreen> {
  int _period = 0;

  String _caption(BuildContext c) => switch (_period) {
        0 => trn(c, 'Today · {date}', {'date': dayMonth(c, 23, 'Sep', wd: 'Wed')}),
        1 => trn(c, 'This week · {range}', {'range': dateRange(c, 21, 'Sep', 27, 'Sep')}),
        _ => tr(c, 'September 2026'),
      };

  @override
  Widget build(BuildContext context) {
    final d = _periods[_period];
    final avg = d.orders == 0 ? 0.0 : d.gross / d.orders;
    final maxTop = d.top.first.$2;
    final row = const EdgeInsets.symmetric(vertical: 11);
    return Scaffold(
      backgroundColor: AppColors.bgMuted,
      appBar: const MerchantBar('Revenue'),
      body: LoadingGate(
        id: 'revenue',
        skeleton: const ListSkeleton(tabs: 3, summary: true, rows: 4),
        child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 40),
        children: [
          PeriodTabs(
            labels: const ['Today', 'This week', 'September'],
            selected: _period,
            onSelected: (i) => setState(() => _period = i),
            bg: AppColors.borderDefault.withValues(alpha: 0.5),
          ),
          const SizedBox(height: 12),
          AppCard(
            padding: const EdgeInsets.all(18),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(_caption(context), style: AppText.label.copyWith(fontWeight: FontWeight.w500, color: AppColors.textSecondary)),
              const SizedBox(height: 8),
              CapsLabel('Net revenue', color: AppColors.textSecondary, tracking: 0.4),
              const SizedBox(height: 8),
              Wrap(crossAxisAlignment: WrapCrossAlignment.center, spacing: 8, runSpacing: 4, children: [
                Text(money(d.net), style: AppText.display.copyWith(letterSpacing: -0.8)),
                DeltaPill(tr(context, d.delta)),
              ]),
              const SizedBox(height: 16),
              MiniBarChart(
                values: d.bars,
                labels: [for (final l in d.labels) d.dayLabels ? dayShort(context, l) : tr(context, l)],
                highlight: d.highlight,
                maxHeight: 72,
                gap: 8,
                barColor: AppColors.bgMuted,
                radius: BorderRadius.circular(6),
              ),
            ]),
          ),
          const SizedBox(height: 16),
          const CapsLabel('Breakdown'),
          const SizedBox(height: 10),
          TableCard(children: [
            KvRow(tr(context, 'Gross sales'), money(d.gross), padding: row),
            KvRow(tr(context, 'Red Ant commission (15%)'), money(-d.commission), valueColor: AppColors.danger, padding: row),
            KvRow(tr(context, 'Orders'), '${d.orders}', padding: row),
            KvRow(tr(context, 'Average order'), money(avg), padding: row),
            KvRow(tr(context, 'Net revenue'), money(d.net), valueColor: AppColors.success, strong: true, divider: false, padding: row),
          ]),
          const SizedBox(height: 16),
          const CapsLabel('By payment method'),
          const SizedBox(height: 10),
          TableCard(children: [
            _MethodRow(icon: Icons.account_balance_wallet_outlined, label: tr(context, 'Cash on delivery'), amount: d.cash, share: d.cash / d.gross),
            _MethodRow(icon: Icons.credit_card_rounded, label: tr(context, 'Online (KHQR, card)'), amount: d.online, share: d.online / d.gross, divider: false),
          ]),
          const SizedBox(height: 16),
          CapsLabel('${tr(context, 'Top sellers')} · ${tr(context, 'Share of sales')}'),
          const SizedBox(height: 10),
          TableCard(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            children: [
              for (final (i, t) in d.top.indexed) ...[
                if (i > 0) const SizedBox(height: 12),
                Row(children: [
                  Expanded(child: Text(t.$1, style: AppText.body.copyWith(fontWeight: FontWeight.w500))),
                  Text('${t.$2}%', style: AppText.bodyStrong),
                ]),
                const SizedBox(height: 6),
                ShareBar(t.$2 / maxTop * 0.9),
              ],
            ],
          ),
          const SizedBox(height: 12),
          AppCard(
            radius: 16,
            padding: const EdgeInsets.all(14),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PayoutsScreen())),
            child: Row(children: [
              IconTile(Icons.account_balance_wallet_outlined, fg: AppColors.success, bg: AppColors.successBg, size: 40, radius: 12, iconSize: 20),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(tr(context, 'Payouts'), style: AppText.bodyStrong.copyWith(fontSize: 15)),
                  const SizedBox(height: 2),
                  Text(trn(context, 'Next: {date} · {amount}', {'date': nextPayoutDate(context), 'amount': money(nextPayoutAmount)}),
                      style: AppText.caption.copyWith(fontWeight: FontWeight.w400)),
                ]),
              ),
              Icon(Icons.chevron_right_rounded, size: 20, color: AppColors.textSecondary),
            ]),
          ),
        ],
      ),
      ),
    );
  }
}

class _MethodRow extends StatelessWidget {
  const _MethodRow({required this.icon, required this.label, required this.amount, required this.share, this.divider = true});
  final IconData icon;
  final String label;
  final double amount, share;
  final bool divider;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(border: divider ? Border(bottom: BorderSide(color: AppColors.borderDefault)) : null),
        child: Row(children: [
          IconTile(icon, fg: AppColors.textSecondary, bg: AppColors.bgSubtle, size: 32, radius: 10, iconSize: 16),
          const SizedBox(width: 12),
          Expanded(child: Text(label, style: AppText.body.copyWith(fontWeight: FontWeight.w500))),
          Text('${money(amount)} · ${(share * 100).round()}%', style: AppText.bodyStrong),
        ]),
      );
}
