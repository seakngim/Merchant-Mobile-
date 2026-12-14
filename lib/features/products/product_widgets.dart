import 'package:flutter/material.dart';

import '../../core/i18n/tr.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/theme/dark_mode.dart';
import '../../core/widgets/common.dart';
import '../../data/merchant_store.dart';
import '../../data/models.dart';
import '../../core/utils/memory_photos.dart';

/// Shared bits for the Products / Menu / Stock area (Figma MN1, PM1–PM8, MQ1–MQ6).

MerchantStore get menuStore => MerchantStore.instance;

// ── Extra mock data the models don't carry ───────────────────────
/// Cost per item (PM2 "Cost per item"). Defaults to ~31% of the price.
final Map<String, double> productCosts = {'p1': 1.10, 'p2': 0.95, 'p3': 1.20, 'p12': 0.80};

double productCost(Product p) => productCosts[p.id] ?? double.parse((p.price * 0.31).toStringAsFixed(2));

/// Products set to "Scheduled" (stored as hidden in the model).
final Set<String> scheduledProducts = {};

/// Products that don't track stock ("Made to order" / "Always available").
final Set<String> untrackedStock = {};

/// Add-ons switched off on MQ6 (kept, but hidden from customers).
final Set<ProductAddOn> hiddenAddOns = Set.identity();

/// Optional bundled photo for a product. Figma photo assets could not be
/// downloaded in this build, so this returns [Product.asset] only and the UI
/// falls back to the emoji on its tint.
String? productAsset(Product p) => p.asset;

