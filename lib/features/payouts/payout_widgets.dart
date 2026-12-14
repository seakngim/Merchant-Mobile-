import 'package:flutter/material.dart';

import '../../core/i18n/tr.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import 'payout_account_state.dart';

/// Small pieces shared by the payout-account and report-file screens.

/// 40×40 bank logo tile ("ABA" on teal, "WING" on lime …).
class BankLogo extends StatelessWidget {
  const BankLogo(this.bank, {super.key, this.size = 40});
  final PayoutBank bank;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: bank.logoBg, borderRadius: BorderRadius.circular(size * 0.3)),
        child: Text(
          bank.logo,
          maxLines: 1,
          style: AppText.caption.copyWith(color: bank.logoFg, fontSize: bank.logoSize * size / 40, fontWeight: FontWeight.w800, height: 1, letterSpacing: 0),
        ),
      );
}

/// Small rounded status tag: CURRENT (green) / VERIFYING (amber) / NEW.
class MiniTag extends StatelessWidget {
  const MiniTag(this.en, {super.key, Color? fg, Color? bg}) : _bg = bg, _fg = fg, _warning = false;
  const MiniTag.warning(this.en, {super.key})
      : _warning = true,
        _fg = null,
        _bg = null;
  final String en;
  final bool _warning;
  final Color? _bg;
  Color get bg => _bg ?? (_warning ? AppColors.warningBg : AppColors.successBg);
  final Color? _fg;
  Color get fg => _fg ?? (_warning ? AppColors.warning : AppColors.success);

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(8)),
        child: Text(tr(context, en).toUpperCase(),
            style: AppText.overline.copyWith(color: fg, fontSize: 10, letterSpacing: 0.2, height: 1.3)),
      );
}

/// 22px radio: red ring + dot when selected, grey ring otherwise.
class RadioDot extends StatelessWidget {
  const RadioDot({super.key, required this.selected, this.enabled = true});
  final bool selected, enabled;

  @override
  Widget build(BuildContext context) => AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        width: 22,
        height: 22,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: selected ? AppColors.actionPrimary : AppColors.bgCanvas,
          border: Border.all(color: selected ? AppColors.actionPrimary : (enabled ? AppColors.borderStrong : AppColors.borderDefault), width: 1.5),
        ),
        child: selected
            ? Container(width: 8, height: 8, decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle))
            : null,
      );
}

/// Light-blue note with a leading icon (security / schedule notes).
class InfoNote extends StatelessWidget {
  const InfoNote({super.key, required this.text, this.icon = Icons.info_outline_rounded});

  /// Already translated.
  final String text;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(color: AppColors.infoBg, borderRadius: BorderRadius.circular(14)),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(padding: const EdgeInsets.only(top: 1), child: Icon(icon, size: 16, color: AppColors.info)),
          const SizedBox(width: 10),
          Expanded(
            child: Text(text, style: AppText.caption.copyWith(color: AppColors.textBody, fontWeight: FontWeight.w400, height: 17 / 12)),
          ),
        ]),
      );
}

/// Grey intro paragraph under the header (MR4 / MR7).
class IntroText extends StatelessWidget {
  const IntroText(this.en, {super.key});
  final String en;

  @override
  Widget build(BuildContext context) => Text(tr(context, en), style: AppText.body.copyWith(color: AppColors.textSecondary));
}
