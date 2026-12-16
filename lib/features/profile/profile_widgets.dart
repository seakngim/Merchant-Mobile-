import 'package:flutter/material.dart';

import '../../core/i18n/tr.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/common.dart';

/// Shared pieces for the Profile / settings screens (Figma "Menu item",
/// grouped setting cards, switches, steppers, info notes, mini map).

/// Small grey caps label above a group ("STORE", "MONEY").
class GroupLabel extends StatelessWidget {
  const GroupLabel(this.text, {super.key, Color? color}) : _color = color;
  final String text;
  final Color? _color;
  Color get color => _color ?? AppColors.textDisabled;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(left: 2),
        child: Text(tr(context, text).toUpperCase(),
            style: AppText.overline.copyWith(color: color, letterSpacing: 0.6)),
      );
}

/// White rounded card holding rows separated by 1px dividers.
class GroupCard extends StatelessWidget {
  const GroupCard({super.key, required this.children, this.radius = 16});
  final List<Widget> children;
  final double radius;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: AppColors.bgCanvas,
          borderRadius: BorderRadius.circular(radius),
          border: Border.all(color: AppColors.borderDefault),
        ),
        clipBehavior: Clip.antiAlias,
        child: Material(
          color: Colors.transparent,
          child: Column(children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0) Divider(height: 1, thickness: 1, color: AppColors.borderDefault),
              children[i],
            ],
          ]),
        ),
      );
}

/// Figma "Menu item": 36px red-tint icon tile · label · value · chevron.
class MenuRow extends StatelessWidget {
  const MenuRow({
    super.key,
    required this.icon,
    required this.label,
    this.value,
    this.translateValue = true,
    this.sub,
    this.onTap,
    this.trailing,
    this.danger = false,
    Color? iconFg,
    Color? iconBg,
  }) : _iconBg = iconBg, _iconFg = iconFg;
  final IconData icon;
  final String label;
  final String? value, sub;
  final bool translateValue, danger;
  final VoidCallback? onTap;
  final Widget? trailing;
  final Color? _iconBg;
  Color get iconBg => _iconBg ?? AppColors.actionPrimarySubtle;
  final Color? _iconFg;
  Color get iconFg => _iconFg ?? AppColors.actionPrimary;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
          child: Row(children: [
            IconTile(icon, fg: iconFg, bg: iconBg, size: 36, iconSize: 18, radius: 10),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(tr(context, label),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.bodyLarge.copyWith(
                        fontWeight: FontWeight.w600, color: danger ? AppColors.danger : AppColors.textPrimary)),
                if (sub != null)
                  Text(tr(context, sub!), maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.caption.copyWith(fontWeight: FontWeight.w400)),
              ]),
            ),
            if (value != null) ...[
              const SizedBox(width: 8),
              // Capped so a long value ("ABA ••• 7710", Khmer) ellipsizes
              // instead of pushing the label into a RenderFlex overflow.
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width < 360 ? 110 : 160),
                child: Text(translateValue ? tr(context, value!) : value!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.end,
                    style: AppText.label.copyWith(fontWeight: FontWeight.w500, color: AppColors.textSecondary)),
              ),
            ],
            const SizedBox(width: 6),
            trailing ?? Icon(Icons.chevron_right_rounded, size: 18, color: AppColors.textDisabled),
          ]),
        ),
      );
}

/// Title + subtitle row with a trailing control (switch / stepper).
class SettingRow extends StatelessWidget {
  const SettingRow({super.key, required this.title, this.sub, required this.trailing, this.onTap, this.subColor});
  final String title;
  final String? sub;
  final Widget trailing;
  final VoidCallback? onTap;
  final Color? subColor;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(tr(context, title), style: AppText.bodyStrong),
                if (sub != null)
                  Text(tr(context, sub!), style: AppText.caption.copyWith(fontSize: 11, fontWeight: FontWeight.w400, color: subColor)),
              ]),
            ),
            const SizedBox(width: 12),
            trailing,
          ]),
        ),
      );
}

/// 48×28 green switch (Figma "Switch").
class GreenSwitch extends StatelessWidget {
  const GreenSwitch({super.key, required this.value, required this.onChanged});
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => Semantics(
        toggled: value,
        button: true,
        child: GestureDetector(
          onTap: () => onChanged(!value),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            width: 48,
            height: 28,
            padding: const EdgeInsets.all(3),
            alignment: value ? Alignment.centerRight : Alignment.centerLeft,
            decoration: BoxDecoration(
              color: value ? AppColors.success : AppColors.borderStrong,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Container(
              width: 22,
              height: 22,
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                boxShadow: [BoxShadow(color: Color(0x290F172A), blurRadius: 3, offset: Offset(0, 1))],
              ),
            ),
          ),
        ),
      );
}

/// "−  15 min  +" stepper.
class ValueStepper extends StatelessWidget {
  const ValueStepper({super.key, required this.value, required this.onMinus, required this.onPlus, this.valueWidth = 52});
  final String value;
  final VoidCallback? onMinus, onPlus;
  final double valueWidth;

