import 'package:flutter/material.dart';

import '../../core/i18n/tr.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/skeleton.dart';
import '../../data/merchant_store.dart';
import '../dashboard/dash_widgets.dart';
import '../dashboard/revenue_screen.dart';
import '../dashboard/payouts_screen.dart';
import '../shell/merchant_shell.dart';
import 'export_report_sheet.dart';
import 'sales_export.dart';

/// One reporting period of mock data (Figma RP1).
class _Report {
  const _Report({
    required this.net,
    required this.netDelta,
    required this.orders,
    required this.ordersDelta,
    required this.avg,
    required this.avgDelta,
    required this.cancel,
    required this.cancelDelta,
    required this.chartTitle,
    required this.bars,
    required this.labels,
    required this.labelKind,
    required this.best,
    required this.bestAmount,
    required this.delivery,
    required this.products,
    required this.ratingSub,
  });
  final double net, avg, bestAmount;
  final int orders, delivery, best;
  final String netDelta, ordersDelta, avgDelta, cancel, cancelDelta, chartTitle, ratingSub;
  final List<double> bars;
  final List<String> labels;

  /// 0 = weekday keys, 1 = translatable keys ("Wk 1"), 2 = raw (hours).
  final int labelKind;

  /// (name, sales, sold) — null means "use today's live store data".
  final List<(String, double, int)>? products;
}

const _reports = [
  _Report(
    net: 413.27,
    netDelta: '+12%',
    orders: 24,
    ordersDelta: '+3',
    avg: 20.26,
    avgDelta: '+\$1.10',
    cancel: '0.0%',
    cancelDelta: '−1.4%',
    chartTitle: 'Sales today',
    bars: [22, 48, 96, 61, 70, 88, 42],
    labels: ['8:00', '10:00', '12:00', '14:00', '16:00', '18:00', '20:00'],
    labelKind: 2,
    best: 2,
    bestAmount: 96,
    delivery: 71,
    products: null,
    ratingSub: '326 reviews · 2 new today',
  ),
  _Report(
    net: 2318.40,
    netDelta: '+9%',
    orders: 142,
    ordersDelta: '+11',
    avg: 19.10,
    avgDelta: '−\$0.40',
    cancel: '1.4%',
    cancelDelta: '−0.3%',
    chartTitle: 'Sales this week',
    bars: [71, 75, 85, 100, 91, 80, 58],
    labels: ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'],
    labelKind: 0,
    best: 3,
    bestAmount: 420,
    delivery: 68,
    products: [
      ('Almond croissant', 336.00, 96),
      ('Croissant', 264.00, 88),
      ('Iced latte', 222.00, 74),
      ('Red velvet slice', 155.00, 31),
      ('Birthday cake (M)', 128.00, 4),
    ],
    ratingSub: '326 reviews · 12 new this week',
  ),
  _Report(
    net: 8867.88,
    netDelta: '+6%',
    orders: 548,
    ordersDelta: '+32',
    avg: 19.04,
    avgDelta: '−\$0.22',
    cancel: '1.6%',
    cancelDelta: '+0.2%',
    chartTitle: 'Sales this month',
    bars: [2280, 2510, 2930, 2712],
    labels: ['Wk 1', 'Wk 2', 'Wk 3', 'Wk 4'],
    labelKind: 1,
    best: 2,
    bestAmount: 2930,
    delivery: 66,
    products: [
      ('Almond croissant', 1302.00, 372),
      ('Croissant', 1035.00, 345),
      ('Iced latte', 870.00, 290),
      ('Birthday cake (M)', 634.00, 20),
      ('Red velvet slice', 590.00, 118),
    ],
    ratingSub: '326 reviews · 41 new this month',
  ),
];

