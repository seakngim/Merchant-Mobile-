import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/i18n/tr.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/common.dart';
import '../dashboard/dash_widgets.dart';
import '../payouts/report_doc.dart' show reportFileName;
import '../payouts/report_ready_screen.dart';
import '../profile/profile_state.dart';
import '../../core/utils/save_file.dart';
import 'sales_export.dart';

/// RP2 · Export report sheet (Card). Download shows an in-sheet progress
/// state, then the sheet closes with the RP1 "Saved to Files" toast and
/// pushes RP3 · Report ready.
///
/// The file is REAL: the PDF / CSV is built from the period on Reports and
/// saved — the browser's Downloads on web, ~/Downloads on desktop.
Future<void> showExportReportSheet(BuildContext context, {required String range, required SalesExport export}) async {
  final result = await showCardSheet<({String format, bool email, List<bool> include})>(
    context,
    scroll: true,
    builder: (ctx) => _ExportBody(range: range),
  );
  if (result == null || !context.mounted) return;
  final csv = result.format == 'CSV';
  final file = '${export.fileStem}.${csv ? 'csv' : 'pdf'}';
  final inc = result.include;
  String where;
  try {
    final bytes = csv
        ? export.toCsv(sales: inc[0], top: inc[1], payouts: inc[2])
        : export.toPdf(sales: inc[0], top: inc[1], payouts: inc[2]);
    where = await saveFile(file, bytes, mime: csv ? 'text/csv' : 'application/pdf');
  } catch (_) {
    if (context.mounted) showToast(context, 'Couldn’t save the report · try again', icon: Icons.error_outline_rounded);
    return;
  }
  if (!context.mounted) return;
  // Web: the browser's Downloads folder. Desktop: the full path.
  final place = where == 'Downloads' ? tr(context, 'Downloads') : where;
  showToast(
    context,
    result.email
        ? trn(context, '{file} saved to {where} · emailed to you', {'file': file, 'where': place})
        : trn(context, '{file} saved to {where}', {'file': file, 'where': place}),
    icon: Icons.check_circle_outline_rounded,
  );
  Navigator.push(context, MaterialPageRoute(builder: (_) => ReportReadyScreen(range: range, format: result.format, fileName: file, savedTo: place)));
}

class _ExportBody extends StatefulWidget {
  const _ExportBody({required this.range});
  final String range;

  @override
  State<_ExportBody> createState() => _ExportBodyState();
}

class _ExportBodyState extends State<_ExportBody> {
  static const _sections = ['Sales & orders', 'Top products', 'Payouts & commission'];
  var _csv = false;
  final _include = [true, true, true];
  var _email = false;

  /// null = idle, 0–1 = downloading.
  double? _progress;
  Timer? _timer;

  bool get _busy => _progress != null;
  String get _format => _csv ? 'CSV' : 'PDF';

  void _download() {
    setState(() => _progress = 0);
    // Mock download: ~1.2 s for the PDF (bigger), ~0.8 s for the CSV.
    final step = _csv ? 0.08 : 0.055;
    _timer = Timer.periodic(const Duration(milliseconds: 60), (t) {
      if (!mounted) return t.cancel();
      final next = (_progress ?? 0) + step;
      if (next >= 1) {
        t.cancel();
        setState(() => _progress = 1);
        Future.delayed(const Duration(milliseconds: 250), () {
          if (mounted) Navigator.pop(context, (format: _format, email: _email, include: List.of(_include)));
        });
      } else {
        setState(() => _progress = next);
      }
    });
  }

