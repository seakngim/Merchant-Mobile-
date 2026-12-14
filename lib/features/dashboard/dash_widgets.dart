import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/i18n/tr.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';

/// Small building blocks shared by Dashboard, Revenue, Payouts and Reports.

String langCode(BuildContext context) => Localizations.maybeLocaleOf(context)?.languageCode ?? 'en';

const _zhMonth = {'Jan': 1, 'Feb': 2, 'Mar': 3, 'Apr': 4, 'May': 5, 'Jun': 6, 'Jul': 7, 'Aug': 8, 'Sep': 9, 'Oct': 10, 'Nov': 11, 'Dec': 12};

/// "Wed 23 Sep" / "ពុធ 23 កញ្ញា" / "9月23日 周三". [mon] and [wd] are English keys ('Sep', 'Wed').
String dayMonth(BuildContext c, int d, String mon, {String? wd}) {
  if (langCode(c) == 'zh') return '${_zhMonth[mon]}月$d日${wd == null ? '' : ' ${tr(c, wd)}'}';
  return '${wd == null ? '' : '${tr(c, wd)} '}$d ${tr(c, mon)}';
}

/// "14 – 20 Sep", "31 Aug – 6 Sep", "Mon 21 – Sun 27 Sep" (localised).
String dateRange(BuildContext c, int d1, String m1, int d2, String m2, {String? wd1, String? wd2}) {
  final zh = langCode(c) == 'zh';
  if (m1 != m2) return '${dayMonth(c, d1, m1, wd: wd1)} – ${dayMonth(c, d2, m2, wd: wd2)}';
  if (zh) {
    final a = wd1 == null ? '' : '（${tr(c, wd1)}）';
    final b = wd2 == null ? '' : '（${tr(c, wd2)}）';
    return '${_zhMonth[m1]}月$d1日$a – $d2日$b';
  }
  final a = wd1 == null ? '' : '${tr(c, wd1)} ';
  final b = wd2 == null ? '' : '${tr(c, wd2)} ';
  return '$a$d1 – $b$d2 ${tr(c, m1)}';
}

/// Chart axis label for a weekday key ('Thu' → "T" / "ព្រ" / "四").
String dayShort(BuildContext c, String day) => langCode(c) == 'en' ? day.substring(0, 1) : tr(c, 'd.$day');

/// "BREAKDOWN" — translated, upper-cased (no-op for Khmer / Chinese).
class CapsLabel extends StatelessWidget {
  const CapsLabel(this.en, {super.key, Color? color, this.tracking = 1.2, this.weight = FontWeight.w700}) : _color = color;
  final String en;
  final Color? _color;
  Color get color => _color ?? AppColors.textDisabled;
  final double tracking;
  final FontWeight weight;

  @override
  Widget build(BuildContext context) => Text(
        tr(context, en).toUpperCase(),
        style: AppText.overline.copyWith(color: color, letterSpacing: tracking, fontWeight: weight),
      );
}

/// Green "+12% vs last Wed" style delta pill.
class DeltaPill extends StatelessWidget {
  const DeltaPill(this.text, {super.key, this.good = true, this.icon, this.radius = 10});
  final String text;

  /// true = green, false = red, null = neutral grey.
  final bool? good;
  final IconData? icon;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final (Color fg, Color bg) = switch (good) {
      true => (AppColors.success, AppColors.successBg),
      false => (AppColors.danger, AppColors.dangerBg),
      null => (AppColors.textSecondary, AppColors.bgSubtle),
    };
    return Container(
      padding: EdgeInsets.fromLTRB(icon == null ? 8 : 6, 3, 8, 3),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(radius)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (icon != null) ...[Icon(icon, size: 12, color: fg), const SizedBox(width: 2)],
        Text(text, style: AppText.overline.copyWith(color: fg, letterSpacing: 0)),
      ]),
    );
  }
}

/// Vertical bar chart (dashboard week, revenue, reports).
class MiniBarChart extends StatelessWidget {
  const MiniBarChart({
    super.key,
    required this.values,
    required this.labels,
    required this.highlight,
    this.maxHeight = 64,
    this.topLabel,
    Color? barColor,
    this.barWidth,
    this.gap = 10,
    this.labelSize = 11,
    this.radius,
    this.areaHeight,
  }) : _barColor = barColor;
  final List<double> values;
  final List<String> labels;
  final int highlight;
  final double maxHeight, gap, labelSize;
  final String? topLabel;
  final Color? _barColor;
  Color get barColor => _barColor ?? AppColors.borderDefault;
  final double? barWidth, areaHeight;
  final BorderRadius? radius;

  @override
  Widget build(BuildContext context) {
    final top = values.isEmpty ? 1.0 : values.reduce(math.max);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (var i = 0; i < values.length; i++) ...[
          if (i > 0) SizedBox(width: gap),
          Expanded(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              if (i == highlight && topLabel != null) ...[
                Text(topLabel!, style: AppText.overline.copyWith(color: AppColors.textLink, letterSpacing: 0)),
                const SizedBox(height: 6),
              ],
              SizedBox(
                height: areaHeight,
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: Container(
                    height: math.max(4.0, values[i] / top * maxHeight),
                    width: barWidth ?? double.infinity,
                    decoration: BoxDecoration(
                      color: i == highlight ? AppColors.actionPrimary : barColor,
                      borderRadius: radius ?? const BorderRadius.vertical(top: Radius.circular(6), bottom: Radius.circular(2)),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                labels[i],
                maxLines: 1,
                overflow: TextOverflow.clip,
                style: AppText.caption.copyWith(
                  fontSize: labelSize,
                  fontWeight: i == highlight ? FontWeight.w700 : FontWeight.w500,
                  color: i == highlight ? AppColors.textPrimary : AppColors.textDisabled,
                ),
              ),
            ]),
          ),
        ],
      ],
    );
  }
}

