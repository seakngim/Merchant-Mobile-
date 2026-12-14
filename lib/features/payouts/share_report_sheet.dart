import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/i18n/tr.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/common.dart';
import '../dashboard/dash_widgets.dart';

/// RP4 · Share report sheet (Card).
///
/// Tapping a person sends the file to them on Telegram; tapping an app shares
/// through it; "Save" saves to Files; "Copy secure link" copies a mock link.
/// The result is shown as a toast on [context] (RP3 shared).
Future<void> showShareReportSheet(BuildContext context, String fileName, {String? subtitle}) async {
  final msg = await showCardSheet<String>(
    context,
    scroll: true,
    builder: (ctx) => _ShareReportSheet(fileName: fileName, subtitle: subtitle),
  );
  if (msg == null || !context.mounted) return;
  showToast(context, msg, icon: Icons.check_circle_outline_rounded);
}

class _Person {
  const _Person(this.initials, this.name, this.role, this.color, {this.group = 0});
  final String initials, name, role;
  final Color color;
  final int group;
}

const _people = [
  _Person('SN', 'Sreyneang', 'Accountant', Color(0xFF0D8CDE)),
  _Person('DV', 'Davy', 'Manager', Color(0xFF8C5CF5)),
  _Person('BK', 'Bakery team', 'Group', Color(0xFF17A34A), group: 6),
];

class _App {
  const _App(this.name, this.icon, this.color);
  final String name;
  final IconData icon;
  final Color color;
}

const _apps = [
  _App('Telegram', Icons.send_rounded, Color(0xFF29A1DE)),
  _App('Gmail', Icons.mail_outline_rounded, Color(0xFFEB4236)),
  _App('Messenger', Icons.chat_bubble_outline_rounded, Color(0xFF0085FF)),
  _App('Drive', Icons.folder_outlined, Color(0xFFFABD05)),
];

class _ShareReportSheet extends StatelessWidget {
  const _ShareReportSheet({required this.fileName, this.subtitle});
  final String fileName;
  final String? subtitle;

  String _role(BuildContext c, _Person p) => p.group > 0 ? trn(c, 'Group · {n}', {'n': p.group}) : tr(c, p.role);

  @override
  Widget build(BuildContext context) {
    return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(color: AppColors.bgSubtle, borderRadius: BorderRadius.circular(14)),
        child: Row(children: [
          const IconTile(Icons.download_rounded, size: 40, radius: 10, iconSize: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(fileName, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.bodyStrong.copyWith(fontWeight: FontWeight.w700)),
              if (subtitle != null) ...[
                const SizedBox(height: 1),
                Text(subtitle!, style: AppText.caption.copyWith(fontSize: 11, fontWeight: FontWeight.w400)),
              ],
            ]),
          ),
        ]),
      ),
      const SizedBox(height: 16),
      const CapsLabel('Send to'),
      const SizedBox(height: 12),
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          for (final p in _people) ...[
            _Target(
              label: p.name,
              sub: _role(context, p),
              round: true,
              bg: p.color,
              child: Text(p.initials, style: AppText.title.copyWith(color: Colors.white)),
              onTap: () => Navigator.pop(
                context,
                trn(context, 'Sent to {name} ({role}) on {app}', {'name': tr(context, p.name), 'role': _role(context, p), 'app': 'Telegram'}),
              ),
            ),
            const SizedBox(width: 14),
          ],
          _Target(
            label: tr(context, 'More'),
            round: true,
            bg: AppColors.bgSubtle,
            child: Icon(Icons.add_rounded, size: 22, color: AppColors.textSecondary),
            onTap: () => showToast(context, 'More contacts are coming in the next build', icon: Icons.info_outline_rounded),
          ),
        ]),
      ),
      const SizedBox(height: 16),
      const CapsLabel('Share via'),
      const SizedBox(height: 12),
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          for (final a in _apps) ...[
            _Target(
              label: a.name,
              bg: a.color,
              child: Icon(a.icon, size: 22, color: Colors.white),
              onTap: () => Navigator.pop(context, trn(context, 'Shared via {app} · {file}', {'app': a.name, 'file': fileName})),
            ),
            const SizedBox(width: 14),
          ],
          _Target(
            label: tr(context, 'Save'),
            bg: const Color(0xFF63738C),
            child: const Icon(Icons.download_rounded, size: 22, color: Colors.white),
            onTap: () => Navigator.pop(context, trn(context, 'Saved to Files · {file}', {'file': fileName})),
          ),
        ]),
      ),
      const SizedBox(height: 16),
      Material(
        color: AppColors.bgCanvas,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: BorderSide(color: AppColors.borderDefault)),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () {
            Clipboard.setData(ClipboardData(text: 'https://merchant.redant.app/r/hera-7Kx2Qp/$fileName'));
            Navigator.pop(context, tr(context, 'Secure link copied · expires in 7 days'));
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(children: [
              Icon(Icons.copy_rounded, size: 18, color: AppColors.textBody),
              const SizedBox(width: 10),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(tr(context, 'Copy secure link'), style: AppText.bodyStrong),
                  const SizedBox(height: 1),
                  Text(tr(context, 'Anyone with the link can view · expires in 7 days'), style: AppText.caption.copyWith(fontSize: 11, fontWeight: FontWeight.w400)),
                ]),
              ),
            ]),
          ),
        ),
      ),
      const SizedBox(height: 8),
      TextButton(
        onPressed: () => Navigator.pop(context),
        style: TextButton.styleFrom(foregroundColor: AppColors.actionPrimary, minimumSize: const Size.fromHeight(54)),
        child: Text(tr(context, 'Cancel'), style: AppText.button.copyWith(color: AppColors.textLink)),
      ),
    ]);
  }
}

/// 52px avatar / app tile with a label (and optional sub-label) below.
class _Target extends StatelessWidget {
  const _Target({required this.label, required this.bg, required this.child, required this.onTap, this.sub, this.round = false});
  final String label;
  final String? sub;
  final Color bg;
  final Widget child;
  final VoidCallback onTap;
  final bool round;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: label,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: SizedBox(
            width: 64,
            child: Column(children: [
              Container(
                width: 52,
                height: 52,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(round ? 26 : 14)),
                child: child,
              ),
              const SizedBox(height: 4),
              Text(label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: AppText.caption.copyWith(
                    fontSize: 11,
                    color: round ? AppColors.textPrimary : AppColors.textBody,
                    fontWeight: round ? FontWeight.w600 : FontWeight.w500,
                  )),
              if (sub != null)
                Text(sub!, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: AppText.caption.copyWith(fontSize: 11, fontWeight: FontWeight.w400)),
            ]),
          ),
        ),
      );
}
