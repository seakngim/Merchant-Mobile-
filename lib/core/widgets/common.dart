import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../i18n/tr.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import '../theme/app_theme.dart';
import '../utils/responsive.dart';

/// Shared building blocks for the Merchant app (Figma "Merchant — Components"
/// and the Driver-app design system it reuses).

// ── Text helpers ──────────────────────────────────────────────────
/// JetBrains Mono — order numbers (#RA-48231) in the Figma frames.
TextStyle mono(double size, {Color? color, FontWeight weight = FontWeight.w500}) =>
    GoogleFonts.jetBrainsMono(fontSize: size, color: color ?? AppColors.textPrimary, fontWeight: weight);

// ── Toast (C/Toast) ───────────────────────────────────────────────
int _toastSeq = 0;

/// Dark floating toast with a green check, auto-hides after 3 s.
/// [text] is translated, so pass the English string.
void showToast(BuildContext context, String text, {IconData icon = Icons.check_circle, String? action, VoidCallback? onAction}) {
  final seq = ++_toastSeq;
  final messenger = ScaffoldMessenger.of(context);
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      duration: const Duration(seconds: 3),
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 96),
      content: Row(children: [
        Icon(icon, color: AppColors.green400, size: 20),
        const SizedBox(width: 10),
        Expanded(child: Text(tr(context, text))),
      ]),
      action: action == null ? null : SnackBarAction(label: tr(context, action), textColor: AppColors.red300, onPressed: onAction ?? () {}),
    ));
  // SnackBars with an action don't auto-dismiss on some platforms.
  if (action != null) {
    Future.delayed(const Duration(seconds: 4), () {
      if (seq == _toastSeq) messenger.hideCurrentSnackBar();
    });
  }
}

// ── Surfaces ──────────────────────────────────────────────────────
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.onTap,
    Color? color,
    Color? borderColor,
    this.borderWidth = 1,
    this.radius = 18,
  }) : _borderColor = borderColor, _color = color;
  final Widget child;
  final EdgeInsets padding;
  final VoidCallback? onTap;
  final Color? _borderColor;
  Color get borderColor => _borderColor ?? AppColors.borderDefault;
  final Color? _color;
  Color get color => _color ?? AppColors.bgCanvas;
  final double borderWidth, radius;

  @override
  Widget build(BuildContext context) => Material(
        color: color,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radius),
          side: BorderSide(color: borderColor, width: borderWidth),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(onTap: onTap, child: Padding(padding: padding, child: child)),
      );
}

/// Rounded status pill: NEW / WAITING / OPEN / Active / Low stock …
/// [text] is translated.
class Pill extends StatelessWidget {
  const Pill(this.text, {super.key, Color? fg, Color? bg, this.icon, this.dot = false, this.radius = 999, this.uppercase = false}) : _bg = bg, _fg = fg, _tone = _PillTone.neutral;
  final String text;
  final _PillTone _tone;
  final Color? _bg;
  Color get bg => _bg ?? _tone.bg;
  final Color? _fg;
  Color get fg => _fg ?? _tone.fg;
  final IconData? icon;
  final bool dot, uppercase;
  final double radius;

  const Pill.success(this.text, {super.key, this.icon, this.dot = false, this.uppercase = false})
      : _tone = _PillTone.success, _fg = null, _bg = null, radius = 999;
  const Pill.warning(this.text, {super.key, this.icon, this.dot = false, this.uppercase = false})
      : _tone = _PillTone.warning, _fg = null, _bg = null, radius = 999;
  const Pill.danger(this.text, {super.key, this.icon, this.dot = false, this.uppercase = false})
      : _tone = _PillTone.danger, _fg = null, _bg = null, radius = 999;
  const Pill.info(this.text, {super.key, this.icon, this.dot = false, this.uppercase = false})
      : _tone = _PillTone.info, _fg = null, _bg = null, radius = 999;
  const Pill.neutral(this.text, {super.key, this.icon, this.dot = false, this.uppercase = false})
      : _tone = _PillTone.neutral, _fg = null, _bg = null, radius = 999;

