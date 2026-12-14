import 'package:flutter/material.dart';

import '../../core/i18n/tr.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/common.dart';
import '../../data/merchant_store.dart';
import '../../data/models.dart';
import 'add_product_screen.dart';
import 'product_sheets.dart';
import 'product_widgets.dart';

/// PM2 · Product details (+ PM5–PM8 sheets, PM2p/s/t/e result toasts).
class ProductDetailScreen extends StatefulWidget {
  const ProductDetailScreen({super.key, required this.productId});
  final String productId;

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  int _photo = 0;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: MerchantStore.instance,
        builder: (context, _) {
          final p = MerchantStore.instance.product(widget.productId);
          if (p == null) {
            return Scaffold(
              backgroundColor: AppColors.bgMuted,
              appBar: const MerchantBar('Product details'),
              body: const Center(child: EmptyState(icon: Icons.inventory_2_outlined, title: 'Product not found', body: 'It may have been deleted.')),
            );
          }
          return Scaffold(
            backgroundColor: AppColors.bgMuted,
            appBar: MerchantBar('Product details', actions: [
              _MoreButton(onTap: () => _more(p)),
            ]),
            body: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              children: [
                _gallery(p),
                const SizedBox(height: 12),
                _title(p),
                const SizedBox(height: 12),
                _quickTiles(p),
                const SizedBox(height: 14),
                GroupLabel(tr(context, 'PRICE')),
                const SizedBox(height: 8),
                _priceCard(p),
                const SizedBox(height: 14),
                GroupLabel(tr(context, 'STOCK')),
                const SizedBox(height: 8),
                _stockCard(p),
                const SizedBox(height: 14),
                GroupLabel(tr(context, 'THIS WEEK')),
                const SizedBox(height: 8),
                _performance(p),
                if (p.sizes.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  GroupLabel(tr(context, 'SIZES')),
                  const SizedBox(height: 8),
                  RowsCard(children: [
                    for (final s in p.sizes) KeyValueRow(s.name, money(s.price), translateLabel: false, bold: true),
                  ]),
                ],
                if (p.addOns.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  GroupLabel(tr(context, 'ADD-ONS')),
                  const SizedBox(height: 8),
                  RowsCard(children: [
                    for (final a in p.addOns)
                      KeyValueRow(a.name, a.price == 0 ? tr(context, 'Free') : '+${money(a.price)}',
                          translateLabel: false, labelColor: hiddenAddOns.contains(a) ? AppColors.textDisabled : null),
                  ]),
                ],
                const SizedBox(height: 14),
                GroupLabel(tr(context, 'DESCRIPTION')),
                const SizedBox(height: 8),
                AppCard(
                  radius: 16,
                  padding: const EdgeInsets.all(14),
                  child: SizedBox(
                    width: double.infinity,
                    child: p.description.isEmpty
                        ? T('No description yet', style: AppText.body.copyWith(color: AppColors.textDisabled))
                        : Text(p.description, style: AppText.body),
                  ),
                ),
                const SizedBox(height: 14),
                _actions(p),
              ],
            ),
            bottomNavigationBar: ProductBottomBar(
              child: AppButton(label: 'Edit product', onPressed: () => _edit(p)),
            ),
          );
        },
      );

  // ── Sections ────────────────────────────────────────────────────
  Widget _gallery(Product p) {
    // The product's real photos (cover first); fall back to the cover only.
    final photos = p.photos.isNotEmpty ? p.photos : [ProductImage(p.emoji, p.tint, productAsset(p))];
    final count = photos.length;
    if (_photo >= count) _photo = count - 1;
    return SizedBox(
      height: 210,
      child: Stack(children: [
        Positioned.fill(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: PageView.builder(
              key: ValueKey(Object.hashAll(photos.map((x) => '${x.emoji}${x.tint.toARGB32()}'))),
              itemCount: count,
              onPageChanged: (i) => setState(() => _photo = i),
              itemBuilder: (_, i) => ProductPhoto(
                emoji: photos[i].emoji,
                tint: photos[i].tint,
                asset: photos[i].asset,
                crop: photos[i].crop,
                turns: photos[i].turns,
                size: 210,
                width: double.infinity,
                radius: 0,
              ),
            ),
          ),
        ),
        Positioned(
          top: 12,
          right: 12,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(color: AppColors.bgInverse.withValues(alpha: 0.85), borderRadius: BorderRadius.circular(10)),
            child: Text('${_photo + 1} / $count', style: AppText.overline.copyWith(color: Colors.white, letterSpacing: 0)),
          ),
        ),
        Positioned(
          bottom: 10,
          left: 0,
          right: 0,
          child: Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
              decoration: BoxDecoration(color: AppColors.bgInverse.withValues(alpha: 0.75), borderRadius: BorderRadius.circular(8)),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                for (var i = 0; i < count; i++)
                  Container(
                    width: 6,
                    height: 6,
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    decoration: BoxDecoration(color: i == _photo ? Colors.white : Colors.white54, shape: BoxShape.circle),
                  ),
              ]),
            ),
          ),
        ),
      ]),
    );
  }

  Widget _title(Product p) {
    final (label, fg, bg) = statusStyle(p);
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(p.name, style: AppText.h2),
          const SizedBox(height: 4),
          Text(
            trn(context, '{cat} · SKU {sku} · Updated today 06:10', {'cat': catLabel(context, p.category), 'sku': productSku(p)}),
            style: AppText.caption.copyWith(fontWeight: FontWeight.w400),
          ),
        ]),
      ),
      const SizedBox(width: 10),
      InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () => showProductStatusSheet(context, p),
        child: Pill(label, fg: fg, bg: bg, radius: 10, dot: true),
      ),
    ]);
  }

  Widget _quickTiles(Product p) {
    final cost = productCost(p);
    final (status, statusFg, _) = statusStyle(p);
    final untracked = untrackedStock.contains(p.id);
    return IntrinsicHeight(
      child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _Tile(
          title: 'Price',
          value: money(p.price),
          sub: trn(context, '{pct}% margin', {'pct': marginPct(p.price, cost)}),
          onTap: () => showChangePriceSheet(context, p),
        ),
        const SizedBox(width: 8),
        _Tile(
          title: 'Stock',
          value: untracked ? '∞' : '${p.stock}',
          sub: trn(context, 'Alert at {n}', {'n': p.lowStockAt}),
          valueColor: p.soldOut ? AppColors.actionPrimary : (p.lowStock ? AppColors.warning : AppColors.textPrimary),
          onTap: () => showUpdateStockSheet(context, p),
        ),
        const SizedBox(width: 8),
        _Tile(
          title: 'Status',
          value: tr(context, status),
          valueColor: statusFg,
          small: true,
          sub: isAvailable(p) ? 'Customers see it' : 'Not orderable now',
          onTap: () => showProductStatusSheet(context, p),
        ),
      ]),
    );
  }

  Widget _priceCard(Product p) {
    final cost = productCost(p);
    final profit = p.price - cost;
    final promo = p.category == 'Pastries';
    return RowsCard(children: [
      KeyValueRow('Selling price', money(p.price), bold: true, onTap: () => showChangePriceSheet(context, p)),
      KeyValueRow('Compare-at price', p.oldPrice == null ? '—' : money(p.oldPrice!), valueColor: AppColors.textSecondary),
      KeyValueRow('Cost per item', money(cost)),
      Container(
        color: profit > 0 ? AppColors.successBg : AppColors.dangerBg,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(children: [
          Expanded(
            child: Text(trn(context, 'Profit per item {v}', {'v': money(profit)}),
                style: AppText.bodyStrong.copyWith(color: profit > 0 ? AppColors.success : AppColors.danger)),
          ),
          Text(trn(context, '{pct}% margin', {'pct': marginPct(p.price, cost)}),
              style: AppText.bodyStrong.copyWith(color: profit > 0 ? AppColors.success : AppColors.danger, fontWeight: FontWeight.w700)),
        ]),
      ),
      if (promo)
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
          child: Row(children: [
            Icon(Icons.card_giftcard_rounded, size: 16, color: AppColors.textLink),
            const SizedBox(width: 8),
            Expanded(
              child: Text(trn(context, '10% off pastries · 14:00–17:00 → {price}', {'price': money(p.price * 0.9)}),
                  style: AppText.caption.copyWith(color: AppColors.textLink)),
            ),
          ]),
        ),
    ]);
  }

  Widget _stockCard(Product p) {
    final perDay = p.soldToday > 0 ? p.soldToday + 4 : 3;
    final daysLeft = p.stock == 0 ? 0 : (p.stock / perDay).ceil();
    final fill = p.maxStock == 0 ? 0.0 : (p.stock / p.maxStock).clamp(0.0, 1.0).toDouble();
    final mark = p.maxStock == 0 ? 0.0 : (p.lowStockAt / p.maxStock).clamp(0.0, 1.0).toDouble();
    final barColor = p.soldOut ? AppColors.actionPrimary : (p.lowStock ? AppColors.warning : AppColors.success);
    return AppCard(
      radius: 16,
      padding: const EdgeInsets.all(14),
      onTap: () => showUpdateStockSheet(context, p),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text('${p.stock}', style: AppText.display.copyWith(fontSize: 28, height: 1.1)),
          const SizedBox(width: 6),
          Padding(padding: const EdgeInsets.only(bottom: 3), child: T('in stock', style: AppText.label.copyWith(color: AppColors.textSecondary, fontWeight: FontWeight.w400))),
          const Spacer(),
          Text(
            p.stock == 0 ? tr(context, 'Sold out') : trn(context, '~{n} day left', {'n': daysLeft}),
            style: AppText.caption.copyWith(color: daysLeft <= 1 ? AppColors.warning : AppColors.textSecondary, fontWeight: FontWeight.w600),
          ),
        ]),
        const SizedBox(height: 10),
        LayoutBuilder(
          builder: (_, c) => SizedBox(
            height: 8,
            child: Stack(children: [
              Container(decoration: BoxDecoration(color: AppColors.bgMuted, borderRadius: BorderRadius.circular(4))),
              Container(width: c.maxWidth * fill, decoration: BoxDecoration(color: barColor, borderRadius: BorderRadius.circular(4))),
              Positioned(left: c.maxWidth * mark, top: 0, bottom: 0, child: Container(width: 2, color: AppColors.warning)),
            ]),
          ),
        ),
        const SizedBox(height: 10),
        Text(trn(context, 'Sells ~{d} a day · low-stock alert at {n} · auto sold out at 0', {'d': perDay, 'n': p.lowStockAt}),
            style: AppText.caption.copyWith(fontWeight: FontWeight.w400)),
        const SizedBox(height: 10),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(color: AppColors.bgSubtle, borderRadius: BorderRadius.circular(10)),
          child: Row(children: [
            Icon(Icons.refresh_rounded, size: 14, color: AppColors.textBody),
            const SizedBox(width: 8),
            Expanded(child: T('Last restock today 06:10 · +40 by Hera', style: AppText.caption.copyWith(color: AppColors.textBody))),
          ]),
        ),
      ]),
    );
  }

  Widget _performance(Product p) {
    final sold = p.soldToday * 7 + 16;
    const bars = [0.55, 0.62, 0.69, 0.66, 0.83, 1.0, 0.55];
    const days = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    return AppCard(
      radius: 16,
      padding: const EdgeInsets.all(14),
      child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _stat('$sold', tr(context, 'sold')),
          const SizedBox(height: 8),
          _stat(money(sold * p.price), tr(context, 'sales')),
          const SizedBox(height: 8),
          _stat('4.9 ★', trn(context, '{n} ratings', {'n': 38})),
        ]),
        const SizedBox(width: 12),
        Expanded(
          child: SizedBox(
            height: 92,
            child: Row(crossAxisAlignment: CrossAxisAlignment.end, mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
              for (var i = 0; i < bars.length; i++)
                Column(mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.end, children: [
                  Container(
                    width: 16,
                    height: 66 * bars[i],
                    decoration: BoxDecoration(color: i == 2 ? AppColors.actionPrimary : AppColors.bgMuted, borderRadius: BorderRadius.circular(4)),
                  ),
                  const SizedBox(height: 2),
                  Text(days[i], style: AppText.caption.copyWith(fontSize: 11, height: 1.2, color: AppColors.textDisabled)),
                ]),
            ]),
          ),
        ),
      ]),
    );
  }

  Widget _stat(String value, String label) => Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Text(value, style: AppText.title),
        const SizedBox(width: 6),
        Padding(padding: const EdgeInsets.only(bottom: 1), child: Text(label, style: AppText.caption.copyWith(fontWeight: FontWeight.w400))),
      ]);

  Widget _actions(Product p) {
    final hidden = p.status == ProductStatus.hidden || p.draft;
    return RowsCard(children: [
      _ActionRow(icon: Icons.copy_rounded, label: 'Duplicate product', onTap: () => _duplicate(p)),
      _ActionRow(
        icon: hidden ? Icons.visibility_outlined : Icons.lock_outline_rounded,
        label: hidden ? 'Show on menu' : 'Hide from menu',
        onTap: () => _toggleHidden(p),
      ),
      _ActionRow(icon: Icons.cancel_outlined, label: 'Delete product', danger: true, onTap: () => _delete(p)),
    ]);
  }

  // ── Actions ─────────────────────────────────────────────────────
  Future<void> _edit(Product p) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => AddProductScreen(edit: p)));
  }

  /// Duplicate → open the copy (hidden draft, stock 0) so it can be edited
  /// right away; the toast offers Edit, and Back returns to the menu.
  void _duplicate(Product p) {
    final copy = duplicateProduct(context, p);
    final nav = Navigator.of(context);
    nav.pushReplacement(MaterialPageRoute(builder: (_) => ProductDetailScreen(productId: copy.id)));
    showToast(
      nav.context,
      trn(nav.context, 'Duplicated as “{name}” · hidden draft, stock 0', {'name': copy.name}),
      action: 'Edit',
      onAction: () => nav.push(MaterialPageRoute(builder: (_) => AddProductScreen(edit: copy))),
    );
  }

  void _toggleHidden(Product p) {
    final hidden = p.status == ProductStatus.hidden || p.draft;
    applyStatus(p, hidden ? 0 : 2);
    showToast(context, hidden ? 'Product is back on the menu' : 'Product hidden from menu');
  }

  Future<void> _delete(Product p) async {
    final r = await showDeleteProductSheet(context, p);
    if (!mounted || r == null) return;
    if (r == 'hide') {
      applyStatus(p, 2);
      showToast(context, 'Product hidden from menu');
      return;
    }
    deleteWithUndo(context, p);
    Navigator.pop(context);
  }

  Future<void> _more(Product p) async {
    final r = await showCardSheet<String>(
      context,
      builder: (ctx) => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SheetHeader(p.name, subtitle: catLabel(ctx, p.category)),
        const SizedBox(height: 12),
        RowsCard(children: [
          _ActionRow(icon: Icons.edit_outlined, label: 'Edit product', onTap: () => Navigator.pop(ctx, 'edit')),
          _ActionRow(icon: Icons.sell_outlined, label: 'Change price', onTap: () => Navigator.pop(ctx, 'price')),
          _ActionRow(icon: Icons.inventory_2_outlined, label: 'Update stock', onTap: () => Navigator.pop(ctx, 'stock')),
          _ActionRow(icon: Icons.toggle_on_outlined, label: 'Product status', onTap: () => Navigator.pop(ctx, 'status')),
          _ActionRow(icon: Icons.copy_rounded, label: 'Duplicate product', onTap: () => Navigator.pop(ctx, 'dup')),
          _ActionRow(icon: Icons.cancel_outlined, label: 'Delete product', danger: true, onTap: () => Navigator.pop(ctx, 'delete')),
        ]),
        const SizedBox(height: 6),
        SheetTextButton('Cancel', onTap: () => Navigator.pop(ctx)),
      ]),
    );
    if (!mounted) return;
    switch (r) {
      case 'edit':
        _edit(p);
      case 'price':
        showChangePriceSheet(context, p);
      case 'stock':
        showUpdateStockSheet(context, p);
      case 'status':
        showProductStatusSheet(context, p);
      case 'dup':
        _duplicate(p);
      case 'delete':
        _delete(p);
    }
  }
}

