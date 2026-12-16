import 'package:flutter/material.dart';

import '../../core/i18n/tr.dart';
import '../../core/services/document_export_service.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/common.dart';

export '../../core/services/document_export_service.dart' show PolicyPdfSpec;

/// "Download PDF" on every agreement screen — terracotta #C2410C fill with a
/// #FFFFFF icon and label in Light and Dark (primary AppButton, DarkExempt).
/// Builds the PDF with [DocumentExportService], then the browser downloads
/// it (web) or it is saved + shared (Android / iOS). The confirmation only
/// shows once the file really exists; failures show an error instead.
class PolicyPdfButton extends StatefulWidget {
  const PolicyPdfButton(this.spec, {super.key});
  final PolicyPdfSpec spec;

  @override
  State<PolicyPdfButton> createState() => _PolicyPdfButtonState();
}

class _PolicyPdfButtonState extends State<PolicyPdfButton> {
  bool _busy = false;

  Future<void> _download() async {
    setState(() => _busy = true);
    try {
      await DocumentExportService.downloadPolicyPdf(widget.spec);
      if (!mounted) return;
      showToast(context, trn(context, 'Downloaded {file}', {'file': widget.spec.fileName}), icon: Icons.download_done_rounded);
    } catch (_) {
      if (!mounted) return;
      showToast(context, 'Couldn’t download the PDF · try again', icon: Icons.error_outline_rounded);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => AppButton(
        label: 'Download PDF',
        icon: Icons.download_rounded,
        loading: _busy,
        onPressed: _download,
      );
}
