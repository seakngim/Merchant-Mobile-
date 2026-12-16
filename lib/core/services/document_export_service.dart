import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../data/merchant_account.dart';
import '../../data/merchant_store.dart';
import '../../features/dashboard/payouts_screen.dart' show payoutHistory, bankLabel, nextPayoutAmount;
import '../utils/save_file.dart';
import '../widgets/red_ant_mark_data.dart';

/// One agreement as it is printed in the downloaded PDF.
/// Always English: the built-in PDF fonts (Helvetica) only cover Latin text.
class PolicyPdfSpec {
  const PolicyPdfSpec({
    required this.fileName,
    required this.title,
    required this.version,
    required this.sections,
    required this.footerNote,
    this.storeName = 'Hera Co. Bakery',
    this.acceptedBy = 'Hera Chan (Owner)',
    this.acceptedOn = '1 Sep 2026',
    this.summary,
  });

  /// e.g. Red_Ant_Merchant_Privacy_Policy_v2.4.pdf
  final String fileName;
  final String title, version;
  final List<(String, String)> sections;

  /// Acceptance line, e.g. "Accepted on 1 Sep 2026 by Hera Chan (Owner)".
  final String footerNote;
  final String storeName, acceptedBy, acceptedOn;

  /// Optional one-liner under the version ("15% on food subtotal").
  final String? summary;
}

/// Builds REAL export files and hands them to the platform:
/// * Web — Blob + hidden `<a download>` (browser Downloads folder).
/// * Android / iOS — saved to Downloads / Documents, then the share sheet.
/// * Desktop — ~/Downloads.
/// See `core/utils/save_file*.dart`.
abstract final class DocumentExportService {
  static const _brand = PdfColor.fromInt(0xFFC2410C);
  static const _ink = PdfColor.fromInt(0xFF0F172A);
  static const _body = PdfColor.fromInt(0xFF334155);
  static const _muted = PdfColor.fromInt(0xFF64748B);
  static const _rule = PdfColor.fromInt(0xFFE2E8F0);
  static const _okBg = PdfColor.fromInt(0xFFECFDF5);
  static const _ok = PdfColor.fromInt(0xFF047857);

  // ── Agreements → PDF ───────────────────────────────────────────

