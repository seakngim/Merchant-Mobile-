import 'package:flutter/material.dart';

import '../../core/i18n/tr.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/common.dart';
import '../auth/auth_widgets.dart' show CtaShadow;
import '../dashboard/dash_widgets.dart';
import 'report_doc.dart';
import 'report_viewer_screen.dart';
import 'share_report_sheet.dart';

// ── RP3 · Report ready (+ RP3 shared toast via the share sheet) ───
/// [range] is the already-localised period ("Mon 21 – Sun 27 Sep");
/// [format] is 'PDF' or 'CSV'.
class ReportReadyScreen extends StatelessWidget {
  const ReportReadyScreen({super.key, required this.range, required this.format, this.fileName, this.savedTo});
  final String range, format;

  /// The real saved file and where it went (Downloads / a path).
  final String? fileName, savedTo;

  @override
  Widget build(BuildContext context) {
    final csv = isCsv(format);
    final file = fileName ?? reportFileName(format);
    return Scaffold(
      backgroundColor: AppColors.bgMuted,
      appBar: const MerchantBar('Export report'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
        children: [
          AppCard(
            radius: 16,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
            child: Column(children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(color: AppColors.successBg, shape: BoxShape.circle),
                child: Icon(Icons.check_circle_outline_rounded, size: 26, color: AppColors.success),
              ),
              const SizedBox(height: 6),
              Text(tr(context, 'Report ready'), style: AppText.h3.copyWith(fontSize: 20)),
              const SizedBox(height: 6),
              Text(range, style: AppText.caption),
            ]),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(color: AppColors.bgSubtle, borderRadius: BorderRadius.circular(14)),
            child: Row(children: [
              Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: csv ? AppColors.successBg : AppColors.actionPrimarySubtle,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(csv ? 'CSV' : 'PDF',
                    style: AppText.caption.copyWith(fontWeight: FontWeight.w700, color: csv ? AppColors.success : AppColors.actionPrimary)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(file, style: AppText.bodyStrong.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 2),
                  Text(
                    csv
                        ? trn(context, '{size} · {n} rows · opens in Excel', {'size': '36 KB', 'n': ReportData.orders})
                        : trn(context, '{size} · {n} pages · charts included', {'size': '248 KB', 'n': reportPages}),
                    style: AppText.caption.copyWith(fontSize: 11, fontWeight: FontWeight.w400),
                  ),
                  const SizedBox(height: 4),
                  Row(children: [
                    Icon(Icons.folder_outlined, size: 13, color: AppColors.textSecondary),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(savedTo != null ? trn(context, 'Saved to {where}', {'where': savedTo!}) : tr(context, 'Saved in Files › Red Ant'),
                          maxLines: 1, overflow: TextOverflow.ellipsis,
                          style: AppText.caption.copyWith(fontSize: 11, fontWeight: FontWeight.w500, color: AppColors.textSecondary)),
                    ),
                  ]),
                ]),
              ),
            ]),
          ),
          const SizedBox(height: 12),
          const CapsLabel('Preview', tracking: 0),
          const SizedBox(height: 12),
          InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => _open(context),
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: csv ? 16 : 40, vertical: 14),
              decoration: BoxDecoration(color: AppColors.bgSubtle, borderRadius: BorderRadius.circular(16)),
              child: csv
                  ? ReportPage(compact: true, children: [
                      const ReportOrdersTable(size: 9, rows: 5),
                      ReportFooterRows(total: ReportData.orders),
                    ])
                  : ReportPage(compact: true, children: reportSummaryPage(context, range, compact: true)),
            ),
          ),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(
              child: AppButton(
                label: 'Share',
                type: ButtonType.ghost,
                onPressed: () => showShareReportSheet(context, file, subtitle: range),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(child: CtaShadow(child: AppButton(label: 'Open file', onPressed: () => _open(context)))),
          ]),
          const SizedBox(height: 10),
          TextButton(
            onPressed: () => Navigator.pop(context),
            style: TextButton.styleFrom(foregroundColor: AppColors.actionPrimary, minimumSize: const Size.fromHeight(54)),
            child: Text(tr(context, 'Done'), style: AppText.button.copyWith(color: AppColors.textLink)),
          ),
        ],
      ),
    );
  }

  void _open(BuildContext context) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => ReportViewerScreen(range: range, format: format)));
}

/// "Showing 5 of 142 rows" under the CSV preview.
class ReportFooterRows extends StatelessWidget {
  const ReportFooterRows({super.key, required this.total, this.shown = 5});
  final int total, shown;

  @override
  Widget build(BuildContext context) => Text(
        trn(context, 'Showing {n} of {total} rows', {'n': shown, 'total': total}),
        style: AppText.caption.copyWith(fontSize: 11, color: AppColors.textDisabled, fontWeight: FontWeight.w500),
      );
}
