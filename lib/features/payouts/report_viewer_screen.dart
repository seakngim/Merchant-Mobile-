import 'package:flutter/material.dart';

import '../../core/i18n/tr.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/common.dart';
import 'report_doc.dart';
import 'share_report_sheet.dart';

// ── RP5 · Report file viewer ──────────────────────────────────────
/// Renders the mock exported report as document pages (PDF) or as an
/// orders sheet (CSV). [range] is the already-localised period.
class ReportViewerScreen extends StatefulWidget {
  const ReportViewerScreen({super.key, required this.range, this.format = 'PDF'});
  final String range, format;

  @override
  State<ReportViewerScreen> createState() => _ReportViewerScreenState();
}

class _ReportViewerScreenState extends State<ReportViewerScreen> {
  final _keys = List.generate(reportPages, (_) => GlobalKey());
  int _page = 1;

  bool get _csv => isCsv(widget.format);
  String get _file => reportFileName(widget.format);

  bool _onScroll(ScrollNotification n) {
    final h = MediaQuery.sizeOf(context).height;
    var page = 1;
    for (final (i, k) in _keys.indexed) {
      final box = k.currentContext?.findRenderObject() as RenderBox?;
      if (box == null || !box.attached) continue;
      if (box.localToGlobal(Offset.zero).dy < h * 0.45) page = i + 1;
    }
    if (page != _page) setState(() => _page = page);
    return false;
  }

  void _share() => showShareReportSheet(context, _file, subtitle: widget.range);

  @override
  Widget build(BuildContext context) {
    final range = widget.range;
    return Scaffold(
      backgroundColor: AppColors.bgMuted,
      appBar: MerchantBar(
        _file,
        actions: [
          Tooltip(
            message: tr(context, 'Share'),
            child: Material(
              color: AppColors.actionPrimarySubtle,
              borderRadius: BorderRadius.circular(12),
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: _share,
                child: SizedBox(width: 40, height: 40, child: Icon(Icons.ios_share_rounded, size: 18, color: AppColors.textLink)),
              ),
            ),
          ),
        ],
      ),
      body: NotificationListener<ScrollNotification>(
        onNotification: _onScroll,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          children: _csv
              ? [
                  ReportPage(children: [
                    ReportHead(title: '$reportStoreName · ${tr(context, 'Orders')}', range: range),
                    const ReportOrdersTable(size: 11),
                    Text(trn(context, '+ {n} more orders', {'n': ReportData.orders - ReportData.orderRows.length}),
                        style: AppText.caption.copyWith(fontSize: 11)),
                  ]),
                ]
              : [
                  KeyedSubtree(key: _keys[0], child: ReportPage(children: reportSummaryPage(context, range))),
                  const SizedBox(height: 14),
                  KeyedSubtree(key: _keys[1], child: ReportPage(children: reportProductsPage(context, range))),
                  const SizedBox(height: 14),
                  KeyedSubtree(key: _keys[2], child: ReportPage(children: reportOrdersPage(context, range))),
                ],
        ),
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(color: AppColors.bgCanvas, border: Border(top: BorderSide(color: AppColors.borderDefault))),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: Row(children: [
              Expanded(
                child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(
                    _csv
                        ? trn(context, '{n} rows', {'n': ReportData.orders})
                        : trn(context, 'Page {n} of {total}', {'n': _page, 'total': reportPages}),
                    style: AppText.label.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 1),
                  Text(tr(context, 'Saved in Files › Red Ant'), style: AppText.caption.copyWith(fontSize: 11, fontWeight: FontWeight.w400)),
                ]),
              ),
              const SizedBox(width: 10),
              OutlinedButton(
                onPressed: _share,
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.textPrimary,
                  side: BorderSide(color: AppColors.borderDefault),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                ),
                child: Text(tr(context, 'Open with…'), style: AppText.label),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
