import 'package:flutter/material.dart';
import '../i18n/tr.dart';

import '../theme/app_colors.dart';
import '../theme/dark_mode.dart';
import '../theme/app_text.dart';
import '../theme/app_theme.dart';

/// Figma C/Button: Primary (red CTA), Secondary (outline), Dark, Success,
/// Ghost, Destructive.
enum ButtonType { primary, secondary, ghost, destructive, dark, success }

enum ButtonSize { large, medium }

/// C/Button — Type × State × Size (Large 52 / Medium 48, radius 12).
/// Sheet tiers (Merchant modal standard): primary = terracotta fill + white;
/// secondary = brand outline (back-out on destructive sheets);
/// ghost = neutral outlined secondary (white / #1E293B surface, #CBD5E1 /
/// #334155 1.5px border, bold #1E293B / #F8FAFC label) — Print kitchen ticket,
/// Report a problem, Cancel, Reject. 48px minimum touch target.
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    this.onPressed,
    this.type = ButtonType.primary,
    this.size = ButtonSize.large,
    this.icon,
    this.trailingIcon,
    this.subLabel,
    this.loading = false,
    this.expand = true,
    this.color,
  });

  final String label;
  final String? subLabel;
  final VoidCallback? onPressed;
  final ButtonType type;
  final ButtonSize size;
  final IconData? icon, trailingIcon;
  final bool loading, expand;

  /// Overrides the primary fill (auth screens use Action Red #DC2626).
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final disabled = onPressed == null && !loading;
    final (Color bg, Color fg, Color? border) = switch (type) {
      ButtonType.primary => (color ?? AppColors.primary, AppColors.onPrimary, null),
      ButtonType.secondary => (AppColors.bgCanvas, AppColors.textLink, AppColors.textLink),
      ButtonType.ghost => (AppColors.secondaryBtnBg, AppColors.secondaryBtnText, AppColors.secondaryBtnBorder),
      ButtonType.destructive => (AppColors.dangerBg, AppColors.danger, null),
      ButtonType.dark => (AppColors.bgInverse, Colors.white, null),
      ButtonType.success => (AppColors.success, Colors.white, null),
    };
    final h = size == ButtonSize.large ? 52.0 : 48.0;
    final textStyle = (size == ButtonSize.large ? AppText.button : AppText.label)
        .copyWith(color: disabled ? AppColors.textDisabled : fg);

    Widget child = loading
        ? SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.2, color: fg))
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[Icon(icon, size: 20, color: textStyle.color), const SizedBox(width: 8)],
              Flexible(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(tr(context, label), style: textStyle, maxLines: 1, overflow: TextOverflow.ellipsis),
                    if (subLabel != null)
                      Text(subLabel!, style: AppText.caption.copyWith(color: textStyle.color!.withValues(alpha: 0.85), fontSize: 12)),
                  ],
                ),
              ),
              if (trailingIcon != null) ...[const SizedBox(width: 6), Icon(trailingIcon, size: 18, color: textStyle.color)],
            ],
          );

    final btn = Material(
      color: disabled ? AppColors.actionDisabled : bg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.button),
        side: border == null || disabled ? BorderSide.none : BorderSide(color: border, width: type == ButtonType.ghost ? 1.5 : 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: loading ? null : onPressed,
        child: Container(
          height: subLabel != null ? h + 4 : h,
          padding: EdgeInsets.symmetric(horizontal: size == ButtonSize.large ? 20 : 14),
          alignment: Alignment.center,
          child: child,
        ),
      ),
    );
    // Dark mode: filled brand buttons keep brand red + white text (not inverted to pink).
    final out = type == ButtonType.primary && !disabled ? DarkExempt(child: btn) : btn;
    return expand ? SizedBox(width: double.infinity, child: out) : out;
  }
}

/// 48×48 (42 visual) round icon button used in headers (back, share, favourite, cart).
class CircleIconButton extends StatelessWidget {
  const CircleIconButton({super.key, required this.icon, this.onTap, this.badge, this.color, this.filled = true});
  final IconData icon;
  final VoidCallback? onTap;
  final int? badge;
  final Color? color;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    // 42px visual circle inside a 48×48 touch target.
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: SizedBox(width: 48, height: 48, child: Center(child: _circle())),
    );
  }

  Widget _circle() {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Material(
          color: filled ? AppColors.bgCanvas : Colors.transparent,
          shape: CircleBorder(side: filled ? BorderSide(color: AppColors.borderDefault) : BorderSide.none),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: SizedBox(width: 42, height: 42, child: Icon(icon, size: 22, color: color ?? AppColors.textPrimary)),
          ),
        ),
        if (badge != null && badge! > 0) Positioned(right: -3, top: -3, child: CountBadge(badge!)),
      ],
    );
  }
}

/// C/Badge · Type=Count.
class CountBadge extends StatelessWidget {
  const CountBadge(this.count, {super.key});
  final int count;

  @override
  Widget build(BuildContext context) => DarkExempt(child: Container(
        constraints: const BoxConstraints(minWidth: 20),
        height: 20,
        padding: const EdgeInsets.symmetric(horizontal: 5),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AppColors.primary,
          borderRadius: BorderRadius.circular(AppRadius.pill),
          border: Border.all(color: AppColors.bgCanvas, width: 2),
        ),
        child: Text(count > 99 ? '99+' : '$count',
            style: AppText.overline.copyWith(color: Colors.white, letterSpacing: 0, height: 1)),
      ));
}