/// RP1 · Merchant — Reports (tab 3).
class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  int _period = 1;

  String _range(BuildContext c) => switch (_period) {
        0 => dayMonth(c, 23, 'Sep', wd: 'Wed'),
        1 => dateRange(c, 21, 'Sep', 27, 'Sep', wd1: 'Mon', wd2: 'Sun'),
        _ => dateRange(c, 1, 'Sep', 30, 'Sep'),
      };

  String _label(BuildContext c, _Report r, int i) => switch (r.labelKind) {
        0 => dayShort(c, r.labels[i]),
        1 => tr(c, r.labels[i]),
        _ => r.labels[i].split(':').first,
      };

  String _bestLabel(BuildContext c, _Report r) => tr(c, r.labels[r.best]);

  @override
  Widget build(BuildContext context) {
    final r = _reports[_period];
    final store = MerchantStore.instance;
    final products = r.products ??
        [
          for (final p in ([...store.products]..sort((a, b) => b.soldToday.compareTo(a.soldToday))).take(5))
            (p.name, p.price * p.soldToday, p.soldToday),
        ];
    final maxSold = products.fold<int>(1, (m, p) => p.$3 > m ? p.$3 : m);
    final range = _range(context);

    return Scaffold(
      backgroundColor: AppColors.bgMuted,
      appBar: MerchantBar(
        'Reports',
        onBack: () => MerchantShell.backToHome(context),
        actions: [
          Tooltip(
            message: tr(context, 'Export report'),
            child: Material(
              color: AppColors.actionPrimarySubtle,
              borderRadius: BorderRadius.circular(12),
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => showExportReportSheet(
                  context,
                  range: range,
                  // The period on screen, as a real PDF / CSV.
                  export: SalesExport(
                    kind: _period,
                    period: switch (_period) { 0 => 'Wed 23 Sep 2026', 1 => '21 – 27 Sep 2026', _ => '1 – 30 Sep 2026' },
                    net: r.net,
                    orders: r.orders,
                    avg: r.avg,
                    cancelPct: double.tryParse(r.cancel.replaceAll('%', '')) ?? 0,
                    deliveryPct: r.delivery,
                    chartTitle: r.chartTitle,
                    bars: r.bars,
                    labels: r.labels,
                    best: r.best,
                    products: products,
                  ),
                ),
                child: SizedBox(width: 40, height: 40, child: Icon(Icons.download_rounded, size: 20, color: AppColors.textLink)),
              ),
            ),
          ),
        ],
      ),
      body: LoadingGate(
        id: 'reports',
        skeleton: const ReportsSkeleton(),
        child: ListView(
        padding: EdgeInsets.fromLTRB(16, 14, 16, MerchantTabBar.clearance(context)),
        children: [
          PeriodTabs(
            labels: const ['Today', 'This week', 'This month'],
            selected: _period,
            onSelected: (i) => setState(() => _period = i),
            redSelected: true,
            bg: AppColors.bgSubtle,
            bordered: true,
            fontSize: 13,
          ),
          const SizedBox(height: 14),
          Row(children: [
            Icon(Icons.calendar_today_outlined, size: 14, color: AppColors.textSecondary),
            const SizedBox(width: 6),
            Text(range, style: AppText.caption),
          ]),
          const SizedBox(height: 14),
          Row(children: [
            Expanded(child: _Kpi(icon: Icons.account_balance_wallet_outlined, label: 'Net sales', value: money(r.net), delta: r.netDelta)),
            const SizedBox(width: 10),
            Expanded(child: _Kpi(icon: Icons.inventory_2_outlined, label: 'Orders', value: '${r.orders}', delta: r.ordersDelta)),
          ]),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(child: _Kpi(icon: Icons.trending_up_rounded, label: 'Avg order', value: money(r.avg), delta: r.avgDelta)),
            const SizedBox(width: 10),
            Expanded(child: _Kpi(icon: Icons.cancel_outlined, label: 'Cancel rate', value: r.cancel, delta: r.cancelDelta, good: null)),
          ]),
          const SizedBox(height: 14),
          // Sales chart
          AppCard(
            radius: 16,
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                Expanded(child: Text(tr(context, r.chartTitle), style: AppText.title.copyWith(fontSize: 15))),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(color: AppColors.actionPrimarySubtle, borderRadius: BorderRadius.circular(8)),
                  child: Text.rich(
                    TextSpan(children: [
                      TextSpan(text: '${tr(context, 'Best')}  ', style: const TextStyle(fontWeight: FontWeight.w700)),
                      TextSpan(text: '${_bestLabel(context, r)} · \$${_compact(r.bestAmount)}'),
                    ]),
                    style: AppText.overline.copyWith(color: AppColors.textLink, letterSpacing: 0, fontWeight: FontWeight.w600),
                  ),
                ),
              ]),
              const SizedBox(height: 12),
              MiniBarChart(
                values: r.bars,
                labels: [for (var i = 0; i < r.bars.length; i++) _label(context, r, i)],
                highlight: r.best,
                maxHeight: 100,
                areaHeight: 104,
                barWidth: 26,
                gap: 8,
                labelSize: 10,
                barColor: AppColors.borderStrong,
                radius: BorderRadius.circular(6),
              ),
            ]),
          ),
          const SizedBox(height: 14),
          // Order channels
          AppCard(
            radius: 16,
            padding: const EdgeInsets.all(14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(tr(context, 'Order channels'), style: AppText.title.copyWith(fontSize: 15)),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: SizedBox(
                  height: 10,
                  child: Row(children: [
                    Expanded(flex: r.delivery, child: Container(color: AppColors.actionPrimary)),
                    Expanded(flex: 100 - r.delivery, child: Container(color: AppColors.info)),
                  ]),
                ),
              ),
              const SizedBox(height: 10),
              Wrap(spacing: 16, runSpacing: 6, children: [
                _Legend(color: AppColors.actionPrimary, text: '${tr(context, 'Delivery')} · ${r.delivery}%'),
                _Legend(color: AppColors.info, text: '${tr(context, 'Rider pickup')} · ${100 - r.delivery}%'),
              ]),
            ]),
          ),
          const SizedBox(height: 14),
          // Top products
          AppCard(
            radius: 16,
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 6),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(children: [
                  Expanded(child: Text(tr(context, 'Top products'), style: AppText.title.copyWith(fontSize: 15))),
                  InkWell(
                    onTap: () => MerchantShell.go(context, 2),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Text(tr(context, 'See menu'), style: AppText.caption.copyWith(fontWeight: FontWeight.w600, color: AppColors.textLink)),
                    ),
                  ),
                ]),
              ),
              for (final (i, p) in products.indexed)
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 9),
                  decoration: BoxDecoration(
                    border: i < products.length - 1 ? Border(bottom: BorderSide(color: AppColors.borderDefault)) : null,
                  ),
                  child: Row(children: [
                    Container(
                      width: 26,
                      height: 26,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(color: i == 0 ? AppColors.warningBg : AppColors.bgSubtle, borderRadius: BorderRadius.circular(8)),
                      child: Text('${i + 1}', style: AppText.caption.copyWith(fontWeight: FontWeight.w700, color: i == 0 ? AppColors.warning : AppColors.textSecondary)),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                        Text(p.$1, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.bodyStrong),
                        const SizedBox(height: 4),
                        ShareBar(p.$3 / maxSold * 0.92, height: 5, track: AppColors.bgSubtle),
                      ]),
                    ),
                    const SizedBox(width: 10),
                    Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                      Text(money(p.$2), style: AppText.label.copyWith(fontWeight: FontWeight.w700)),
                      const SizedBox(height: 1),
                      Text(trn(context, '{n} sold', {'n': p.$3}), style: AppText.caption.copyWith(fontSize: 11, fontWeight: FontWeight.w400)),
                    ]),
                  ]),
                ),
            ]),
          ),
          const SizedBox(height: 14),
          _LinkRow(
            icon: Icons.star_outline_rounded,
            fg: AppColors.warning,
            bg: AppColors.warningBg,
            title: tr(context, '4.8 customer rating'),
            sub: tr(context, r.ratingSub),
            onTap: () => showToast(context, 'Reviews are coming in the next build', icon: Icons.info_outline_rounded),
          ),
          const SizedBox(height: 14),
          _LinkRow(
            icon: Icons.account_balance_wallet_outlined,
            fg: AppColors.success,
            bg: AppColors.successBg,
            title: tr(context, 'Revenue & payouts'),
            sub: trn(context, 'Next payout {date} · {bank}', {'date': nextPayoutDate(context), 'bank': bankLabel}),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RevenueScreen())),
          ),
        ],
      ),
      ),
    );
  }

  /// 420 → "420", 2930 → "2,930"
  static String _compact(double v) => money(v.roundToDouble()).replaceAll('\$', '').replaceAll('.00', '');
}