/// "HC-P-001"
String productSku(Product p) {
  final n = int.tryParse(p.id.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
  final c = p.category.isEmpty ? 'X' : p.category[0].toUpperCase();
  return 'HC-$c-${(n % 1000).toString().padLeft(3, '0')}';
}

int marginPct(double price, double cost) => price <= 0 ? 0 : (((price - cost) / price) * 100).round();

// ── Product state helpers ─────────────────────────────────────────
enum ProductFilter { all, active, low, soldOut, hidden }

bool isHiddenLike(Product p) => p.status == ProductStatus.hidden || p.draft;

bool matchesFilter(Product p, ProductFilter f) => switch (f) {
      ProductFilter.all => true,
      ProductFilter.active => p.status == ProductStatus.active && !p.draft && !p.soldOut && !p.lowStock,
      ProductFilter.low => p.lowStock && !p.draft,
      ProductFilter.soldOut => p.soldOut && p.status != ProductStatus.hidden && !p.draft,
      ProductFilter.hidden => isHiddenLike(p),
    };

/// Turn a product on/off in the menu (MN1 / MQ2 switches).
/// Off = "Sold out today"; on = back on sale (restocks if it was at 0).
void setAvailable(Product p, bool on) {
  if (on) {
    p.status = ProductStatus.active;
    p.draft = false;
    scheduledProducts.remove(p.id);
    if (p.stock == 0) p.stock = p.maxStock;
  } else {
    p.status = ProductStatus.soldOut;
  }
  menuStore.touch();
}

bool isAvailable(Product p) => p.status == ProductStatus.active && !p.draft && !p.soldOut;

/// Status label + colours used by pills (PM1 / PM2).
(String, Color, Color) statusStyle(Product p) {
  if (p.draft) return ('Draft', AppColors.violet, AppColors.violetBg);
  if (scheduledProducts.contains(p.id)) return ('Scheduled', AppColors.infoText, AppColors.infoBg);
  if (p.status == ProductStatus.hidden) return ('Hidden', AppColors.textSecondary, AppColors.bgMuted);
  if (p.soldOut) return ('Sold out', AppColors.actionPrimary, AppColors.actionPrimarySubtle);
  if (p.lowStock) return ('Low stock', AppColors.warning, AppColors.warningBg);
  return ('Active', AppColors.success, AppColors.successBg);
}

/// Second line under a product name: "27 in stock", "Low · 3 left", "Sold out today".
(String, Color) stockLine(BuildContext context, Product p) {
  if (p.draft) return (tr(context, 'Draft · not on the menu'), AppColors.textSecondary);
  if (scheduledProducts.contains(p.id)) return (tr(context, 'Scheduled'), AppColors.infoText);
  if (p.status == ProductStatus.hidden) return (tr(context, 'Hidden from menu'), AppColors.textSecondary);
  if (p.soldOut) return (tr(context, 'Sold out today'), AppColors.actionPrimary);
  if (untrackedStock.contains(p.id)) return (tr(context, 'Always available'), AppColors.textSecondary);
  if (p.lowStock) return (trn(context, 'Low · {n} left', {'n': p.stock}), AppColors.warning);
  return (trn(context, '{n} in stock', {'n': p.stock}), AppColors.textSecondary);
}

/// Delete with an Undo toast (PM1d). Call BEFORE popping the detail screen.
void deleteWithUndo(BuildContext context, Product p) {
  final idx = menuStore.products.indexOf(p);
  menuStore.deleteProduct(p.id);
  showToast(context, trn(context, '{name} deleted', {'name': p.name}), action: 'Undo', onAction: () {
    if (menuStore.product(p.id) != null) return;
    menuStore.products.insert(idx < 0 ? 0 : (idx > menuStore.products.length ? menuStore.products.length : idx), p);
    menuStore.touch();
  });
}

/// Copy of [p] with a new id (PM2 "Duplicate product"): same details,
/// photos, sizes and add-ons, saved as a hidden draft. Stock starts at 0 —
/// the copy is a new item, it doesn't share the original's inventory.
/// Names stay unique: "Latte (copy)", "Latte (copy 2)"…
Product duplicateProduct(BuildContext context, Product p) {
  // Copy of a copy → based on the original name (works in every language).
  var base = p.name;
  for (final t in [tr(context, '{name} (copy)'), tr(context, '{name} (copy {n})')]) {
    final re = RegExp('^${RegExp.escape(t).replaceAll(RegExp.escape('{name}'), '(.+?)').replaceAll(RegExp.escape('{n}'), r'\d+')}\$');
    final m = re.firstMatch(p.name);
    if (m != null) {
      base = m.group(1)!;
      break;
    }
  }
  final names = {for (final x in menuStore.products) x.name};
  var name = trn(context, '{name} (copy)', {'name': base});
  for (var n = 2; names.contains(name); n++) {
    name = trn(context, '{name} (copy {n})', {'name': base, 'n': n});
  }
  final copy = Product(
    id: 'p${DateTime.now().millisecondsSinceEpoch}',
    name: name,
    category: p.category,
    price: p.price,
    stock: 0,
    maxStock: p.maxStock,
    status: ProductStatus.hidden,
    emoji: p.emoji,
    tint: p.tint,
    asset: p.asset,
    description: p.description,
    oldPrice: p.oldPrice,
    lowStockAt: p.lowStockAt,
    sizes: [for (final s in p.sizes) ProductSize(s.name, s.price)],
    addOns: [for (final a in p.addOns) ProductAddOn(a.name, a.price)],
    photos: List.of(p.photos),
    draft: true,
  );
  final idx = menuStore.products.indexOf(p);
  menuStore.products.insert(idx < 0 ? 0 : idx + 1, copy);
  menuStore.touch();
  return copy;
}

// ── Widgets ───────────────────────────────────────────────────────
/// Product photo tile: bundled image if any, otherwise emoji on its tint.
class ProductThumb extends StatelessWidget {
  const ProductThumb(this.product, {super.key, this.size = 56, this.radius, this.dim = false});
  final Product product;
  final double size;
  final double? radius;

  /// Greyed out (sold out / hidden rows in MN1).
  final bool dim;

  @override
  Widget build(BuildContext context) {
    // Cover = first saved photo (keeps its crop/rotation), else the product's emoji.
    final cover = product.photos.isEmpty ? null : product.photos.first;
    return ProductPhoto(
        emoji: cover?.emoji ?? product.emoji,
        tint: cover?.tint ?? product.tint,
        asset: cover == null ? productAsset(product) : cover.asset,
        crop: cover?.crop,
        turns: cover?.turns ?? 0,
        size: size,
        radius: radius,
        dim: dim,
      );
  }
}

/// Raw photo tile (also used for photos on the add-product form).
class ProductPhoto extends StatelessWidget {
  const ProductPhoto({super.key, required this.emoji, required this.tint, this.asset, this.size = 56, this.radius, this.dim = false, this.width, this.crop, this.turns = 0});
  final String emoji;
  final Color tint;
  final String? asset;
  final double size;
  final double? radius, width;
  final bool dim;

  /// Cropped area (fractions 0–1 of the full photo) from the crop step.
  final Rect? crop;
  final int turns;

  @override
  Widget build(BuildContext context) {
    // width: double.infinity (gallery) → measure the real width first.
    if (width != null && !width!.isFinite) {
      return LayoutBuilder(builder: (context, box) => _build(box.maxWidth.isFinite ? box.maxWidth : size));
    }
    return _build(width ?? size);
  }

  Widget _build(double w) {
    final r = radius ?? size * 0.22;
    final c = crop;
    Widget tile;
    if (c == null || c.width <= 0 || c.height <= 0) {
      tile = _full(w, size);
    } else {
      // Draw the whole photo bigger and shift it so only the crop shows.
      final fullW = w / c.width, fullH = size / c.height;
      tile = SizedBox(
        width: w,
        height: size,
        child: ClipRect(
          child: OverflowBox(
            alignment: Alignment.topLeft,
            minWidth: fullW,
            maxWidth: fullW,
            minHeight: fullH,
            maxHeight: fullH,
            child: Transform.translate(offset: Offset(-c.left * fullW, -c.top * fullH), child: _full(fullW, fullH)),
          ),
        ),
      );
    }
    return Opacity(
      opacity: dim ? 0.5 : 1,
      child: DarkExempt(child: ClipRRect(borderRadius: BorderRadius.circular(r), child: tile)),
    );
  }

  /// The whole photo at [w]×[h].
  Widget _full(double w, double h) {
    final short = w < h ? w : h;
    Widget emojiText = Text(emoji, style: TextStyle(fontSize: short * 0.5, height: 1));
    if (turns % 4 != 0) emojiText = RotatedBox(quarterTurns: turns % 4, child: emojiText);
    final child = asset != null
        ? assetOrMemoryImage(asset!, width: w, height: h, errorBuilder: (_, _, _) => emojiText)
        : emojiText;
    return Container(width: w, height: h, color: tint, alignment: Alignment.center, child: child);
  }
}

/// Small rounded status pill (radius 8, PM1 rows).
class ProductStatusPill extends StatelessWidget {
  const ProductStatusPill(this.product, {super.key, this.dot = false});
  final Product product;
  final bool dot;

  @override
  Widget build(BuildContext context) {
    final (label, fg, bg) = statusStyle(product);
    return Pill(label, fg: fg, bg: bg, radius: 8, dot: dot);
  }
}

/// Grey overline section label ("PRICE", "PASTRIES · 4").
class GroupLabel extends StatelessWidget {
  const GroupLabel(this.text, {super.key, this.action, this.onAction, Color? color}) : _color = color;
  final String text;
  final String? action;
  final VoidCallback? onAction;
  final Color? _color;
  Color get color => _color ?? AppColors.textSecondary;

  @override
  Widget build(BuildContext context) => Row(children: [
        Expanded(child: Text(text, style: AppText.overline.copyWith(color: color, letterSpacing: 0.6))),
        if (action != null)
          InkWell(
            onTap: onAction,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Text(tr(context, action!), style: AppText.caption.copyWith(color: AppColors.textLink, fontWeight: FontWeight.w600)),
            ),
          ),
      ]);
}

