import 'package:flutter/material.dart';

import '../../core/i18n/tr.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/common.dart';
import '../../data/merchant_store.dart';
import '../../data/models.dart';
import 'promotions_state.dart';
import '../products/product_widgets.dart' show ProductThumb;

/// Shared building blocks for the Promotions area (MQ3 / MQ4 / MQ7).

IconData promoTypeIcon(PromoType t) => switch (t) {
      PromoType.percent => Icons.card_giftcard_outlined,
      PromoType.amount => Icons.account_balance_wallet_outlined,
      PromoType.freeDelivery => Icons.local_shipping_outlined,
      PromoType.buyXGetY => Icons.inventory_2_outlined,
    };

/// Icon tile colours: active red, scheduled blue, ended grey, app-created amber.
(Color, Color) promoTileColors(Promotion p) {
  if (p.status == PromoStatus.ended) return (AppColors.textSecondary, AppColors.bgSubtle);
  if (p.userCreated) return (AppColors.warning, AppColors.warningBg);
  if (p.status == PromoStatus.scheduled) return (AppColors.info, AppColors.infoBg);
  return (AppColors.actionPrimary, AppColors.actionPrimarySubtle);
}

/// Status pill (ACTIVE / SCHEDULED / PAUSED / ENDED / NEW).
Widget promoStatusPill(Promotion p, {bool showNew = false}) {
  if (showNew && p.isNew) return Pill('New', fg: Colors.white, bg: AppColors.actionPrimary, uppercase: true);
  return switch (p.status) {
    PromoStatus.active => Pill.success('Active', uppercase: true),
    PromoStatus.scheduled => Pill('Scheduled', fg: AppColors.info, bg: AppColors.infoBg, uppercase: true),
    PromoStatus.paused => Pill.warning('Paused', uppercase: true),
    PromoStatus.ended => Pill('Ended', fg: AppColors.textSecondary, bg: AppColors.bgMuted, uppercase: true),
  };
}

/// "ACTIVE · 1" section label.
class PromoSectionLabel extends StatelessWidget {
  const PromoSectionLabel(this.text, {super.key, this.count});
  final String text;
  final int? count;

  @override
  Widget build(BuildContext context) {
    final t = tr(context, text).toUpperCase();
    return Padding(
      padding: const EdgeInsets.only(left: 2),
      child: Text(count == null ? t : '$t · $count',
          style: AppText.overline.copyWith(color: AppColors.textDisabled, letterSpacing: 1.2)),
    );
  }
}

/// Promo card header row + optional stats (MQ3 cards, MQ7 header card).
class PromoCard extends StatelessWidget {
  const PromoCard({super.key, required this.promo, this.onTap, this.showNew = false, this.showStats = true});
  final Promotion promo;
  final VoidCallback? onTap;
  final bool showNew, showStats;

  @override
  Widget build(BuildContext context) {
    final p = promo;
    final (fg, bg) = promoTileColors(p);
    final stats = showStats && p.chart.isNotEmpty;
    final highlight = showNew && p.isNew;
    return AppCard(
      onTap: onTap,
      radius: 16,
      borderColor: highlight ? AppColors.warning : AppColors.borderDefault,
      borderWidth: highlight ? 1.5 : 1,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          IconTile(p.icon ?? promoTypeIcon(p.type), fg: fg, bg: bg, size: 40, iconSize: 20, radius: 12),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(p.name, style: AppText.bodyStrong.copyWith(fontSize: 15)),
              const SizedBox(height: 2),
              Text(cardSubtitle(context, p), style: AppText.caption.copyWith(fontWeight: FontWeight.w400)),
              if (p.userCreated && p.limit > 0 && p.status != PromoStatus.ended)
                Text(limitPerCustomer(context, p.limit),
                    style: AppText.caption.copyWith(color: AppColors.textBody, fontWeight: FontWeight.w600)),
            ]),
          ),
          const SizedBox(width: 8),
          promoStatusPill(p, showNew: showNew),
        ]),
        if (stats) ...[
          const SizedBox(height: 10),
          PromoStats(promo: p),
        ],
      ]),
    );
  }
}

/// Orders · Sales · Discount tiles.
class PromoStats extends StatelessWidget {
  const PromoStats({super.key, required this.promo});
  final Promotion promo;

  @override
  Widget build(BuildContext context) {
    final p = promo;
    final third = switch (p.type) {
      PromoType.buyXGetY => 'Given free',
      PromoType.freeDelivery => 'Delivery covered',
      _ => 'Discount',
    };
    Widget tile(String v, String l) => Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(color: AppColors.bgSubtle, borderRadius: BorderRadius.circular(10)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(v, style: AppText.bodyStrong.copyWith(fontWeight: FontWeight.w700), maxLines: 1),
              const SizedBox(height: 2),
              Text(tr(context, l), style: AppText.caption.copyWith(fontSize: 11, fontWeight: FontWeight.w400), maxLines: 1, overflow: TextOverflow.ellipsis),
            ]),
          ),
        );
    return Row(children: [
      tile('${p.orders}', 'Orders'),
      const SizedBox(width: 8),
      tile(money(p.sales), 'Sales'),
      const SizedBox(width: 8),
      tile(money(p.discount), third),
    ]);
  }
}

/// Bar chart card ("38 orders this week   +22% vs last week").
class PromoChartCard extends StatelessWidget {
  const PromoChartCard({super.key, required this.title, required this.values, required this.labels, this.trend});
  final String title;
  final List<int> values;
  final List<String> labels;
  final String? trend;

