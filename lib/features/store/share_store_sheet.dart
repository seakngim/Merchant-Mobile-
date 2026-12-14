import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/i18n/tr.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/theme/dark_mode.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/common.dart';
import '../profile/profile_state.dart';

/// PV3 · Share store link (card sheet) + PV3b copied state.
/// "Copy" puts the link on the clipboard and flips to a green "Copied" chip.
Future<void> showShareStoreLinkSheet(BuildContext context) =>
    showCardSheet<void>(context, scroll: true, builder: (_) => _ShareStoreSheet(host: context));

/// "hera-co-bakery" from the store name.
String storeSlug(String name) =>
    name.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '-').replaceAll(RegExp(r'^-+|-+$'), '');

/// Public store link (no scheme), e.g. "redant.app/s/hera-co-bakery".
String storeLink() => 'redant.app/s/${storeSlug(ProfileState.instance.storeName)}';

class _ShareStoreSheet extends StatefulWidget {
  const _ShareStoreSheet({required this.host});

  /// Context under the sheet — toasts after the sheet closes go there.
  final BuildContext host;

  @override
  State<_ShareStoreSheet> createState() => _ShareStoreSheetState();
}

class _ShareStoreSheetState extends State<_ShareStoreSheet> {
  bool _copied = false;
  bool _banner = false;
  int _seq = 0;

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: 'https://${storeLink()}'));
    if (!mounted) return;
    final seq = ++_seq;
    setState(() {
      _copied = true;
      _banner = true;
    });
    await Future.delayed(const Duration(milliseconds: 2600));
    if (mounted && seq == _seq) setState(() => _banner = false);
  }

  void _shareTo(String app) {
    Navigator.pop(context);
    final host = widget.host;
    if (host.mounted) {
      showToast(host, trn(host, 'Store link ready to share in {app}', {'app': tr(host, app)}), icon: Icons.ios_share_rounded);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      AnimatedSize(
        duration: const Duration(milliseconds: 180),
        child: _banner
            ? Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(color: AppColors.bgInverse, borderRadius: BorderRadius.circular(12)),
                  child: Row(children: [
                    const Icon(Icons.check_circle_outline_rounded, size: 20, color: Colors.white),
                    const SizedBox(width: 10),
                    Expanded(child: T('Store link copied — paste it anywhere', style: AppText.bodyStrong.copyWith(color: Colors.white))),
                  ]),
                ),
              )
            : const SizedBox(width: double.infinity),
      ),
      T('Share your store', style: AppText.h3.copyWith(fontSize: 20, fontWeight: FontWeight.w700)),
      const SizedBox(height: 4),
      T('Customers who open this link land on your store page in the Red Ant app.',
          style: AppText.label.copyWith(fontWeight: FontWeight.w400, color: AppColors.textSecondary)),
      const SizedBox(height: 16),
      // QR card
      Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: AppColors.bgMuted, borderRadius: BorderRadius.circular(16)),
        child: Row(children: [
          DarkExempt(
            child: Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8)),
              child: CustomPaint(painter: _QrPainter(storeLink())),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              T('Scan to open', style: AppText.bodyStrong.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              T('Print it for your counter, menu or bags.', style: AppText.caption.copyWith(fontWeight: FontWeight.w400)),
              const SizedBox(height: 4),
              InkWell(
                onTap: () => showToast(widget.host, 'QR code saved to Photos', icon: Icons.download_rounded),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(Icons.download_rounded, size: 15, color: AppColors.textLink),
                    const SizedBox(width: 6),
                    T('Download QR', style: AppText.label.copyWith(color: AppColors.textLink)),
                  ]),
                ),
              ),
            ]),
          ),
        ]),
      ),
      const SizedBox(height: 16),
      // Link + copy
      Container(
        padding: const EdgeInsets.fromLTRB(14, 6, 6, 6),
        decoration: BoxDecoration(
          color: AppColors.bgCanvas,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.borderDefault),
        ),
        child: Row(children: [
          Expanded(
            child: Text(storeLink(),
                maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.bodyStrong.copyWith(fontWeight: FontWeight.w500)),
          ),
          const SizedBox(width: 10),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 160),
            child: Material(
              key: ValueKey(_copied),
              color: _copied ? AppColors.successBg : AppColors.actionPrimarySubtle,
              borderRadius: BorderRadius.circular(10),
              child: InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: _copy,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(_copied ? Icons.check_rounded : Icons.copy_rounded,
                        size: 15, color: _copied ? AppColors.success : AppColors.actionPrimary),
                    const SizedBox(width: 6),
                    T(_copied ? 'Copied' : 'Copy',
                        style: AppText.label.copyWith(fontWeight: FontWeight.w700, color: _copied ? AppColors.success : AppColors.actionPrimary)),
                  ]),
                ),
              ),
            ),
          ),
        ]),
      ),
      const SizedBox(height: 16),
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, crossAxisAlignment: CrossAxisAlignment.start, children: [
        _app(Icons.send_outlined, 'Telegram'),
        _app(Icons.chat_bubble_outline_rounded, 'Messenger'),
        _app(Icons.mail_outline_rounded, 'Email'),
        _app(Icons.more_horiz_rounded, 'More'),
      ]),
      const SizedBox(height: 16),
      AppButton(label: 'Done', type: ButtonType.ghost, onPressed: () => Navigator.pop(context)),
    ]);
  }

  Widget _app(IconData icon, String label) => SizedBox(
        width: 72,
        child: Column(children: [
          Material(
            color: AppColors.bgMuted,
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => _shareTo(label),
              child: SizedBox(width: 50, height: 50, child: Icon(icon, size: 22, color: AppColors.textPrimary)),
            ),
          ),
          const SizedBox(height: 6),
          Text(tr(context, label),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.caption.copyWith(color: AppColors.textBody)),
        ]),
      );
}

