import 'package:flutter/material.dart';

import '../../core/i18n/tr.dart';
import '../../core/theme/app_text.dart';
import '../../core/theme/dark_mode.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/red_ant_logo.dart';
import '../../data/merchant_store.dart';
import '../profile/profile_state.dart';

/// Mock exported report (RP3 preview / RP5 viewer). Uses the weekly figures
/// shown in Figma; the period label comes from the caller.

String get reportStoreName => ProfileState.instance.storeName;
const reportPages = 3;

/// "red_ant_test_kitchen_sales_report.pdf" — named after the signed-in store.
String reportFileName(String format) {
  final slug = reportStoreName.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_').replaceAll(RegExp(r'^_+|_+$'), '');
  return '${slug.isEmpty ? 'store' : slug}_sales_report.${isCsv(format) ? 'csv' : 'pdf'}';
}
bool isCsv(String format) => format.trim().toLowerCase() == 'csv';

abstract final class ReportData {
  static const net = 2318.40;
  static const orders = 142;
  static const avg = 19.10;
  static const cancel = '1.4%';
  static const cancelPct = 1.4;

  /// Net sales on weekday [i] (the bars are shares of the week).
  static double daySales(int i) => net * bars[i] / bars.fold(0.0, (a, b) => a + b);
  static const gross = 2727.53;
  static const commission = 409.13;
  static const bars = [71.0, 75, 85, 100, 91, 80, 58];
  static const best = 3;
  static const topProducts = [
    ('Almond croissant', 336.00, 96),
    ('Croissant', 264.00, 88),
    ('Iced latte', 222.00, 74),
    ('Red velvet slice', 155.00, 31),
    ('Birthday cake (M)', 128.00, 4),
  ];

  /// (order no., day key, day, time, items, total, delivery?)
  static const orderRows = [
    ('#RA-48231', 'Sun', 27, '19:42', 3, 24.50, true),
    ('#RA-48227', 'Sun', 27, '18:15', 2, 11.00, false),
    ('#RA-48219', 'Sun', 27, '16:03', 5, 42.80, true),
    ('#RA-48204', 'Sat', 26, '12:37', 1, 6.50, true),
    ('#RA-48198', 'Sat', 26, '10:21', 4, 31.20, false),
    ('#RA-48176', 'Fri', 25, '20:08', 2, 14.00, true),
    ('#RA-48162', 'Fri', 25, '13:44', 6, 58.90, true),
    ('#RA-48140', 'Thu', 24, '09:12', 3, 19.60, false),
  ];
}

// Paper colours from the Figma report mock (a printed document, not app UI).
const _ink = Color(0xFF1F2129);
const _inkMuted = Color(0xFF738094);
const _tile = Color(0xFFF5F7FA);
const _bar = Color(0xFFCCD6E0);
const _line = Color(0xFFE3E8F0);
const _red = Color(0xFFDB2626);

/// One white "PDF page" with a soft shadow.
class ReportPage extends StatelessWidget {
  const ReportPage({super.key, required this.children, this.compact = false});
  final List<Widget> children;
  final bool compact;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: EdgeInsets.all(compact ? 16 : 20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(4),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: compact ? 0.12 : 0.10), blurRadius: compact ? 10 : 12, offset: const Offset(0, 3))],
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          for (final (i, c) in children.indexed) ...[if (i > 0) SizedBox(height: compact ? 8 : 10), c],
        ]),
      );
}

/// Red Ant logo tile (white ant on brand red, as on the Dashboard) + title + period.
class ReportHead extends StatelessWidget {
  const ReportHead({super.key, required this.title, required this.range, this.compact = false});
  final String title, range;
  final bool compact;

  @override
  Widget build(BuildContext context) => Row(children: [
        // Printed paper: brand colours stay the same in dark mode.
        DarkExempt(child: RedAntLogoTile(size: compact ? 20 : 24)),
        const SizedBox(width: 8),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: _t(compact ? 10 : 12, FontWeight.w700, _ink)),
            const SizedBox(height: 1),
            Text(range, maxLines: 1, overflow: TextOverflow.ellipsis, style: _t(compact ? 8 : 9, FontWeight.w500, _inkMuted)),
          ]),
        ),
      ]);
}

TextStyle _t(double size, FontWeight w, Color c) => AppText.caption.copyWith(fontSize: size, fontWeight: w, color: c, height: 1.25, letterSpacing: 0);

/// Row of grey KPI tiles.
class ReportKpis extends StatelessWidget {
  const ReportKpis({super.key, required this.items});

  /// (label already translated, value)
  final List<(String, String)> items;