  @override
  Widget build(BuildContext context) {
    final maxV = values.fold<int>(1, (a, b) => b > a ? b : a);
    return AppCard(
      radius: 16,
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(child: Text(title, style: AppText.bodyStrong.copyWith(fontSize: 15, fontWeight: FontWeight.w700))),
          if (trend != null)
            Text(tr(context, trend!), style: AppText.caption.copyWith(color: AppColors.success, fontWeight: FontWeight.w600)),
        ]),
        const SizedBox(height: 10),
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          for (var i = 0; i < values.length; i++)
            Expanded(
              child: Column(children: [
                SizedBox(
                  height: 84,
                  child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                    if (values[i] > 0)
                      Text('${values[i]}', style: AppText.caption.copyWith(fontSize: 11, fontWeight: FontWeight.w600)),
                    Container(
                      width: 24,
                      height: values[i] > 0 ? (values[i] / maxV) * 64 : 4,
                      decoration: BoxDecoration(
                        color: values[i] > 0 ? AppColors.actionPrimary : AppColors.bgMuted,
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                  ]),
                ),
                const SizedBox(height: 6),
                Text(i < labels.length ? tr(context, labels[i]) : '',
                    style: AppText.caption.copyWith(
                        fontSize: 11, color: values[i] > 0 ? AppColors.textSecondary : AppColors.textDisabled)),
              ]),
            ),
        ]),
      ]),
    );
  }
}

/// Tinted note with a leading icon. [text] is already translated.
class PromoNote extends StatelessWidget {
  const PromoNote({super.key, required this.text, required this.icon, required this.fg, required this.bg});
  final String text;
  final IconData icon;
  final Color fg, bg;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12)),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(padding: const EdgeInsets.only(top: 1), child: Icon(icon, size: 16, color: fg)),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: AppText.caption.copyWith(color: AppColors.textBody, fontWeight: FontWeight.w400, height: 17 / 12))),
        ]),
      );
}

/// Label / value rows card (DETAILS). Labels are translated, values are not.
class PromoDetailsCard extends StatelessWidget {
  const PromoDetailsCard({super.key, required this.rows});
  final List<(String, String)> rows;

  @override
  Widget build(BuildContext context) => AppCard(
        radius: 16,
        padding: EdgeInsets.zero,
        child: Column(children: [
          for (var i = 0; i < rows.length; i++)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                border: i == rows.length - 1 ? null : Border(bottom: BorderSide(color: AppColors.borderDefault)),
              ),
              child: Row(children: [
                Text(tr(context, rows[i].$1), style: AppText.label.copyWith(color: AppColors.textSecondary, fontWeight: FontWeight.w400)),
                const SizedBox(width: 12),
                Expanded(child: Text(rows[i].$2, style: AppText.label, textAlign: TextAlign.right)),
              ]),
            ),
        ]),
      );
}

/// Red text-only button, 54 high ("Edit promotion", "End promotion now").
class PromoLinkButton extends StatelessWidget {
  const PromoLinkButton(this.label, {super.key, required this.onTap, this.height = 54});
  final String label;
  final VoidCallback onTap;
  final double height;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: double.infinity,
        height: height,
        child: TextButton(
          onPressed: onTap,
          style: TextButton.styleFrom(
            foregroundColor: AppColors.actionPrimary,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
          child: Text(tr(context, label), style: AppText.button.copyWith(color: AppColors.textLink)),
        ),
      );
}

/// Outline chip with red selected state (Applies to, presets, times, filters).
class PromoChip extends StatelessWidget {
  const PromoChip(this.label, {super.key, required this.selected, required this.onTap, this.translate = true, this.small = false});
  final String label;
  final bool selected, translate, small;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: selected ? AppColors.actionPrimarySubtle : AppColors.bgCanvas,
        shape: StadiumBorder(side: BorderSide(color: selected ? AppColors.textLink : AppColors.borderDefault)),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: small ? 12 : 14, vertical: small ? 7 : 8),
            child: Text(translate ? tr(context, label) : label,
                style: AppText.label.copyWith(
                    fontSize: small ? 12 : 13, color: selected ? AppColors.actionPrimary : AppColors.textPrimary)),
          ),
        ),
      );
}

/// 44×44 product thumbnail: photo, or emoji on its tint.
class PromoThumb extends StatelessWidget {
  const PromoThumb(this.product, {super.key, this.size = 44});
  final Product product;
  final double size;

  /// Cover photo = first uploaded photo, else the product's own asset.
  bool get _hasPhoto => (product.photos.isEmpty ? product.asset : product.photos.first.asset) != null;

  @override
  Widget build(BuildContext context) {
    // Real photo: rounded 10, BoxFit.cover (keeps the saved crop / rotation).
    if (_hasPhoto) return ProductThumb(product, size: size, radius: 10);
    // No photo uploaded: soft terracotta tile (12 % Light / 16 % Dark) + icon.
    final fg = AppColors.dark ? const Color(0xFFFF8A65) : AppColors.actionPrimary;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Color.alphaBlend(fg.withValues(alpha: AppColors.dark ? 0.16 : 0.12), AppColors.bgCanvas),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(Icons.image_outlined, size: size * 0.42, color: fg),
    );
  }
}

/// Sheet title with the icon tile on the left (Figma "· Card" sheets).
class PromoSheetTitle extends StatelessWidget {
  const PromoSheetTitle({super.key, required this.title, required this.icon, this.subtitle, this.translateTitle = true});
  final String title;
  final String? subtitle;
  final IconData icon;
  final bool translateTitle;

  @override
  Widget build(BuildContext context) => Row(children: [
        IconTile(icon, size: 44, iconSize: 22, radius: 13),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(translateTitle ? tr(context, title) : title, style: AppText.h3),
            if (subtitle != null) ...[
              const SizedBox(height: 3),
              Text(tr(context, subtitle!), style: AppText.label.copyWith(color: AppColors.textSecondary, fontWeight: FontWeight.w400)),
            ],
          ]),
        ),
      ]);
}