/// Mock QR: three finder squares, pseudo-random modules from [data],
/// and the red Red Ant mark in the middle.
class _QrPainter extends CustomPainter {
  _QrPainter(this.data);
  final String data;

  @override
  void paint(Canvas canvas, Size size) {
    const n = 21;
    final m = (size.width - 12) / n;
    const origin = Offset(6, 6);
    final ink = Paint()..color = AppColors.textPrimary;
    var s = data.codeUnits.fold<int>(7, (a, c) => (a * 31 + c) & 0x7fffffff);
    bool rnd() {
      s = (s * 1103515245 + 12345) & 0x7fffffff;
      return (s >> 8) % 100 < 46;
    }

    bool inFinder(int x, int y) =>
        (x < 8 && y < 8) || (x >= n - 8 && y < 8) || (x < 8 && y >= n - 8);
    Rect cell(int x, int y) => Rect.fromLTWH(origin.dx + x * m, origin.dy + y * m, m, m);

    for (var y = 0; y < n; y++) {
      for (var x = 0; x < n; x++) {
        if (inFinder(x, y)) continue;
        if (x >= 8 && x <= 12 && y >= 8 && y <= 12) continue; // centre mark
        if (rnd()) canvas.drawRect(cell(x, y), ink);
      }
    }
    for (final (fx, fy) in [(0, 0), (n - 7, 0), (0, n - 7)]) {
      final outer = Rect.fromLTWH(origin.dx + fx * m, origin.dy + fy * m, 7 * m, 7 * m);
      canvas.drawRect(outer, ink);
      canvas.drawRect(outer.deflate(m), Paint()..color = Colors.white);
      canvas.drawRect(outer.deflate(2 * m), ink);
    }
    final c = Rect.fromCenter(center: size.center(Offset.zero), width: 20, height: 20);
    canvas.drawRRect(RRect.fromRectAndRadius(c, const Radius.circular(6)), Paint()..color = AppColors.actionPrimary);
    canvas.drawRRect(
        RRect.fromRectAndRadius(c, const Radius.circular(6)),
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2);
  }

  @override
  bool shouldRepaint(_QrPainter old) => old.data != data;
}