  @override
  Widget build(BuildContext context) {
    final t = tr(context, text);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(radius)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (dot) ...[Container(width: 7, height: 7, decoration: BoxDecoration(color: fg, shape: BoxShape.circle)), const SizedBox(width: 5)],
        if (icon != null) ...[Icon(icon, size: 12, color: fg), const SizedBox(width: 3)],
        Text(uppercase ? t.toUpperCase() : t, style: AppText.overline.copyWith(color: fg, letterSpacing: 0.3, fontSize: 11)),
      ]),
    );
  }
}

/// Token pairs for the [Pill] named constructors (resolved at build time so
/// they follow light / dark mode).
enum _PillTone {
  success,
  warning,
  danger,
  info,
  neutral;

  Color get fg => switch (this) {
        success => AppColors.success,
        warning => AppColors.warning,
        danger => AppColors.actionPrimary,
        info => AppColors.infoText,
        neutral => AppColors.textSecondary,
      };
  Color get bg => switch (this) {
        success => AppColors.successBg,
        warning => AppColors.warningBg,
        danger => AppColors.actionPrimarySubtle,
        info => AppColors.infoBg,
        neutral => AppColors.bgMuted,
      };
}

/// Square tinted icon (quick actions, notification rows, settings rows).
class IconTile extends StatelessWidget {
  const IconTile(this.icon, {super.key, Color? fg, Color? bg, this.size = 40, this.iconSize, this.radius}) : _bg = bg, _fg = fg;
  final IconData icon;
  final Color? _bg;
  Color get bg => _bg ?? AppColors.actionPrimarySubtle;
  final Color? _fg;
  Color get fg => _fg ?? AppColors.actionPrimary;
  final double size;
  final double? iconSize, radius;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(radius ?? size * 0.3)),
        child: Icon(icon, size: iconSize ?? size * 0.47, color: fg),
      );
}

/// Round initials avatar (customers, staff).
class InitialsAvatar extends StatelessWidget {
  const InitialsAvatar(this.initials, {super.key, this.size = 36, Color? bg, Color? fg}) : _fg = fg, _bg = bg;
  final String initials;
  final double size;
  final Color? _fg;
  Color get fg => _fg ?? AppColors.textSecondary;
  final Color? _bg;
  Color get bg => _bg ?? AppColors.bgSubtle;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: bg, shape: BoxShape.circle, border: Border.all(color: AppColors.borderDefault)),
        child: Text(initials, style: AppText.label.copyWith(color: fg, fontWeight: FontWeight.w700, fontSize: size * 0.36)),
      );
}

/// "Pending orders [3 waiting]          See all"
class SectionHead extends StatelessWidget {
  const SectionHead(this.title, {super.key, this.badge, this.action, this.onAction});
  final String title;
  final String? badge, action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Row(children: [
        // Title group fills the row so the action link is flush right.
        Expanded(
          child: Row(children: [
            Flexible(child: Text(tr(context, title), style: AppText.h3.copyWith(fontWeight: FontWeight.w800))),
            if (badge != null) ...[const SizedBox(width: 8), Pill.danger(badge!)],
          ]),
        ),
        if (action != null)
          InkWell(
            onTap: onAction,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Text(tr(context, action!), style: AppText.label.copyWith(color: AppColors.textLink)),
            ),
          ),
      ]);
}

// ── App bars ──────────────────────────────────────────────────────
/// 40×40 rounded-square header button (back, search, add).
class SquareButton extends StatelessWidget {
  const SquareButton({super.key, required this.icon, this.onTap, this.tooltip, this.filled = false, this.dark = false, this.badge, this.size = 40});

  /// Side of the square (44 for primary toggles such as the menu button).
  final double size;
  final IconData icon;
  final VoidCallback? onTap;
  final String? tooltip;

  /// Red filled (the "+" add button on Products).
  final bool filled;