/// Segmented period switch: Today | This week | September.
class PeriodTabs extends StatelessWidget {
  const PeriodTabs({super.key, required this.labels, required this.selected, required this.onSelected, this.redSelected = false, Color? bg, this.bordered = false, this.fontSize = 14}) : _bg = bg;
  final List<String> labels;
  final int selected;
  final ValueChanged<int> onSelected;
  final bool redSelected, bordered;
  final Color? _bg;
  Color get bg => _bg ?? AppColors.bgMuted;
  final double fontSize;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(14),
          border: bordered ? Border.all(color: AppColors.borderDefault) : null,
        ),
        child: Row(children: [
          for (var i = 0; i < labels.length; i++) ...[
            if (i > 0) const SizedBox(width: 4),
            Expanded(
              child: Semantics(
                selected: i == selected,
                button: true,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onSelected(i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 9),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: i == selected ? AppColors.bgCanvas : Colors.transparent,
                      borderRadius: BorderRadius.circular(10),
                      boxShadow: i == selected ? const [BoxShadow(color: Color(0x14000000), blurRadius: 3, offset: Offset(0, 1))] : null,
                    ),
                    child: Text(
                      tr(context, labels[i]),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.label.copyWith(
                        fontSize: fontSize,
                        fontWeight: i == selected ? FontWeight.w700 : FontWeight.w600,
                        color: i == selected ? (redSelected ? AppColors.actionPrimary : AppColors.textPrimary) : AppColors.textSecondary,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ]),
      );
}

/// Label ··· value row with an optional divider below (breakdown tables).
class KvRow extends StatelessWidget {
  const KvRow(this.label, this.value, {super.key, Color? valueColor, this.strong = false, this.divider = true, this.padding = const EdgeInsets.symmetric(vertical: 11)}) : _valueColor = valueColor;
  final String label, value;
  final Color? _valueColor;
  Color get valueColor => _valueColor ?? AppColors.textPrimary;
  final bool strong, divider;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Container(
        padding: padding,
        decoration: BoxDecoration(border: divider ? Border(bottom: BorderSide(color: AppColors.borderDefault)) : null),
        child: Row(children: [
          Expanded(
            child: Text(
              label,
              style: strong ? AppText.bodyStrong.copyWith(fontWeight: FontWeight.w700) : AppText.body,
            ),
          ),
          const SizedBox(width: 10),
          Text(value, style: AppText.bodyStrong.copyWith(color: valueColor, fontWeight: strong ? FontWeight.w800 : FontWeight.w600)),
        ]),
      );
}

/// White bordered card that hosts [KvRow]s (radius 16, side padding 16).
class TableCard extends StatelessWidget {
  const TableCard({super.key, required this.children, this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 4)});
  final List<Widget> children;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: padding,
        decoration: BoxDecoration(
          color: AppColors.bgCanvas,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.borderDefault),
        ),
        child: Column(children: children),
      );
}

/// Thin progress track (top sellers, products).
class ShareBar extends StatelessWidget {
  const ShareBar(this.fraction, {super.key, this.height = 6, Color? track}) : _track = track;
  final double fraction, height;
  final Color? _track;
  Color get track => _track ?? AppColors.bgMuted;

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(height / 2),
        child: Container(
          height: height,
          color: track,
          alignment: Alignment.centerLeft,
          child: FractionallySizedBox(
            widthFactor: fraction.clamp(0.02, 1.0),
            child: Container(
              decoration: BoxDecoration(color: AppColors.actionPrimary, borderRadius: BorderRadius.circular(height / 2)),
            ),
          ),
        ),
      );
}

/// Green-track switch used in sheets.
class AppSwitch extends StatelessWidget {
  const AppSwitch({super.key, required this.value, required this.onChanged});
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => Switch(
        value: value,
        onChanged: onChanged,
        activeTrackColor: AppColors.success,
        inactiveTrackColor: AppColors.borderStrong,
        thumbColor: const WidgetStatePropertyAll(Colors.white),
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      );
}

/// Sheet title row: tinted icon tile + title + subtitle (MP1 / MC1 / RP2).
class SheetTitleRow extends StatelessWidget {
  const SheetTitleRow({super.key, required this.icon, required this.fg, required this.bg, required this.title, this.subtitle});
  final IconData icon;
  final Color fg, bg;
  final String title;
  final String? subtitle;

  @override
  // Modal standard: no icon tile; [icon]/[fg]/[bg] kept for call sites.
  Widget build(BuildContext context) => SizedBox(
        width: double.infinity,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: AppText.h3.copyWith(fontSize: 20, fontWeight: FontWeight.w600)),
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Text(subtitle!, style: AppText.body.copyWith(color: AppColors.textSecondary, height: 1.35)),
          ],
        ]),
      );
}