class _MoreButton extends StatelessWidget {
  const _MoreButton({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Tooltip(
        message: tr(context, 'More'),
        child: Material(
          color: AppColors.actionPrimarySubtle,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: onTap,
            child: SizedBox(width: 40, height: 40, child: Icon(Icons.more_horiz_rounded, size: 20, color: AppColors.textLink)),
          ),
        ),
      );
}

class _Tile extends StatelessWidget {
  const _Tile({required this.title, required this.value, required this.sub, required this.onTap, Color? valueColor, this.small = false}) : _valueColor = valueColor;
  final String title, value, sub;
  final VoidCallback onTap;
  final Color? _valueColor;
  Color get valueColor => _valueColor ?? AppColors.textPrimary;
  final bool small;

  @override
  Widget build(BuildContext context) => Expanded(
        child: AppCard(
          radius: 14,
          padding: const EdgeInsets.all(12),
          onTap: onTap,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: T(title, style: AppText.caption)),
              T('Edit', style: AppText.caption.copyWith(fontSize: 11, color: AppColors.textLink, fontWeight: FontWeight.w600)),
            ]),
            const SizedBox(height: 2),
            Text(value, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: (small ? AppText.title : AppText.h3.copyWith(fontSize: 20, fontWeight: FontWeight.w700)).copyWith(color: valueColor)),
            const SizedBox(height: 2),
            T(sub, style: AppText.caption.copyWith(fontSize: 11, fontWeight: FontWeight.w400), maxLines: 2),
          ]),
        ),
      );
}

class _ActionRow extends StatelessWidget {
  const _ActionRow({required this.icon, required this.label, required this.onTap, this.danger = false});
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final c = danger ? AppColors.actionPrimary : AppColors.textPrimary;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        child: Row(children: [
          Icon(icon, size: 18, color: danger ? AppColors.textLink : AppColors.textBody),
          const SizedBox(width: 12),
          Expanded(child: T(label, style: AppText.bodyStrong.copyWith(fontSize: 15, color: c))),
        ]),
      ),
    );
  }
}
