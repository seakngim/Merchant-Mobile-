import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/i18n/tr.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/skeleton.dart';
import '../../data/merchant_store.dart';
import '../payouts/payout_account_screen.dart';
import '../payouts/payout_account_state.dart';
import '../payouts/payout_schedule_screen.dart';
import 'dash_widgets.dart';

/// Mock payout data (Figma MR2 / MR3).
class Payout {
  const Payout({
    required this.id,
    required this.day,
    required this.month,
    required this.from,
    required this.fromMonth,
    required this.to,
    required this.toMonth,
    required this.orders,
    required this.net,
    required this.sentAt,
  });
  final String id, month, fromMonth, toMonth, sentAt;
  final int day, from, to, orders;
  final double net;

  double get gross => double.parse((net / (1 - MerchantStore.commissionRate)).toStringAsFixed(2));
  double get commission => gross - net;
  String get reference => 'PO-M-2026-$id-7710';

  /// "Mon 21 Sep"
  String date(BuildContext c) => dayMonth(c, day, month, wd: 'Mon');

  /// "14 – 20 Sep"
  String period(BuildContext c) => dateRange(c, from, fromMonth, to, toMonth);
}

const nextPayoutAmount = 2318.40;
const bankLabel = 'ABA ••• 7710';

const payoutHistory = [
  Payout(id: '0921', day: 21, month: 'Sep', from: 14, fromMonth: 'Sep', to: 20, toMonth: 'Sep', orders: 118, net: 2105.10, sentAt: '09:04'),
  Payout(id: '0914', day: 14, month: 'Sep', from: 7, fromMonth: 'Sep', to: 13, toMonth: 'Sep', orders: 109, net: 1987.35, sentAt: '09:02'),
  Payout(id: '0907', day: 7, month: 'Sep', from: 31, fromMonth: 'Aug', to: 6, toMonth: 'Sep', orders: 121, net: 2240.80, sentAt: '09:05'),
  Payout(id: '0831', day: 31, month: 'Aug', from: 24, fromMonth: 'Aug', to: 30, toMonth: 'Aug', orders: 102, net: 1876.20, sentAt: '09:01'),
];

/// "Mon 28 Sep" — next payout date.
String nextPayoutDate(BuildContext c) => dayMonth(c, 28, 'Sep', wd: 'Mon');

// ── MR2 · Payouts ─────────────────────────────────────────────────
class PayoutsScreen extends StatelessWidget {
  const PayoutsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    void push(Widget w) => Navigator.push(context, MaterialPageRoute(builder: (_) => w));
    return Scaffold(
      backgroundColor: AppColors.bgMuted,
      appBar: const MerchantBar('Payouts'),
      body: LoadingGate(
        id: 'payouts',
        skeleton: const ListSkeleton(summary: true, rows: 5),
        child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(color: AppColors.bgInverse, borderRadius: BorderRadius.circular(18)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(trn(context, 'Next payout · {date}', {'date': nextPayoutDate(context)}).toUpperCase(),
                  style: AppText.overline.copyWith(color: Colors.white, letterSpacing: 0.4)),
              const SizedBox(height: 10),
              Text(money(nextPayoutAmount), style: AppText.display.copyWith(color: Colors.white, letterSpacing: 0)),
              const SizedBox(height: 10),
              Text(
                trn(context, 'Sales {range} · net after commission · arrives by 12:00', {'range': dateRange(context, 21, 'Sep', 27, 'Sep')}),
                style: AppText.caption.copyWith(color: Colors.white, fontWeight: FontWeight.w400),
              ),
            ]),
          ),
          const SizedBox(height: 12),
          ListenableBuilder(
            listenable: PayoutAccountState.instance,
            builder: (context, _) {
              final ps = PayoutAccountState.instance;
              final acct = ps.current;
              return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                _LinkCard(
                  icon: Icons.credit_card_rounded,
                  fg: AppColors.info,
                  bg: AppColors.infoBg,
                  title: acct.label,
                  sub: trn(context, '{name} · verified', {'name': acct.holder}),
                  action: 'Change',
                  onTap: () => push(const PayoutAccountScreen()),
                ),
                const SizedBox(height: 12),
                _LinkCard(
                  icon: Icons.calendar_today_outlined,
                  fg: AppColors.textSecondary,
                  bg: AppColors.bgSubtle,
                  title: payoutFrequencyLabel(context, ps.frequency),
                  sub: tr(context, switch (ps.frequency) {
                    PayoutFrequency.daily => 'Yesterday’s sales, Monday to Friday. Weekend sales are paid on Monday.',
                    PayoutFrequency.weekly => 'Covers Monday–Sunday sales of the previous week',
                    PayoutFrequency.monthly => 'All sales from the previous month in one payout.',
                  }),
                  action: 'Change',
                  onTap: () => push(const PayoutScheduleScreen()),
                ),
              ]);
            },
          ),
          const SizedBox(height: 16),
          const CapsLabel('Payout history'),
          const SizedBox(height: 10),
          TableCard(children: [
            for (final (i, p) in payoutHistory.indexed)
              InkWell(
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => PayoutDetailScreen(payoutId: p.id))),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    border: i < payoutHistory.length - 1 ? Border(bottom: BorderSide(color: AppColors.borderDefault)) : null,
                  ),
                  child: Row(children: [
                    IconTile(Icons.check_circle_outline_rounded, fg: AppColors.success, bg: AppColors.successBg, size: 34, radius: 10, iconSize: 18),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(p.date(context), style: AppText.bodyStrong.copyWith(fontSize: 15)),
                        const SizedBox(height: 2),
                        Text(trn(context, '{range} · {n} orders', {'range': p.period(context), 'n': p.orders}), style: AppText.caption.copyWith(fontWeight: FontWeight.w400)),
                      ]),
                    ),
                    Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                      Text(money(p.net), style: AppText.title.copyWith(fontSize: 15)),
                      const SizedBox(height: 2),
                      Text(tr(context, 'Paid'), style: AppText.caption.copyWith(color: AppColors.success)),
                    ]),
                    const SizedBox(width: 8),
                    Icon(Icons.chevron_right_rounded, size: 18, color: AppColors.textSecondary),
                  ]),
                ),
              ),
          ]),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(color: AppColors.infoBg, borderRadius: BorderRadius.circular(14)),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(Icons.info_outline_rounded, size: 16, color: AppColors.info),
              const SizedBox(width: 10),
              Expanded(
                child: Text(tr(context, 'Cash-on-delivery orders are collected by riders and included in your weekly payout.'),
                    style: AppText.caption.copyWith(color: AppColors.textBody, fontWeight: FontWeight.w400, height: 1.4)),
              ),
            ]),
          ),
        ],
      ),
      ),
    );
  }
}