  @override
  Widget build(BuildContext context) => Row(children: [
        for (final (i, k) in items.indexed) ...[
          if (i > 0) const SizedBox(width: 6),
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
              decoration: BoxDecoration(color: _tile, borderRadius: BorderRadius.circular(4)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(k.$1, maxLines: 1, overflow: TextOverflow.ellipsis, style: _t(7, FontWeight.w500, _inkMuted)),
                const SizedBox(height: 1),
                Text(k.$2, maxLines: 1, overflow: TextOverflow.ellipsis, style: _t(10, FontWeight.w700, _ink)),
              ]),
            ),
          ),
        ],
      ]);
}

/// Sales by weekday (Mon–Sun): grey bars, the best day in red with its
/// amount on top, weekday labels underneath ([labels] off for thumbnails).
class ReportBars extends StatelessWidget {
  const ReportBars({super.key, this.height = 50, this.labels = false});
  final double height;
  final bool labels;

  static const _days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  @override
  Widget build(BuildContext context) {
    const max = 100.0;
    final bars = SizedBox(
      height: height,
      child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        for (final (i, v) in ReportData.bars.indexed) ...[
          if (i > 0) SizedBox(width: height > 60 ? 6 : 5),
          Expanded(
            child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
              if (labels && i == ReportData.best) ...[
                Text(money(ReportData.daySales(i)), maxLines: 1, style: _t(7, FontWeight.w700, _red)),
                const SizedBox(height: 2),
              ],
              Container(
                height: height * (labels ? 0.78 : 0.9) * v / max,
                decoration: BoxDecoration(color: i == ReportData.best ? _red : _bar, borderRadius: BorderRadius.circular(height > 60 ? 3 : 2)),
              ),
            ]),
          ),
        ],
      ]),
    );
    if (!labels) return bars;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(tr(context, 'Sales by day of week'), style: _t(8, FontWeight.w700, _inkMuted)),
      const SizedBox(height: 6),
      bars,
      const SizedBox(height: 4),
      Row(children: [
        for (final (i, d) in _days.indexed) ...[
          if (i > 0) SizedBox(width: height > 60 ? 6 : 5),
          Expanded(
            child: Text(tr(context, d),
                textAlign: TextAlign.center,
                maxLines: 1,
                style: _t(7, i == ReportData.best ? FontWeight.w700 : FontWeight.w500, i == ReportData.best ? _ink : _inkMuted)),
          ),
        ],
      ]),
    ]);
  }
}

/// Key facts under the chart (page 1): best day, delivery / pickup split,
/// cancelled orders, commission — real lines instead of placeholder bars.
class ReportNotes extends StatelessWidget {
  const ReportNotes({super.key});

  @override
  Widget build(BuildContext context) {
    final rows = ReportData.orderRows;
    final delivery = rows.isEmpty ? 0 : (rows.where((r) => r.$7).length * 100 / rows.length).round();
    final cancelled = (ReportData.orders * ReportData.cancelPct / 100).round();
    return Column(children: [
      for (final (i, (l, v, c)) in [
        (tr(context, 'Best day'), '${tr(context, ReportBars._days[ReportData.best])} · ${money(ReportData.daySales(ReportData.best))}', _ink),
        (tr(context, 'Delivery / pickup'), '$delivery% / ${100 - delivery}%', _ink),
        (tr(context, 'Cancelled orders'), '$cancelled · ${ReportData.cancel}', _ink),
        (tr(context, 'Commission (15%)'), money(-ReportData.commission), _red),
      ].indexed) ...[
        if (i > 0) const SizedBox(height: 6),
        ReportLine(l, v, valueColor: c, size: 8.5),
      ],
    ]);
  }
}

/// Placeholder "text lines" (fractions of the page width).
class ReportLines extends StatelessWidget {
  const ReportLines({super.key, this.widths = const [0.9, 0.72, 0.82, 0.55], this.thickness = 4, this.gap = 8});
  final List<double> widths;
  final double thickness, gap;

  @override
  Widget build(BuildContext context) => Column(children: [
        for (final (i, w) in widths.indexed) ...[
          if (i > 0) SizedBox(height: gap),
          Align(
            alignment: Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: w,
              child: Container(height: thickness, decoration: BoxDecoration(color: _line, borderRadius: BorderRadius.circular(2))),
            ),
          ),
        ],
      ]);
}

/// "Label ……… $336.00" document line.
class ReportLine extends StatelessWidget {
  const ReportLine(this.label, this.value, {super.key, this.bold = false, this.valueColor = _ink, this.size = 9});
  final String label, value;
  final bool bold;
  final Color valueColor;
  final double size;