/// White card holding rows separated by hairlines (radius 16).
class RowsCard extends StatelessWidget {
  const RowsCard({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(
          color: AppColors.bgCanvas,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.borderDefault),
        ),
        clipBehavior: Clip.antiAlias,
        child: Material(
          type: MaterialType.transparency,
          child: Column(children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0) Divider(height: 1, color: AppColors.borderDefault),
              children[i],
            ],
          ]),
        ),
      );
}

/// Label / value row inside a [RowsCard] (PM2 price rows, add-on rows).
class KeyValueRow extends StatelessWidget {
  const KeyValueRow(this.label, this.value, {super.key, Color? valueColor, this.bold = false, this.bg, this.labelColor, this.onTap, this.translateLabel = true}) : _valueColor = valueColor;
  final String label, value;
  final Color? _valueColor;
  Color get valueColor => _valueColor ?? AppColors.textPrimary;
  final Color? bg, labelColor;
  final bool bold, translateLabel;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: bg ?? Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(children: [
              Expanded(
                child: Text(translateLabel ? tr(context, label) : label,
                    style: AppText.body.copyWith(color: labelColor ?? AppColors.textBody, fontWeight: bg != null ? FontWeight.w600 : null)),
              ),
              const SizedBox(width: 10),
              Text(value, style: AppText.body.copyWith(color: valueColor, fontWeight: bold ? FontWeight.w700 : FontWeight.w600)),
            ]),
          ),
        ),
      );
}