  /// Dark header variant (dashboard).
  final bool dark;
  final int? badge;

  @override
  Widget build(BuildContext context) {
    final bg = filled ? AppColors.actionPrimary : (dark ? AppColors.bgInverseRaised : AppColors.bgMuted);
    final fg = filled || dark ? Colors.white : AppColors.textPrimary;
    final btn = Material(
      color: bg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: dark ? BorderSide(color: AppColors.slate700) : BorderSide.none,
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: SizedBox(width: size, height: size, child: Icon(icon, size: size >= 44 ? 22 : 20, color: fg)),
      ),
    );
    return Tooltip(
      message: tooltip == null ? '' : tr(context, tooltip!),
      child: Stack(clipBehavior: Clip.none, children: [
        btn,
        if (badge != null && badge! > 0)
          Positioned(
            left: 26,
            top: -6,
            child: Container(
              constraints: const BoxConstraints(minWidth: 18),
              height: 18,
              padding: const EdgeInsets.symmetric(horizontal: 4),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColors.actionPrimary,
                borderRadius: BorderRadius.circular(9),
                border: Border.all(color: dark ? AppColors.bgInverse : AppColors.bgCanvas, width: 2),
              ),
              child: Text('$badge', style: AppText.overline.copyWith(color: Colors.white, letterSpacing: 0, height: 1)),
            ),
          ),
      ]),
    );
  }
}

/// Light header: [back]   Centered title   [actions]  (Pending orders, Products…)
class MerchantBar extends StatelessWidget implements PreferredSizeWidget {
  const MerchantBar(this.title, {super.key, this.actions = const [], this.showBack = true, this.onBack, this.subtitle, this.bottom});
  final String title;
  final String? subtitle;
  final List<Widget> actions;
  final bool showBack;
  final VoidCallback? onBack;
  final PreferredSizeWidget? bottom;

  @override
  Size get preferredSize => Size.fromHeight(60 + (bottom?.preferredSize.height ?? 0));

  @override
  Widget build(BuildContext context) => AppBar(
        backgroundColor: AppColors.bgCanvas,
        surfaceTintColor: Colors.transparent,
        automaticallyImplyLeading: false,
        toolbarHeight: 60,
        centerTitle: true,
        leadingWidth: 64,
        leading: showBack
            ? Center(child: SquareButton(icon: Icons.chevron_left, tooltip: 'Back', onTap: onBack ?? () => Navigator.maybePop(context)))
            : null,
        title: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(tr(context, title), style: AppText.h3.copyWith(fontWeight: FontWeight.w800), maxLines: 1, overflow: TextOverflow.ellipsis),
          if (subtitle != null) Text(subtitle!, style: AppText.caption),
        ]),
        actions: [...actions, const SizedBox(width: 16)],
        bottom: bottom,
        shape: Border(bottom: BorderSide(color: AppColors.borderDefault)),
      );
}

// ── Card sheets ("· Card" frames) ─────────────────────────────────
/// Bottom sheet drawn as a floating card (Figma "… sheet · Card"):
/// 12px from the screen edges, radius 24, with a grab handle.
/// [scroll]: content scrolls when taller than the sheet (default — keeps
/// short/landscape screens from overflowing). Pass `false` only for sheets
/// that manage their own scrolling with a Flexible/Expanded body.
Future<R?> showCardSheet<R>(BuildContext context, {required WidgetBuilder builder, bool scroll = true}) =>
    showModalBottomSheet<R>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: const Color(0x8C0F172A),
      // Tablet / desktop: a centred card, not a full-width strip.
      constraints: const BoxConstraints(maxWidth: Responsive.sheetMaxWidth),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(12, 0, 12, 12 + MediaQuery.viewInsetsOf(ctx).bottom),
          child: Material(
            color: AppColors.bgCanvas,
            borderRadius: BorderRadius.circular(AppRadius.sheet),
            clipBehavior: Clip.antiAlias,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(ctx).height * 0.86),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                const SizedBox(height: 10),
                Container(width: 40, height: 4, decoration: BoxDecoration(color: AppColors.borderStrong, borderRadius: BorderRadius.circular(2))),
                Flexible(
                  child: scroll
                      ? SingleChildScrollView(padding: const EdgeInsets.fromLTRB(20, 14, 20, 20), child: builder(ctx))
                      : Padding(padding: const EdgeInsets.fromLTRB(20, 14, 20, 20), child: builder(ctx)),
                ),
              ]),
            ),
          ),
        ),
      ),
    );