  void _stop() {
    _timer?.cancel();
    setState(() => _progress = null);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final csv = _csv;
    return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SheetTitleRow(
          icon: Icons.download_rounded,
          fg: AppColors.actionPrimary,
          bg: AppColors.actionPrimarySubtle,
          title: tr(context, 'Export report'),
          subtitle: widget.range,
        ),
        const SizedBox(height: 16),
        const CapsLabel('Format'),
        const SizedBox(height: 10),
        IgnorePointer(
          ignoring: _busy,
          child: IntrinsicHeight(
            child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Expanded(
                child: _FormatCard(
                  icon: Icons.description_outlined,
                  title: 'PDF',
                  sub: 'Summary with charts',
                  selected: !csv,
                  onTap: () => setState(() => _csv = false),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _FormatCard(
                  icon: Icons.insert_drive_file_outlined,
                  title: 'CSV',
                  sub: 'Every order, for Excel',
                  selected: csv,
                  onTap: () => setState(() => _csv = true),
                ),
              ),
            ]),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          tr(context, csv
              ? 'One row per order with items, payment and commission. Opens in Excel or Google Sheets.'
              : 'A tidy summary with charts, top products and payouts. Good for sharing.'),
          style: AppText.label.copyWith(fontWeight: FontWeight.w400, color: AppColors.textSecondary, height: 1.35),
        ),
        const SizedBox(height: 16),
        const CapsLabel('Include'),
        const SizedBox(height: 10),
        IgnorePointer(
          ignoring: _busy,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.bgCanvas,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.borderDefault),
            ),
            child: Column(children: [
              for (var i = 0; i < _sections.length; i++)
                InkWell(
                  onTap: () => setState(() => _include[i] = !_include[i]),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    child: Row(children: [
                      Checkbox(value: _include[i], onChanged: (v) => setState(() => _include[i] = v ?? false)),
                      const SizedBox(width: 4),
                      Expanded(child: Text(tr(context, _sections[i]), style: AppText.body.copyWith(fontWeight: FontWeight.w500, color: AppColors.textPrimary))),
                    ]),
                  ),
                ),
            ]),
          ),
        ),
        if (!_include.contains(true)) ...[
          const SizedBox(height: 8),
          Text(tr(context, 'Pick at least one section'), style: AppText.caption.copyWith(color: AppColors.textLink, fontWeight: FontWeight.w500)),
        ],
        const SizedBox(height: 12),
        IgnorePointer(
          ignoring: _busy,
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () => setState(() => _email = !_email),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.borderDefault),
              ),
              child: Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(tr(context, 'Also email it to me'), style: AppText.bodyStrong.copyWith(fontSize: 15)),
                    const SizedBox(height: 2),
                    Text(ProfileState.instance.storeEmail, style: AppText.label.copyWith(fontWeight: FontWeight.w400, color: AppColors.textSecondary)),
                  ]),
                ),
                const SizedBox(width: 10),
                AppSwitch(value: _email, onChanged: (v) => setState(() => _email = v)),
              ]),
            ),
          ),
        ),
        const SizedBox(height: 16),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 180),
          child: _busy
              ? _DownloadProgress(key: const ValueKey('dl'), file: reportFileName(_format), csv: csv, progress: _progress!)
              : AppButton(
                  key: const ValueKey('btn'),
                  label: csv ? 'Download CSV' : 'Download PDF',
                  icon: Icons.download_rounded,
                  onPressed: _include.contains(true) ? _download : null,
                ),
        ),
        const SizedBox(height: 6),
        TextButton(
          onPressed: _busy ? _stop : () => Navigator.pop(context),
          style: TextButton.styleFrom(foregroundColor: AppColors.actionPrimary, minimumSize: const Size.fromHeight(48)),
          child: Text(tr(context, _busy ? 'Stop download' : 'Cancel'), style: AppText.button.copyWith(color: AppColors.textLink)),
        ),
      ]);
  }
}

/// Replaces the Download button while the mock file is being saved:
/// file badge + name, "Downloading… 64%" and a red progress bar.
class _DownloadProgress extends StatelessWidget {
  const _DownloadProgress({super.key, required this.file, required this.csv, required this.progress});
  final String file;
  final bool csv;
  final double progress;

  @override
  Widget build(BuildContext context) {
    final done = progress >= 1;
    final pct = (progress.clamp(0, 1) * 100).round();
    return Semantics(
      liveRegion: true,
      label: done ? tr(context, 'Saved') : trn(context, 'Downloading… {p}%', {'p': pct}),
      child: Container(
        constraints: const BoxConstraints(minHeight: 56),
        padding: const EdgeInsets.fromLTRB(12, 10, 14, 12),
        decoration: BoxDecoration(
          color: AppColors.bgSubtle,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.borderDefault),
        ),
        child: Row(children: [
          Container(
            width: 40,
            height: 40,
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
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(
                  child: Text(file, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.label.copyWith(fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                ),
                const SizedBox(width: 8),
                done
                    ? Icon(Icons.check_circle_rounded, size: 18, color: AppColors.success)
                    : Text('$pct%', style: AppText.caption.copyWith(fontWeight: FontWeight.w700, color: AppColors.textSecondary)),
              ]),
              const SizedBox(height: 4),
              Text(
                done ? tr(context, 'Saved in Files › Red Ant') : tr(context, 'Downloading…'),
                style: AppText.caption.copyWith(fontSize: 11, fontWeight: FontWeight.w400),
              ),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: LinearProgressIndicator(
                  value: progress.clamp(0, 1).toDouble(),
                  minHeight: 5,
                  backgroundColor: AppColors.borderDefault,
                  valueColor: AlwaysStoppedAnimation(done ? AppColors.success : AppColors.actionPrimary),
                ),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _FormatCard extends StatelessWidget {
  const _FormatCard({required this.icon, required this.title, required this.sub, required this.selected, required this.onTap});
  final IconData icon;
  final String title, sub;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? AppColors.actionPrimary : AppColors.textPrimary;
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? AppColors.actionPrimarySubtle : AppColors.bgCanvas,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: selected ? AppColors.red300 : AppColors.borderDefault, width: selected ? 1.5 : 1),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(icon, size: 20, color: selected ? AppColors.textLink : AppColors.textSecondary),
              const SizedBox(height: 6),
              Text(title, style: AppText.title.copyWith(fontSize: 17, color: fg)),
              const SizedBox(height: 2),
              Text(tr(context, sub), style: AppText.caption.copyWith(fontWeight: FontWeight.w400)),
            ]),
          ),
        ),
      ),
    );
  }
}