/// Green 48×28 switch (Figma Switch component).
class AppSwitch extends StatelessWidget {
  const AppSwitch({super.key, required this.value, required this.onChanged});
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) => Semantics(
        toggled: value,
        child: GestureDetector(
          onTap: onChanged == null ? null : () => onChanged!(!value),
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
              decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle,
                  boxShadow: [BoxShadow(color: Color(0x26000000), blurRadius: 3, offset: Offset(0, 1))]),
            ),
          ),
        ),
      );
}

/// Grey pill stepper: [−] 20 [+] (PM3 stock rows, MQ2, MQ6 rules).
class QtyStepper extends StatelessWidget {
  const QtyStepper({super.key, required this.value, required this.onChanged, this.min = 0, this.max = 999, this.redPlus = false});
  final int value, min, max;
  final ValueChanged<int> onChanged;
  final bool redPlus;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(color: AppColors.bgMuted, borderRadius: BorderRadius.circular(10)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          _btn(Icons.remove_rounded, value > min ? () => onChanged(value - 1) : null, AppColors.textPrimary, 'Decrease'),
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 36),
            child: Text('$value', textAlign: TextAlign.center, style: AppText.bodyStrong.copyWith(fontSize: 15, fontWeight: FontWeight.w700)),
          ),
          _btn(Icons.add_rounded, value < max ? () => onChanged(value + 1) : null, redPlus ? AppColors.actionPrimary : AppColors.textPrimary, 'Increase'),
        ]),
      );

  Widget _btn(IconData icon, VoidCallback? onTap, Color color, String tip) => Builder(
        builder: (context) => Tooltip(
          message: tr(context, tip),
          child: Material(
            color: AppColors.bgCanvas,
            borderRadius: BorderRadius.circular(8),
            child: InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: onTap,
              child: SizedBox(width: 32, height: 28, child: Icon(icon, size: 18, color: onTap == null ? AppColors.textDisabled : color)),
            ),
          ),
        ),
      );
}

/// Pill-shaped choice chip (category / reason / suggestion chips).
class ChoiceChipX extends StatelessWidget {
  const ChoiceChipX(this.label, {super.key, required this.selected, required this.onTap, this.accent = false, this.translate = true});
  final String label;
  final bool selected, translate;

  /// Red text, unselected ("+ New").
  final bool accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: selected ? AppColors.actionPrimarySubtle : AppColors.bgCanvas,
        shape: StadiumBorder(side: BorderSide(color: selected ? AppColors.textLink : AppColors.borderDefault)),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            child: Text(translate ? tr(context, label) : label,
                style: AppText.label.copyWith(color: selected || accent ? AppColors.textLink : AppColors.textBody)),
          ),
        ),
      );
}

/// Blue (or amber) tip box with an icon.
class TipBox extends StatelessWidget {
  const TipBox(this.text, {super.key, this.icon = Icons.info_outline_rounded, this.warning = false, this.translate = true});
  final String text;
  final IconData icon;
  final bool warning, translate;

  @override
  Widget build(BuildContext context) {
    final fg = warning ? AppColors.warning : AppColors.info;
    final bg = warning ? AppColors.warningBg : AppColors.infoBg;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(14)),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, size: 16, color: fg),
        const SizedBox(width: 10),
        Expanded(child: Text(translate ? tr(context, text) : text, style: AppText.caption.copyWith(color: AppColors.textBody, fontWeight: FontWeight.w400))),
      ]),
    );
  }
}