class _LinkCard extends StatelessWidget {
  const _LinkCard({required this.icon, required this.fg, required this.bg, required this.title, required this.sub, required this.action, required this.onTap});
  final IconData icon;
  final Color fg, bg;
  final String title, sub, action;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => AppCard(
        radius: 16,
        padding: const EdgeInsets.all(14),
        onTap: onTap,
        child: Row(children: [
          IconTile(icon, fg: fg, bg: bg, size: 40, radius: 12, iconSize: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: AppText.bodyStrong.copyWith(fontSize: 15)),
              const SizedBox(height: 2),
              Text(sub, style: AppText.caption.copyWith(fontWeight: FontWeight.w400)),
            ]),
          ),
          const SizedBox(width: 8),
          Text(tr(context, action), style: AppText.bodyStrong.copyWith(color: AppColors.textLink)),
        ]),
      );
}

// ── MR3 · Payout detail ───────────────────────────────────────────
class PayoutDetailScreen extends StatelessWidget {
  const PayoutDetailScreen({super.key, this.payoutId = '0921'});
  final String payoutId;

  @override
  Widget build(BuildContext context) {
    final p = payoutHistory.firstWhere((x) => x.id == payoutId, orElse: () => payoutHistory.first);
    final row = const EdgeInsets.symmetric(vertical: 12);
    return Scaffold(
      backgroundColor: AppColors.bgMuted,
      appBar: const MerchantBar('Payout'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
        children: [
          AppCard(
            padding: const EdgeInsets.fromLTRB(18, 20, 18, 18),
            child: Column(children: [
              Pill.success('PAID', icon: Icons.check_rounded),
              const SizedBox(height: 8),
              Text(money(p.net), style: AppText.display.copyWith(fontSize: 34)),
              const SizedBox(height: 6),
              Text(
                trn(context, 'Sent to {bank} · {date}, {time}', {'bank': 'ABA Bank ••• 7710', 'date': p.date(context), 'time': p.sentAt}),
                textAlign: TextAlign.center,
                style: AppText.label.copyWith(fontWeight: FontWeight.w400, color: AppColors.textSecondary),
              ),
            ]),
          ),
          const SizedBox(height: 12),
          TableCard(children: [
            KvRow(tr(context, 'Sales period'), '${p.period(context)} 2026', padding: row),
            KvRow(tr(context, 'Orders'), '${p.orders}', padding: row),
            KvRow(tr(context, 'Gross sales'), money(p.gross), padding: row),
            KvRow(tr(context, 'Red Ant commission (15%)'), money(-p.commission), valueColor: AppColors.danger, padding: row),
            KvRow(tr(context, 'Net paid'), money(p.net), valueColor: AppColors.success, strong: true, divider: false, padding: row),
          ]),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
            decoration: BoxDecoration(color: AppColors.bgSubtle, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.bgMuted)),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(tr(context, 'Reference'), style: AppText.caption.copyWith(fontWeight: FontWeight.w400)),
                  const SizedBox(height: 2),
                  Text(p.reference, style: AppText.bodyStrong.copyWith(fontSize: 15)),
                ]),
              ),
              IconButton(
                tooltip: tr(context, 'Copy'),
                icon: Icon(Icons.copy_rounded, size: 20, color: AppColors.textSecondary),
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: p.reference));
                  showToast(context, 'Reference copied');
                },
              ),
            ]),
          ),
          const SizedBox(height: 12),
          AppButton(
            label: 'Download statement (PDF)',
            type: ButtonType.ghost,
            icon: Icons.download_rounded,
            onPressed: () => showToast(context, trn(context, 'Saved to Files · {file}', {'file': 'payout_${p.id}.pdf'})),
          ),
        ],
      ),
    );
  }
}