class _Kpi extends StatelessWidget {
  const _Kpi({required this.icon, required this.label, required this.value, required this.delta, this.good = true});
  final IconData icon;
  final String label, value, delta;
  final bool? good;

  @override
  Widget build(BuildContext context) => AppCard(
        radius: 16,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(icon, size: 14, color: AppColors.textSecondary),
            const SizedBox(width: 6),
            Expanded(child: Text(tr(context, label), maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.caption)),
          ]),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(value, style: AppText.h2.copyWith(fontWeight: FontWeight.w700, letterSpacing: 0)),
          ),
          const SizedBox(height: 6),
          DeltaPill(delta, good: good, radius: 6),
        ]),
      );
}

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.text});
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 8, height: 8, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(4))),
        const SizedBox(width: 6),
        Text(text, style: AppText.caption.copyWith(color: AppColors.textBody)),
      ]);
}

class _LinkRow extends StatelessWidget {
  const _LinkRow({required this.icon, required this.fg, required this.bg, required this.title, required this.sub, required this.onTap});
  final IconData icon;
  final Color fg, bg;
  final String title, sub;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => AppCard(
        radius: 16,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        onTap: onTap,
        child: Row(children: [
          IconTile(icon, fg: fg, bg: bg, size: 40, radius: 12, iconSize: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: AppText.bodyStrong.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 1),
              Text(sub, style: AppText.caption.copyWith(fontWeight: FontWeight.w400)),
            ]),
          ),
          Icon(Icons.chevron_right_rounded, size: 18, color: AppColors.textSecondary),
        ]),
      );
}