  @override
  Widget build(BuildContext context) => Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(child: Text(label, style: _t(size, bold ? FontWeight.w700 : FontWeight.w500, _ink))),
        const SizedBox(width: 8),
        Text(value, style: _t(size, FontWeight.w700, valueColor)),
      ]);
}

class ReportFooter extends StatelessWidget {
  const ReportFooter({super.key, required this.page, this.compact = false, this.center = true});
  final int page;
  final bool compact, center;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: double.infinity,
        child: Text(
          trn(context, 'Page {n} of {total}', {'n': page, 'total': reportPages}),
          textAlign: center ? TextAlign.center : TextAlign.start,
          style: _t(compact ? 7 : 8, FontWeight.w500, compact ? const Color(0xFF94A3B8) : _inkMuted),
        ),
      );
}

/// Orders table (page 3 of the PDF, and the CSV view).
class ReportOrdersTable extends StatelessWidget {
  const ReportOrdersTable({super.key, this.size = 9, this.rows = 8});
  final double size;
  final int rows;

  @override
  Widget build(BuildContext context) {
    final head = _t(size - 1, FontWeight.w700, _inkMuted);
    final cell = _t(size, FontWeight.w500, _ink);
    Widget row(List<Widget> cells, {Color? bg}) => Container(
          color: bg,
          padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 4),
          child: Row(children: [
            Expanded(flex: 4, child: cells[0]),
            Expanded(flex: 4, child: cells[1]),
            Expanded(flex: 2, child: cells[2]),
            Expanded(flex: 3, child: Align(alignment: Alignment.centerRight, child: cells[3])),
          ]),
        );
    return Column(children: [
      row([
        Text(tr(context, 'Order').toUpperCase(), style: head),
        Text(tr(context, 'Date').toUpperCase(), style: head),
        Text(tr(context, 'Items').toUpperCase(), style: head),
        Text(tr(context, 'Total').toUpperCase(), style: head),
      ], bg: _tile),
      for (final (i, r) in ReportData.orderRows.take(rows).indexed)
        Container(
          decoration: BoxDecoration(border: i == 0 ? null : const Border(top: BorderSide(color: _line))),
          child: row([
            Text(r.$1, style: mono(size, color: _ink)),
            Text('${tr(context, r.$2)} ${r.$3} · ${r.$4}', maxLines: 1, overflow: TextOverflow.ellipsis, style: cell),
            Text('${r.$5}', style: cell),
            Text(money(r.$6), style: cell.copyWith(fontWeight: FontWeight.w700)),
          ]),
        ),
    ]);
  }
}

/// Page 1 — summary: KPIs, chart, notes.
List<Widget> reportSummaryPage(BuildContext context, String range, {bool compact = false}) => [
      ReportHead(title: '$reportStoreName · ${tr(context, 'Sales report')}', range: range, compact: compact),
      ReportKpis(items: [
        (tr(context, 'Net sales'), compact ? '\$2,318' : money(ReportData.net)),
        (tr(context, 'Orders'), '${ReportData.orders}'),
        (tr(context, compact ? 'Avg' : 'Avg order'), money(ReportData.avg)),
        if (!compact) (tr(context, 'Cancel'), ReportData.cancel),
      ]),
      ReportBars(height: compact ? 50 : 80, labels: !compact),
      // Thumbnail (report ready) keeps the abstract lines; the full page shows the facts.
      compact ? const ReportLines(thickness: 4, gap: 8) : const ReportNotes(),
      ReportFooter(page: 1, compact: compact, center: !compact),
    ];

/// Page 2 — top products & payouts.
List<Widget> reportProductsPage(BuildContext context, String range) => [
      ReportHead(title: tr(context, 'Top products & payouts'), range: range),
      for (final (i, p) in ReportData.topProducts.take(4).indexed) ReportLine('${i + 1}. ${p.$1}', money(p.$2)),
      ReportLine(tr(context, 'Gross sales'), money(ReportData.gross)),
      ReportLine(tr(context, 'Commission (15%)'), money(-ReportData.commission), valueColor: _red),
      ReportLine(tr(context, 'Net paid'), money(ReportData.net), bold: true),
      const ReportFooter(page: 2),
    ];

/// Page 3 — orders.
List<Widget> reportOrdersPage(BuildContext context, String range) => [
      ReportHead(title: tr(context, 'Orders'), range: range),
      const ReportOrdersTable(),
      Text(trn(context, '+ {n} more orders', {'n': ReportData.orders - ReportData.orderRows.length}), style: _t(8, FontWeight.w500, _inkMuted)),
      const ReportFooter(page: 3),
    ];
