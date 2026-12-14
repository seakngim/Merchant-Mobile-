import 'dart:convert';
import 'dart:typed_data';

import '../../core/utils/pdf_writer.dart';
import '../../data/merchant_account.dart';
import '../payouts/payout_account_state.dart';

/// RP2 Export report as REAL files: a PDF (A4, summary + chart, top products
/// & payouts, every order over as many pages as needed) and a CSV of every
/// order that opens in Excel. Built from the period shown on Reports.
/// English only — the built-in PDF fonts are Latin; CSV columns stay stable.
class SalesExport {
  SalesExport({
    required this.kind,
    required this.period,
    required this.net,
    required this.orders,
    required this.avg,
    required this.cancelPct,
    required this.deliveryPct,
    required this.chartTitle,
    required this.bars,
    required this.labels,
    required this.best,
    required this.products,
  });

  /// 0 today · 1 this week · 2 this month.
  final int kind;

  /// "1 – 30 Sep 2026"
  final String period;
  final double net, avg, cancelPct;
  final int orders, deliveryPct, best;
  final String chartTitle;
  final List<double> bars;

  /// English chart labels ("Mon", "Wk 1", "8:00").
  final List<String> labels;

  /// (name, sales, sold)
  final List<(String, double, int)> products;

  static const commissionRate = 0.15;
  double get gross => net / (1 - commissionRate);
  double get commission => gross - net;
  int get cancelled => (orders * cancelPct / 100).round();

  /// Sales per bar (the bars are shares of the period).
  double barSales(int i) => net * bars[i] / bars.fold(0.0, (a, b) => a + b);

  String get fileStem {
    final slug = Accounts.current.storeName.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_').replaceAll(RegExp(r'^_+|_+$'), '');
    final tag = switch (kind) { 0 => '2026-09-23', 1 => '2026-W39', _ => '2026-09' };
    return '${slug.isEmpty ? 'store' : slug}_sales_report_$tag';
  }