  Widget _btn(String t, VoidCallback? onTap, Color color) => Material(
        color: AppColors.bgCanvas,
        borderRadius: BorderRadius.circular(9),
        child: InkWell(
          borderRadius: BorderRadius.circular(9),
          onTap: onTap,
          child: SizedBox(
            width: 30,
            height: 30,
            child: Center(
              child: Text(t, style: AppText.title.copyWith(fontSize: 15, color: onTap == null ? AppColors.textDisabled : color)),
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: AppColors.bgSubtle,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.borderDefault),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          _btn('−', onMinus, AppColors.textPrimary),
          SizedBox(
            width: valueWidth,
            child: Text(value, textAlign: TextAlign.center, maxLines: 1, style: AppText.label.copyWith(fontWeight: FontWeight.w700)),
          ),
          _btn('+', onPlus, AppColors.actionPrimary),
        ]),
      );
}

/// Blue info note (icon + text).
class InfoNote extends StatelessWidget {
  const InfoNote(this.text, {super.key, this.icon = Icons.info_outline_rounded, Color? fg, Color? bg, this.translate = true}) : _bg = bg, _fg = fg;
  final String text;
  final IconData icon;
  final Color? _bg;
  Color get bg => _bg ?? AppColors.infoBg;
  final Color? _fg;
  Color get fg => _fg ?? AppColors.info;
  final bool translate;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12)),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(padding: const EdgeInsets.only(top: 1), child: Icon(icon, size: 16, color: fg)),
          const SizedBox(width: 10),
          Expanded(child: Text(translate ? tr(context, text) : text, style: AppText.caption.copyWith(fontWeight: FontWeight.w400, color: AppColors.textBody))),
        ]),
      );
}

/// Text-only red link button used under sheet CTAs ("Cancel", "Stay signed in").
class SheetTextButton extends StatelessWidget {
  const SheetTextButton(this.label, {super.key, this.onTap});
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: double.infinity,
        height: 48,
        child: TextButton(
          onPressed: onTap ?? () => Navigator.maybePop(context),
          style: TextButton.styleFrom(foregroundColor: AppColors.actionPrimary, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
          child: Text(tr(context, label), style: AppText.title.copyWith(color: AppColors.textLink)),
        ),
      );
}

/// Sheet heading with the icon tile on the LEFT of the title (Figma "· Card" sheets).
class SheetTitleRow extends StatelessWidget {
  const SheetTitleRow(this.title, {super.key, this.subtitle, required this.icon, Color? iconFg, Color? iconBg, this.translateSubtitle = true}) : _iconBg = iconBg, _iconFg = iconFg;
  final String title;
  final String? subtitle;
  final IconData icon;
  final Color? _iconBg;
  Color get iconBg => _iconBg ?? AppColors.actionPrimarySubtle;
  final Color? _iconFg;
  Color get iconFg => _iconFg ?? AppColors.actionPrimary;
  final bool translateSubtitle;

  @override
  // Modal standard: no icon tile; [icon] colours kept for call sites.
  Widget build(BuildContext context) => SizedBox(
        width: double.infinity,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(tr(context, title), style: AppText.h3.copyWith(fontSize: 20, fontWeight: FontWeight.w600)),
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Text(translateSubtitle ? tr(context, subtitle!) : subtitle!, style: AppText.body.copyWith(color: AppColors.textSecondary)),
          ],
        ]),
      );
}

/// Mock street map (light green blocks + white roads), optional radius circle and store pin.
class MiniMap extends StatelessWidget {
  const MiniMap({super.key, this.height = 190, this.radius});
  final double height;

  /// Diameter of the dashed delivery-radius circle, or null for none.
  final double? radius;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: height,
        width: double.infinity,
        child: ClipRect(
          child: LayoutBuilder(builder: (context, box) {
            final w = box.maxWidth;
            Widget road({double? top, double? left, double? width, double? height}) => Positioned(
                  top: top ?? 0,
                  left: left ?? 0,
                  child: Container(width: width ?? w, height: height ?? this.height, color: Colors.white),
                );
            return Stack(children: [
              Positioned.fill(child: Container(color: const Color(0xFFE5EDE5))),
              road(top: height * 0.13, height: 5),
              road(top: height * 0.37, height: 10),
              road(top: height * 0.74, height: 6),
              road(left: w * 0.11, width: 6),
              road(left: w * 0.335, width: 10),
              road(left: w * 0.7, width: 6),
              if (radius != null)
                Center(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    width: radius,
                    height: radius,
                    decoration: BoxDecoration(
                      color: const Color(0x1FDB2626),
                      shape: BoxShape.circle,
                      border: Border.all(color: const Color(0x99DB2626), width: 2),
                    ),
                  ),
                ),
              Center(
                child: Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: AppColors.actionPrimary,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.bgCanvas, width: 3),
                    boxShadow: const [BoxShadow(color: Color(0x330F172A), blurRadius: 6, offset: Offset(0, 2))],
                  ),
                  child: const Icon(Icons.storefront_outlined, size: 15, color: Colors.white),
                ),
              ),
            ]);
          }),
        ),
      );
}

/// Selectable rounded chip (category / reason chips), red outline + check when selected.
class ToggleChip extends StatelessWidget {
  const ToggleChip({super.key, required this.label, required this.selected, required this.onTap, this.check = true});
  final String label;
  final bool selected, check;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: selected ? AppColors.actionPrimarySubtle : AppColors.bgCanvas,
        shape: StadiumBorder(side: BorderSide(color: selected ? AppColors.textLink : AppColors.borderDefault)),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 7, 12, 7),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              if (selected && check) ...[Icon(Icons.check_rounded, size: 14, color: AppColors.textLink), const SizedBox(width: 6)],
              Text(tr(context, label),
                  style: AppText.label.copyWith(color: selected ? AppColors.textLink : AppColors.textPrimary)),
            ]),
          ),
        ),
      );
}