/// Sheet heading: optional icon tile, title, subtitle (all translated).
class SheetHeader extends StatelessWidget {
  const SheetHeader(this.title, {super.key, this.subtitle, this.icon, Color? iconFg, Color? iconBg, this.center = false, this.inline = false})
      : _iconBg = iconBg,
        _iconFg = iconFg;

  /// Icon tile left of the title/subtitle (Figma "Add a size" / "Add an add-on").
  final bool inline;
  final String title;
  final String? subtitle;
  final IconData? icon;
  final Color? _iconBg;
  Color get iconBg => _iconBg ?? AppColors.actionPrimarySubtle;
  final Color? _iconFg;
  Color get iconFg => _iconFg ?? AppColors.actionPrimary;
  final bool center;

  /// Modal standard: no icon tile, title + subtitle flush left at full
  /// width. [icon], [center] and [inline] are kept for older call sites but
  /// no longer change the layout.
  @override
  Widget build(BuildContext context) => SizedBox(
        width: double.infinity,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(tr(context, title), style: AppText.h3.copyWith(fontSize: 20, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Text(tr(context, subtitle!), style: AppText.body.copyWith(color: AppColors.textSecondary)),
          ],
        ]),
      );
}

/// Selectable option row used inside sheets (reasons, durations).
class OptionTile extends StatelessWidget {
  const OptionTile({super.key, required this.label, required this.selected, required this.onTap, this.sub, this.icon});
  final String label;
  final String? sub;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Material(
          color: selected ? AppColors.actionPrimarySubtle : AppColors.bgCanvas,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: selected ? AppColors.textLink : AppColors.borderDefault, width: selected ? 1.5 : 1),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(children: [
                if (icon != null) ...[Icon(icon, size: 20, color: selected ? AppColors.textLink : AppColors.textSecondary), const SizedBox(width: 10)],
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(tr(context, label), style: AppText.bodyStrong),
                    if (sub != null) Text(tr(context, sub!), style: AppText.caption),
                  ]),
                ),
                Icon(selected ? Icons.radio_button_checked : Icons.radio_button_off,
                    color: selected ? AppColors.actionPrimary : AppColors.borderStrong, size: 22),
              ]),
            ),
          ),
        ),
      );
}

// ── Inputs ────────────────────────────────────────────────────────
/// Figma Text field: label above, 52 high, radius 12. Never pre-filled.
class AppTextField extends StatelessWidget {
  const AppTextField({
    super.key,
    required this.label,
    required this.controller,
    this.hint,
    this.icon,
    this.prefixText,
    this.suffix,
    this.obscure = false,
    this.error,
    this.helper,
    this.keyboard,
    this.onChanged,
    this.maxLines = 1,
    this.autofill,
  });
  final String label;
  final TextEditingController controller;
  final String? hint, prefixText, error, helper;
  final IconData? icon;
  final Widget? suffix;
  final bool obscure;
  final TextInputType? keyboard;
  final ValueChanged<String>? onChanged;
  final int maxLines;
  final Iterable<String>? autofill;