/// Text-only button used as "Cancel" / "Keep editing" under sheet CTAs.
class SheetTextButton extends StatelessWidget {
  const SheetTextButton(this.label, {super.key, required this.onTap, Color? color}) : _color = color;
  final String label;
  final VoidCallback onTap;
  final Color? _color;
  Color get color => _color ?? AppColors.actionPrimary;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: double.infinity,
        height: 48,
        child: TextButton(
          onPressed: onTap,
          child: Text(tr(context, label), style: AppText.button.copyWith(color: color)),
        ),
      );
}

/// Search box (bg/subtle, radius 12) used on MN1 / PM1 / MQ2.
class SearchBox extends StatelessWidget {
  const SearchBox({super.key, required this.controller, required this.hint, required this.onChanged, this.white = false});
  final TextEditingController controller;
  final String hint; // already translated
  final ValueChanged<String> onChanged;
  final bool white;

  @override
  Widget build(BuildContext context) => TextField(
        controller: controller,
        onChanged: onChanged,
        textInputAction: TextInputAction.search,
        style: AppText.bodyLarge.copyWith(color: AppColors.textPrimary),
        decoration: InputDecoration(
          hintText: hint,
          fillColor: white ? AppColors.bgCanvas : AppColors.bgSubtle,
          prefixIcon: Icon(Icons.search_rounded, size: 20, color: AppColors.textSecondary),
          suffixIcon: controller.text.isEmpty
              ? null
              : IconButton(
                  tooltip: tr(context, 'Clear'),
                  icon: Icon(Icons.close_rounded, size: 18, color: AppColors.textSecondary),
                  onPressed: () {
                    controller.clear();
                    onChanged('');
                  },
                ),
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        ),
      );
}

/// Translated category name ("Pastries" → "នំកុម្មង់"…).
String catLabel(BuildContext context, String category) => tr(context, category);

/// White bottom bar with a top hairline holding the main CTA (PM1 / PM2 / PM3).
class ProductBottomBar extends StatelessWidget {
  const ProductBottomBar({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(color: AppColors.bgCanvas, border: Border(top: BorderSide(color: AppColors.borderDefault))),
        child: SafeArea(top: false, child: Padding(padding: const EdgeInsets.fromLTRB(16, 12, 16, 12), child: child)),
      );
}

/// Dashed rounded outline (Add photo tile, "+ Add size", "+ Add add-on").
class DashedBox extends StatelessWidget {
  const DashedBox({super.key, required this.child, Color? color, Color? fill, this.radius = 14, this.onTap}) : _color = color, _fill = fill;
  final Widget child;
  final Color? _fill;
  Color get fill => _fill ?? AppColors.bgCanvas;
  final Color? _color;
  Color get color => _color ?? AppColors.textDisabled;
  final double radius;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: fill,
        borderRadius: BorderRadius.circular(radius),
        child: InkWell(
          borderRadius: BorderRadius.circular(radius),
          onTap: onTap,
          child: CustomPaint(painter: _DashPainter(color, radius), child: child),
        ),
      );
}

class _DashPainter extends CustomPainter {
  _DashPainter(this.color, this.radius);
  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final path = Path()..addRRect(RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius)).deflate(0.75));
    for (final m in path.computeMetrics()) {
      var d = 0.0;
      while (d < m.length) {
        canvas.drawPath(m.extractPath(d, d + 6), paint);
        d += 10;
      }
    }
  }

  @override
  bool shouldRepaint(_DashPainter old) => old.color != color || old.radius != radius;
}

/// Emoji used for a new photo in a category (mock camera / gallery).
String categoryEmoji(String? category) => switch (category) {
      'Pastries' => '🥐',
      'Cakes' => '🍰',
      'Celebration cakes' => '🎂',
      'Sweets' => '🍬',
      'Drinks' => '🧋',
      'Bread' => '🥖',
      'Coffee' => '☕',
      'Cold drinks' => '🥤',
      _ => '🍽️',
    };

const photoTints = [Color(0xFFFDE7C7), Color(0xFFF1DFC9), Color(0xFFFBE0E0), Color(0xFFE0F2FE), Color(0xFFE3F2DA), Color(0xFFFCE7F3)];