  static String usd(double v) {
    final neg = v < 0;
    final p = v.abs().toStringAsFixed(2).split('.');
    final whole = p[0].replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',');
    return '${neg ? '-' : ''}\$$whole.${p[1]}';
  }

  static String get _issued {
    final n = DateTime.now();
    const m = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${n.day} ${m[n.month - 1]} ${n.year}, ${n.hour.toString().padLeft(2, '0')}:${n.minute.toString().padLeft(2, '0')}';
  }

  // ── Orders (one row per order; same numbers every export) ─────────
  late final List<_Order> _rows = _buildOrders();

  List<_Order> _buildOrders() {
    // Days in the period, weighted by the chart.
    final days = <(String, double)>[];
    if (kind == 0) {
      days.add(('Wed 23 Sep', 1));
    } else if (kind == 1) {
      const wd = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
      for (var i = 0; i < 7; i++) {
        days.add(('${wd[i]} ${21 + i} Sep', bars[i]));
      }
    } else {
      const wd = ['Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun', 'Mon']; // 1 Sep 2026 = Tue
      for (var d = 1; d <= 30; d++) {
        days.add(('${wd[(d - 1) % 7]} $d Sep', bars[((d - 1) ~/ 7).clamp(0, bars.length - 1)]));
      }
    }
    final wSum = days.fold(0.0, (a, d) => a + d.$2);
    // Orders per day (largest remainder so they add up to [orders]).
    final raw = [for (final d in days) orders * d.$2 / wSum];
    final counts = [for (final r in raw) r.floor()];
    var left = orders - counts.fold(0, (a, b) => a + b);
    final order = [for (var i = 0; i < raw.length; i++) i]..sort((a, b) => (raw[b] - raw[b].floor()).compareTo(raw[a] - raw[a].floor()));
    for (final i in order) {
      if (left-- <= 0) break;
      counts[i]++;
    }
    // Totals: completed orders add up exactly to [gross]; cancelled ones are $0.
    final out = <_Order>[];
    var seq = 48300 + orders;
    var k = 0;
    for (var di = 0; di < days.length; di++) {
      final n = counts[di];
      for (var j = 0; j < n; j++) {
        final mins = 8 * 60 + ((j + 1) * (13 * 60) ~/ (n + 1)) + (k * 7) % 11;
        final seed = (k * 37 + di * 13) % 97;
        out.add(_Order(
          id: '#RA-${seq--}',
          day: days[di].$1,
          time: '${(mins ~/ 60).toString().padLeft(2, '0')}:${(mins % 60).toString().padLeft(2, '0')}',
          items: 1 + seed % 6,
          delivery: (k * 37) % 100 < deliveryPct, // spread through the day, not in blocks
          cancelled: false,
          weight: 0.6 + (seed % 40) / 40,
        ));
        k++;
      }
    }
    // Mark the cancelled ones, spread over the period.
    for (var c = 0; c < cancelled && out.isNotEmpty; c++) {
      out[(c * 2 + 1) * out.length ~/ (cancelled * 2)].cancelled = true;
    }
    final live = out.where((o) => !o.cancelled).toList();
    final wTotal = live.fold(0.0, (a, o) => a + o.weight);
    var cents = (gross * 100).round();
    for (var i = 0; i < live.length; i++) {
      final c = i == live.length - 1 ? cents : (live[i].weight / wTotal * gross * 100).round();
      live[i].total = c / 100;
      cents -= c;
    }
    return out;
  }

  // ── CSV ─────────────────────────────────────────────────────────
  /// UTF-8 with BOM (Excel shows "·" / "–"). Money columns are plain numbers.
  Uint8List toCsv({bool sales = true, bool top = true, bool payouts = true}) {
    String q(Object v) {
      final s = v is double ? v.toStringAsFixed(2) : '$v';
      return RegExp(r'[",\n]').hasMatch(s) ? '"${s.replaceAll('"', '""')}"' : s;
    }

    final b = StringBuffer()
      ..writeln(q('${Accounts.current.storeName} · Sales report'))
      ..writeln('Merchant ID,${Accounts.current.id}')
      ..writeln('Period,${q(period)}')
      ..writeln('Generated,${q(_issued)}')
      ..writeln()
      ..writeln('Summary')
      ..writeln('Net sales (USD),${q(net)}')
      ..writeln('Orders,$orders')
      ..writeln('Average order (USD),${q(avg)}')
      ..writeln('Cancelled,${q('$cancelled (${cancelPct.toStringAsFixed(1)}%)')}')
      ..writeln('Delivery / pickup,${q('$deliveryPct% / ${100 - deliveryPct}%')}')
      ..writeln();
    if (sales) {
      b
        ..writeln('Orders')
        ..writeln('Order,Date,Time,Type,Items,Status,Total (USD),Commission (USD),Net (USD)');
      for (final o in _rows) {
        final t = o.cancelled ? 0.0 : o.total;
        b.writeln([o.id, o.day, o.time, o.delivery ? 'Delivery' : 'Pickup', o.items, o.cancelled ? 'Cancelled' : 'Completed', t, t * commissionRate, t * (1 - commissionRate)]
            .map(q)
            .join(','));
      }
      b
        ..writeln('Total,,,,,,${q(gross)},${q(commission)},${q(net)}')
        ..writeln();
    }
    if (top) {
      b
        ..writeln('Top products')
        ..writeln('Rank,Product,Sold,Sales (USD)');
      for (final (i, p) in products.indexed) {
        b.writeln([i + 1, p.$1, p.$3, p.$2].map(q).join(','));
      }
      b.writeln();
    }
    if (payouts) {
      b
        ..writeln('Payouts & commission')
        ..writeln('Gross sales (USD),${q(gross)}')
        ..writeln('Commission 15% (USD),${q(-commission)}')
        ..writeln('Net paid (USD),${q(net)}')
        ..writeln('Paid to,${q(PayoutAccountState.instance.current.label)}');
    }
    return Uint8List.fromList([0xEF, 0xBB, 0xBF, ...utf8.encode(b.toString().replaceAll('\n', '\r\n'))]);
  }

  // ── PDF ─────────────────────────────────────────────────────────
  Uint8List toPdf({bool sales = true, bool top = true, bool payouts = true}) {
    const ink = 0x0F172A, muted = 0x64748B, red = 0xDC2626, line = 0xE2E8F0, band = 0xF1F5F9, bar = 0xCBD5E1;
    const l = 48.0, r = 547.0, bottom = 772.0;
    final pages = <PdfPage>[];
    late PdfPage p;
    var y = 0.0;
    final store = Accounts.current.storeName;

    void newPage() {
      p = PdfPage(width: 595, height: 842);
      pages.add(p);
      if (pages.length == 1) {
        p.rect(0, 0, p.width, 78, red);
        p.logoTile(l, 19, 40);
        p.text(l + 52, 38, 'RED ANT', font: PdfPage.bold, size: 20, rgb: 0xFFFFFF);
        p.text(l + 52, 54, 'Merchant Center', size: 9, rgb: 0xFEE2E2);
        p.textRight(r, 38, 'SALES REPORT', font: PdfPage.bold, size: 12, rgb: 0xFFFFFF);
        p.textRight(r, 56, period, size: 10, rgb: 0xFEE2E2);
        y = 104;
      } else {
        p.text(l, 40, 'RED ANT · $store · Sales report', font: PdfPage.bold, size: 9, rgb: red);
        p.textRight(r, 40, period, size: 9, rgb: muted);
        p.line(l, 48, r, 48, line);
        y = 70;
      }
    }

    void ensure(double h) {
      if (y + h > bottom) newPage();
    }

    void kv(String k, String v, {bool bold = false, int color = ink}) {
      y += 18;
      p.text(l, y, k, font: bold ? PdfPage.bold : PdfPage.helvetica, size: 10, rgb: bold ? ink : muted);
      p.textRight(r, y, v, font: PdfPage.bold, size: 10, rgb: color);
    }

    newPage();
    // Store box.
    p.rect(l, y - 14, r - l, 46, band);
    p.text(l + 12, y + 2, 'STORE', font: PdfPage.bold, size: 7.5, rgb: muted);
    p.text(l + 12, y + 18, '$store  (${Accounts.current.id})', font: PdfPage.bold, size: 10.5, rgb: ink);
    p.text(320, y + 2, 'PAYOUT ACCOUNT', font: PdfPage.bold, size: 7.5, rgb: muted);
    p.text(320, y + 18, PayoutAccountState.instance.current.label, size: 10.5, rgb: ink);
    y += 56;

    // KPI tiles.
    final kpis = [('NET SALES', usd(net)), ('ORDERS', '$orders'), ('AVG ORDER', usd(avg)), ('CANCELLED', '${cancelPct.toStringAsFixed(1)}%')];
    final tw = (r - l - 3 * 8) / 4;
    for (var i = 0; i < kpis.length; i++) {
      final x = l + i * (tw + 8);
      p.rect(x, y, tw, 44, band);
      p.text(x + 10, y + 16, kpis[i].$1, font: PdfPage.bold, size: 7, rgb: muted);
      p.text(x + 10, y + 34, kpis[i].$2, font: PdfPage.bold, size: 13, rgb: ink);
    }
    y += 70;

    // Bar chart.
    p.text(l, y, chartTitle.toUpperCase(), font: PdfPage.bold, size: 8, rgb: muted);
    y += 14;
    const chartH = 120.0;
    final n = bars.length;
    final gap = 10.0;
    final bw = (r - l - gap * (n - 1)) / n;
    final maxV = bars.fold(0.0, (a, b) => b > a ? b : a);
    for (var i = 0; i < n; i++) {
      final h = maxV == 0 ? 0.0 : (chartH - 16) * bars[i] / maxV;
      final x = l + i * (bw + gap);
      p.rect(x, y + chartH - h, bw, h, i == best ? red : bar);
      if (i == best) p.textCenter(x + bw / 2, y + chartH - h - 4, usd(barSales(i)), font: PdfPage.bold, size: 8, rgb: red);
      p.textCenter(x + bw / 2, y + chartH + 14, labels[i], font: i == best ? PdfPage.bold : PdfPage.helvetica, size: 8.5, rgb: i == best ? ink : muted);
    }
    y += chartH + 22;

    // Key facts.
    kv('Best ${kind == 2 ? 'week' : kind == 1 ? 'day' : 'hour'}', '${labels[best]} · ${usd(barSales(best))}');
    kv('Delivery / pickup', '$deliveryPct% / ${100 - deliveryPct}%');
    kv('Cancelled orders', '$cancelled · ${cancelPct.toStringAsFixed(1)}%');

    if (top) {
      y += 26;
      ensure(40);
      p.text(l, y, 'TOP PRODUCTS', font: PdfPage.bold, size: 8, rgb: muted);
      for (final (i, pr) in products.indexed) {
        ensure(18);
        kv('${i + 1}. ${pr.$1}  ·  ${pr.$3} sold', usd(pr.$2));
      }
    }
    if (payouts) {
      y += 26;
      ensure(100);
      p.text(l, y, 'PAYOUTS & COMMISSION', font: PdfPage.bold, size: 8, rgb: muted);
      kv('Gross sales', usd(gross));
      kv('Commission (15%)', usd(-commission), color: red);
      y += 8;
      p.line(l, y, r, y, ink, width: 1);
      kv('Net paid', usd(net), bold: true);
      kv('Paid to', PayoutAccountState.instance.current.label);
    }

    if (sales) {
      // Orders table on its own page(s).
      newPage();
      p.text(l, y, 'ORDERS', font: PdfPage.bold, size: 8, rgb: muted);
      y += 8;
      const cols = [('Order', 0.15, false), ('Date', 0.17, false), ('Time', 0.1, false), ('Type', 0.13, false), ('Items', 0.09, true), ('Status', 0.16, false), ('Total', 0.2, true)];
      final xs = <double>[];
      var x = l;
      for (final c in cols) {
        xs.add(x);
        x += c.$2 * (r - l);
      }
      double right(int i) => (i + 1 < xs.length ? xs[i + 1] : r) - 6;
      void header() {
        p.rect(l, y, r - l, 20, band);
        for (var i = 0; i < cols.length; i++) {
          cols[i].$3
              ? p.textRight(right(i), y + 14, cols[i].$1, font: PdfPage.bold, size: 8, rgb: muted)
              : p.text(xs[i] + 6, y + 14, cols[i].$1, font: PdfPage.bold, size: 8, rgb: muted);
        }
        y += 20;
      }

      void row(List<String> cells, {bool bold = false, bool cancelled = false}) {
        y += 15;
        for (var i = 0; i < cells.length; i++) {
          final f = bold ? PdfPage.bold : (i == 0 ? PdfPage.courier : PdfPage.helvetica);
          final c = cancelled && (i == 5 || i == 6) ? red : ink;
          cols[i].$3
              ? p.textRight(right(i), y, cells[i], font: f, size: 8.5, rgb: c)
              : p.text(xs[i] + 6, y, cells[i], font: f, size: 8.5, rgb: c);
        }
        y += 6;
        p.line(l, y, r, y, line, width: 0.5);
      }

      header();
      for (final o in _rows) {
        if (y + 21 > bottom) {
          newPage();
          p.text(l, y, 'ORDERS (continued)', font: PdfPage.bold, size: 8, rgb: muted);
          y += 8;
          header();
        }
        row([o.id, o.day, o.time, o.delivery ? 'Delivery' : 'Pickup', '${o.items}', o.cancelled ? 'Cancelled' : 'Completed', o.cancelled ? usd(0) : usd(o.total)],
            cancelled: o.cancelled);
      }
      ensure(21);
      row(['Total', '', '', '', '', '$orders orders', usd(gross)], bold: true);
    }

    final issued = _issued;
    for (var i = 0; i < pages.length; i++) {
      final q = pages[i];
      const f = 842.0 - 50;
      q.line(l, f, r, f, line);
      q.text(l, f + 16, '$store · via Red Ant Merchant Center', font: PdfPage.bold, size: 8, rgb: ink);
      q.text(l, f + 29, 'Issued $issued · Computer-generated report - valid without a signature.', size: 7.5, rgb: muted);
      q.textRight(r, f + 16, 'Page ${i + 1} of ${pages.length}', size: 8, rgb: muted);
    }
    return pdfDocument(pages, title: '$store sales report · $period');
  }
}

class _Order {
  _Order({required this.id, required this.day, required this.time, required this.items, required this.delivery, required this.cancelled, required this.weight});
  final String id, day, time;
  final int items;
  final bool delivery;
  bool cancelled;
  final double weight;
  double total = 0;
}