  /// A4, as many pages as needed: header, title, version, contents, every
  /// section, then the merchant acceptance record (who, which store, when).
  static Future<Uint8List> policyPdf(PolicyPdfSpec spec) async {
    final doc = pw.Document(title: _latin(spec.title), author: 'Red Ant Express', creator: 'Red Ant Merchant');
    pw.TextStyle st(double size, {bool bold = false, PdfColor color = _body, double? height}) => pw.TextStyle(
          fontSize: size,
          fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
          color: color,
          lineSpacing: height,
        );

    doc.addPage(pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.fromLTRB(56, 48, 56, 48),
      header: (ctx) => pw.Container(
        padding: const pw.EdgeInsets.only(bottom: 10),
        margin: const pw.EdgeInsets.only(bottom: 18),
        decoration: const pw.BoxDecoration(border: pw.Border(bottom: pw.BorderSide(color: _brand, width: 2))),
        child: pw.Row(children: [
          _logoTile(30),
          pw.SizedBox(width: 10),
          pw.Expanded(
            child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
              pw.Text('Red Ant Merchant', style: st(12, bold: true, color: _ink)),
              pw.Text(_latin(spec.storeName), style: st(9, color: _muted)),
            ]),
          ),
          pw.Text(_latin(spec.version), style: st(8, color: _muted)),
        ]),
      ),
      footer: (ctx) => pw.Container(
        padding: const pw.EdgeInsets.only(top: 8),
        decoration: const pw.BoxDecoration(border: pw.Border(top: pw.BorderSide(color: _rule))),
        child: pw.Row(children: [
          pw.Expanded(child: pw.Text(_latin('Red Ant Express Co., Ltd. · ${spec.title}'), style: st(8, color: _muted))),
          pw.Text('Page ${ctx.pageNumber} of ${ctx.pagesCount}', style: st(8, color: _muted)),
        ]),
      ),
      build: (ctx) => [
        pw.Text(_latin(spec.title), style: st(20, bold: true, color: _ink)),
        pw.SizedBox(height: 4),
        pw.Text(_latin(spec.version), style: st(10, color: _muted)),
        if (spec.summary != null) ...[
          pw.SizedBox(height: 2),
          pw.Text(_latin(spec.summary!), style: st(10, bold: true, color: _brand)),
        ],
        pw.SizedBox(height: 14),
        pw.Container(
          width: double.infinity,
          padding: const pw.EdgeInsets.all(12),
          decoration: pw.BoxDecoration(color: const PdfColor.fromInt(0xFFF8FAFC), borderRadius: pw.BorderRadius.circular(8)),
          child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
            pw.Text('Contents', style: st(10, bold: true, color: _muted)),
            pw.SizedBox(height: 4),
            for (final s in spec.sections)
              pw.Padding(padding: const pw.EdgeInsets.only(top: 3), child: pw.Text(_latin(s.$1), style: st(10, color: _brand))),
          ]),
        ),
        for (final s in spec.sections) ...[
          pw.SizedBox(height: 16),
          pw.Text(_latin(s.$1), style: st(13, bold: true, color: _ink)),
          pw.SizedBox(height: 6),
          pw.Text(_latin(s.$2), style: st(10.5, height: 4)),
        ],
        pw.SizedBox(height: 22),
        pw.Container(
          width: double.infinity,
          padding: const pw.EdgeInsets.all(12),
          decoration: pw.BoxDecoration(color: _okBg, borderRadius: pw.BorderRadius.circular(8)),
          child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
            pw.Text(_latin(spec.footerNote), style: st(10.5, bold: true, color: _ok)),
            pw.SizedBox(height: 6),
            _meta('Store', spec.storeName),
            _meta('Accepted by', spec.acceptedBy),
            _meta('Accepted on', spec.acceptedOn),
            _meta('Document', '${spec.title} · ${spec.version}'),
          ]),
        ),
      ],
    ));
    return doc.save();
  }

  /// App logo badge colour ([AppColors.brandLogo]) — same red square as the
  /// app header, so the PDF and the app show one identical emblem.
  static const _logoRed = PdfColor.fromInt(0xFFAC2125);

  /// Red Ant emblem: the white ant mark (vector, from [redAntMarkPath] — the
  /// same path the app's [RedAntMark] draws) on a rounded red square.
  /// Pure vector: no asset loading, crisp at any zoom, works offline and in
  /// every browser PDF viewer.
  static pw.Widget _logoTile(double size) {
    final mh = size * 0.62;
    final mw = mh * redAntMarkWidth / redAntMarkHeight;
    return pw.Container(
      width: size,
      height: size,
      alignment: pw.Alignment.center,
      decoration: pw.BoxDecoration(color: _logoRed, borderRadius: pw.BorderRadius.circular(size * 0.25)),
      child: pw.CustomPaint(
        size: PdfPoint(mw, mh),
        painter: (canvas, box) {
          final k = box.y / redAntMarkHeight;
          // Artboard is y-down; PDF space is y-up from the box's bottom-left.
          double x(double v) => v * k;
          double y(double v) => box.y - v * k;
          for (final c in redAntMarkPath) {
            switch (c[0]) {
              case 0:
                canvas.moveTo(x(c[1]), y(c[2]));
              case 1:
                canvas.lineTo(x(c[1]), y(c[2]));
              case 2:
                canvas.curveTo(x(c[1]), y(c[2]), x(c[3]), y(c[4]), x(c[5]), y(c[6]));
              default:
                canvas.closePath();
            }
          }
          canvas
            ..setFillColor(PdfColors.white)
            ..fillPath();
        },
      ),
    );
  }

  static pw.Widget _meta(String k, String v) => pw.Padding(
        padding: const pw.EdgeInsets.only(top: 2),
        child: pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
          pw.SizedBox(width: 78, child: pw.Text(k, style: const pw.TextStyle(fontSize: 9, color: _muted))),
          pw.Expanded(child: pw.Text(_latin(v), style: const pw.TextStyle(fontSize: 9, color: _ink))),
        ]),
      );

  // ── Store data → ZIP ───────────────────────────────────────────

  /// "Hera_Co_Bakery_Store_Data.zip"
  static String get storeDataFileName {
    final stem = Accounts.current.storeName.replaceAll(RegExp(r'[^A-Za-z0-9]+'), '_').replaceAll(RegExp(r'^_+|_+$'), '');
    return '${stem.isEmpty ? 'Store' : stem}_Store_Data.zip';
  }

  /// orders.csv · menu_products.csv · payouts_reports.csv · README.txt
  static Uint8List storeDataZip() {
    final store = MerchantStore.instance;
    final acct = Accounts.current;
    final orders = _csv([
      ['order_id', 'placed_at', 'customer', 'fulfilment', 'status', 'items', 'item_count', 'subtotal_usd', 'delivery_fee_usd', 'packaging_fee_usd', 'total_usd', 'payment', 'note'],
      for (final o in store.orders)
        [
          o.id, o.placedAt, o.customer, o.fulfilment.name, o.status.name,
          o.lines.map((l) => '${l.qty}x ${l.name}${l.option.isEmpty ? '' : ' (${l.option})'}').join('; '),
          o.lines.fold<int>(0, (a, l) => a + l.qty),
          _usd(o.subtotal), _usd(o.deliveryFee), _usd(o.packagingFee), _usd(o.total), o.payment, o.note,
        ],
    ]);
    final menu = _csv([
      ['product_id', 'name', 'category', 'price_usd', 'old_price_usd', 'stock', 'max_stock', 'status', 'sizes', 'add_ons', 'sold_today', 'description'],
      for (final p in store.products)
        [
          p.id, p.name, p.category, _usd(p.price), p.oldPrice == null ? '' : _usd(p.oldPrice!), p.stock, p.maxStock, p.status.name,
          p.sizes.map((s) => '${s.name} ${_usd(s.price)}').join('; '),
          p.addOns.map((a) => '${a.name} +${_usd(a.price)}').join('; '),
          p.soldToday, p.description,
        ],
    ]);
    final payouts = _csv([
      ['reference', 'paid_on', 'period', 'orders', 'gross_usd', 'commission_15pct_usd', 'net_paid_usd', 'sent_at', 'paid_to'],
      for (final p in payoutHistory)
        [
          p.reference, '${p.day} ${p.month} 2026', '${p.from} ${p.fromMonth} - ${p.to} ${p.toMonth} 2026', p.orders,
          _usd(p.gross), _usd(p.commission), _usd(p.net), p.sentAt, bankLabel,
        ],
      [],
      ['next_payout_usd', _usd(nextPayoutAmount)],
      ['commission_rate', '15% of food subtotal'],
    ]);
    final totalPaid = _usd(payoutHistory.fold<double>(0, (a, p) => a + p.net));
    final readme = '''
Red Ant Merchant - store data export
====================================

Store:        ${acct.storeName} (ID ${acct.id})
Owner:        ${acct.ownerName}
Requested by: ${acct.ownerName} (Owner)
File:         $storeDataFileName

Contents
--------
orders.csv           ${store.orders.length} orders - items, totals and status
menu_products.csv    ${store.products.length} products - categories, prices, sizes, add-ons
payouts_reports.csv  ${payoutHistory.length} payouts - gross, 15% commission, net (\$$totalPaid paid)

Notes
-----
* Money is in USD with 2 decimals. CSV files are UTF-8 and open in Excel or Google Sheets.
* Customer names are included only so you can match your own orders. Do not use them for marketing
  (Red Ant Merchant Privacy Policy v2.4, section 2).
''';
    final archive = Archive()
      ..addFile(_file('orders.csv', orders))
      ..addFile(_file('menu_products.csv', menu))
      ..addFile(_file('payouts_reports.csv', payouts))
      ..addFile(_file('README.txt', utf8.encode(readme.replaceAll('\n', '\r\n'))));
    final out = ZipEncoder().encode(archive);
    if (out == null || out.isEmpty) throw StateError('ZIP encoder returned no data');
    return Uint8List.fromList(out);
  }

  // ── Download ──────────────────────────────────────────────────

  static Future<String> downloadPolicyPdf(PolicyPdfSpec spec) async =>
      saveFile(spec.fileName, await policyPdf(spec), mime: 'application/pdf');

  static Future<String> downloadStoreData() async {
    // Yield one frame so the caller's spinner paints before the build.
    await Future<void>.delayed(const Duration(milliseconds: 16));
    return saveFile(storeDataFileName, storeDataZip(), mime: 'application/zip');
  }

  // ── Helpers ───────────────────────────────────────────────────

  static ArchiveFile _file(String name, List<int> bytes) => ArchiveFile(name, bytes.length, bytes);

  static String _usd(double v) => v.toStringAsFixed(2);

  /// UTF-8 with BOM + CRLF so Excel opens accents and "•••" correctly.
  static List<int> _csv(List<List<Object?>> rows) {
    String q(Object? v) {
      final s = '${v ?? ''}';
      return RegExp(r'[",\r\n]').hasMatch(s) ? '"${s.replaceAll('"', '""')}"' : s;
    }

    final text = rows.map((r) => r.map(q).join(',')).join('\r\n');
    return [0xEF, 0xBB, 0xBF, ...utf8.encode('$text\r\n')];
  }

  /// Helvetica covers Latin-1 only: map typographic marks, drop the rest.
  static String _latin(String s) {
    const map = {'’': "'", '‘': "'", '“': '"', '”': '"', '–': '-', '—': '-', '•': '*', '…': '...', '−': '-', ' ': ' '};
    final b = StringBuffer();
    for (final r in s.runes) {
      final ch = String.fromCharCode(r);
      b.write(map[ch] ?? (r < 256 ? ch : '?'));
    }
    return b.toString();
  }
}