  @override
  Widget build(BuildContext context) {
    final err = error;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(
        padding: const EdgeInsets.only(left: 2, bottom: 6),
        child: Text(tr(context, label), style: AppText.label.copyWith(color: AppColors.textBody)),
      ),
      TextField(
        controller: controller,
        obscureText: obscure,
        keyboardType: keyboard,
        onChanged: onChanged,
        maxLines: maxLines,
        autofillHints: autofill,
        enableSuggestions: !obscure,
        autocorrect: !obscure,
        style: AppText.bodyLarge.copyWith(color: AppColors.textPrimary),
        decoration: InputDecoration(
          hintText: hint == null ? null : tr(context, hint!),
          // Prefix ("+\$", "+855 ⌄") is always visible with a divider, like the
          // Figma Text field — InputDecoration.prefixText only shows on focus.
          prefixIcon: prefixText != null
              ? Padding(
                  padding: const EdgeInsets.only(left: 14, right: 10),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Text(prefixText!.trim(), style: AppText.bodyStrong.copyWith(fontSize: 15)),
                    const SizedBox(width: 10),
                    Container(width: 1, height: 22, color: AppColors.borderDefault),
                  ]),
                )
              : icon == null
                  ? null
                  : Icon(icon, size: 20, color: AppColors.textSecondary),
          prefixIconConstraints: const BoxConstraints(minWidth: 44, minHeight: 0),
          suffixIcon: suffix,
          errorText: err == null ? null : tr(context, err),
          helperText: helper == null ? null : tr(context, helper!),
          fillColor: err != null ? AppColors.dangerBg : AppColors.bgCanvas,
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
        ),
      ),
    ]);
  }
}

// ── Misc ──────────────────────────────────────────────────────────
class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.title, this.body, this.action, this.onAction});
  final IconData icon;
  final String title;
  final String? body, action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          IconTile(icon, size: 64, fg: AppColors.textSecondary, bg: AppColors.bgMuted),
          const SizedBox(height: 14),
          Text(tr(context, title), style: AppText.title, textAlign: TextAlign.center),
          if (body != null) ...[
            const SizedBox(height: 4),
            Text(tr(context, body!), style: AppText.body.copyWith(color: AppColors.textSecondary), textAlign: TextAlign.center),
          ],
          if (action != null) ...[
            const SizedBox(height: 14),
            OutlinedButton(onPressed: onAction, child: Text(tr(context, action!))),
          ],
        ]),
      );
}

/// Segmented filter chip row ("All · 3", "Delivery · 2" …).
class FilterChips extends StatelessWidget {
  const FilterChips({super.key, required this.labels, required this.selected, required this.onSelected, this.counts, this.dark = false});
  final List<String> labels;
  final List<int>? counts;
  final int selected;
  final ValueChanged<int> onSelected;

  /// Dark selected chip (Products: black "All 14") vs red outline (Pending orders).
  final bool dark;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 38,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          itemCount: labels.length,
          separatorBuilder: (_, _) => const SizedBox(width: 8),
          itemBuilder: (context, i) {
            final on = i == selected;
            final c = counts?[i];
            final (Color bg, Color fg, Color border) = on
                ? (dark ? (AppColors.bgInverse, Colors.white, AppColors.bgInverse) : (AppColors.actionPrimarySubtle, AppColors.actionPrimary, AppColors.actionPrimary))
                : (AppColors.bgCanvas, AppColors.textPrimary, AppColors.borderDefault);
            return Material(
              color: bg,
              shape: StadiumBorder(side: BorderSide(color: border, width: on && !dark ? 1.5 : 1)),
              child: InkWell(
                customBorder: const StadiumBorder(),
                onTap: () => onSelected(i),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Text(tr(context, labels[i]), style: AppText.label.copyWith(color: fg)),
                    if (c != null) ...[
                      const SizedBox(width: 6),
                      dark
                          ? Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                              decoration: BoxDecoration(color: on ? AppColors.actionPrimary : AppColors.bgMuted, borderRadius: BorderRadius.circular(999)),
                              child: Text('$c', style: AppText.overline.copyWith(color: on ? Colors.white : AppColors.textBody, letterSpacing: 0)),
                            )
                          : Text('· $c', style: AppText.label.copyWith(color: fg)),
                    ],
                  ]),
                ),
              ),
            );
          },
        ),
      );
}
