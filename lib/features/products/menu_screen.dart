import 'package:flutter/material.dart';

import '../../core/i18n/tr.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/skeleton.dart';
import '../../data/merchant_store.dart';
import '../../data/models.dart';
import 'add_product_screen.dart';
import 'product_detail_screen.dart';
import 'product_widgets.dart';
import 'products_screen.dart';
import 'stock_screen.dart';
import '../shell/merchant_shell.dart';

/// MN1 · Menu tab (+ MN1 "changes saved" / MN1d "draft saved" toasts, which
/// the add/edit screen shows when it pops back here).
class MenuScreen extends StatefulWidget {
  const MenuScreen({super.key});

  @override
  State<MenuScreen> createState() => _MenuScreenState();
}

class _MenuScreenState extends State<MenuScreen> {
  final _search = TextEditingController();
  String _q = '';
  int _cat = 0; // 0 = All
  String? _reordering;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _open(Widget screen) => Navigator.push(context, MaterialPageRoute(builder: (_) => screen));

  void _toggle(Product p, bool on) {
    setAvailable(p, on);
    showToast(
      context,
      on ? trn(context, '{name} is back on the menu', {'name': p.name}) : trn(context, '{name} marked sold out today', {'name': p.name}),
      icon: on ? Icons.check_circle : Icons.remove_circle_outline_rounded,
      action: 'Undo',
      onAction: () => setAvailable(p, !on),
    );
  }

  void _reorder(String cat, int a, int b) {
    final products = MerchantStore.instance.products;
    final items = products.where((p) => p.category == cat).toList();
    items.insert(b, items.removeAt(a));
    final slots = [for (var i = 0; i < products.length; i++) if (products[i].category == cat) i];
    for (var k = 0; k < slots.length; k++) {
      products[slots[k]] = items[k];
    }
    MerchantStore.instance.touch();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: MerchantStore.instance,
        builder: (context, _) {
          final store = MerchantStore.instance;
          final all = store.products;
          final cats = store.categories;
          if (_cat > cats.length) _cat = 0;
          final q = _q.trim().toLowerCase();
          final visible = all
              .where((p) => _cat == 0 || p.category == cats[_cat - 1])
              .where((p) => q.isEmpty || p.name.toLowerCase().contains(q))
              .toList();
          final soldOut = all.where((p) => matchesFilter(p, ProductFilter.soldOut)).length;
          final low = all.where((p) => matchesFilter(p, ProductFilter.low)).length;

          return Scaffold(
            backgroundColor: AppColors.bgMuted,
            appBar: MerchantBar('Menu', onBack: () => MerchantShell.backToHome(context), actions: [
              SquareButton(icon: Icons.inventory_2_outlined, tooltip: 'Stock', onTap: () => _open(const StockScreen())),
              const SizedBox(width: 8),
              SquareButton(icon: Icons.view_list_rounded, tooltip: 'Products', onTap: () => _open(const ProductsScreen())),
              const SizedBox(width: 8),
              SquareButton(icon: Icons.add_rounded, filled: true, tooltip: 'Add product', onTap: () => _open(const AddProductScreen())),
            ]),
            body: LoadingGate(
              id: 'menu',
              skeleton: const MenuSkeleton(),
              child: Stack(children: [
              ListView(
                // Bottom: just clears the floating tab bar (no floating CTA any more).
                padding: EdgeInsets.only(top: 16, bottom: MerchantTabBar.clearance(context)),
                keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: SearchBox(
                      controller: _search,
                      hint: trn(context, 'Search {n} items', {'n': all.length}),
                      onChanged: (s) => setState(() => _q = s),
                    ),
                  ),
                  const SizedBox(height: 12),
                  FilterChips(
                    labels: ['All', ...cats],
                    counts: [all.length, for (final c in cats) all.where((p) => p.category == c).length],
                    selected: _cat,
                    onSelected: (i) => setState(() => _cat = i),
                  ),
                  const SizedBox(height: 12),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Wrap(spacing: 8, runSpacing: 8, children: [
                      _Stat(trn(context, '{n} items', {'n': all.length}), AppColors.textBody, AppColors.bgSubtle, () => _open(const ProductsScreen())),
                      if (soldOut > 0)
                        _Stat(trn(context, '{n} sold out', {'n': soldOut}), AppColors.danger, AppColors.dangerBg, () => _open(const StockScreen())),
                      if (low > 0)
                        _Stat(trn(context, '{n} low stock', {'n': low}), AppColors.warning, AppColors.warningBg, () => _open(const StockScreen())),
                    ]),
                  ),
                  const SizedBox(height: 14),
                  if (visible.isEmpty)
                    EmptyState(
                      icon: Icons.search_off_rounded,
                      title: 'No items found',
                      body: 'Try another name or category.',
                      action: 'Add product',
                      onAction: () => _open(const AddProductScreen()),
                    )
                  else
                    for (final cat in {for (final p in visible) p.category}) _group(cat, visible.where((p) => p.category == cat).toList()),
                ],
              ),
              // Single Add product trigger = the #C2410C "+" in the header.
              // The floating pill was removed: it duplicated the header
              // action and covered the Reorder links and product rows.
            ]),
            ),
          );
        },
      );

  Widget _group(String cat, List<Product> items) {
    final reordering = _reordering == cat;
    final full = reordering ? MerchantStore.instance.products.where((p) => p.category == cat).toList() : items;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        GroupLabel(
          '${catLabel(context, cat).toUpperCase()} · ${full.length}',
          color: AppColors.textDisabled,
          action: reordering ? 'Done' : 'Reorder',
          onAction: () {
            setState(() => _reordering = reordering ? null : cat);
            if (reordering) showToast(context, 'Menu order saved');
          },
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: AppColors.bgCanvas,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: reordering ? AppColors.actionPrimary : AppColors.borderDefault),
          ),
          clipBehavior: Clip.antiAlias,
          child: reordering
              ? ReorderableListView(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  buildDefaultDragHandles: false,
                  onReorderItem: (a, b) => _reorder(cat, a, b),
                  children: [
                    for (var i = 0; i < full.length; i++) _item(full[i], last: i == full.length - 1, dragIndex: i, key: ObjectKey(full[i])),
                  ],
                )
              : Material(
                  type: MaterialType.transparency,
                  child: Column(children: [
                    for (var i = 0; i < full.length; i++) _item(full[i], last: i == full.length - 1),
                  ]),
                ),
        ),
      ]),
    );
  }

  Widget _item(Product p, {required bool last, int? dragIndex, Key? key}) {
    final on = isAvailable(p);
    final (line, lineColor) = stockLine(context, p);
    final dotColor = p.soldOut && p.status != ProductStatus.hidden
        ? AppColors.danger
        : (p.lowStock ? AppColors.warning : (on ? AppColors.success : AppColors.textDisabled));
    final madeToOrder = p.category == 'Celebration cakes' && on && !untrackedStock.contains(p.id) && !p.lowStock;
    return Material(
      key: key,
      color: AppColors.bgCanvas,
      child: InkWell(
        onTap: dragIndex != null ? null : () => _open(ProductDetailScreen(productId: p.id)),
        child: Container(
          decoration: BoxDecoration(border: last ? null : Border(bottom: BorderSide(color: AppColors.borderDefault))),
          padding: const EdgeInsets.fromLTRB(12, 10, 14, 10),
          child: Row(children: [
            if (dragIndex != null) ...[
              ReorderableDragStartListener(
                index: dragIndex,
                child: Tooltip(message: tr(context, 'Drag to reorder'), child: Icon(Icons.drag_indicator_rounded, size: 20, color: AppColors.textSecondary)),
              ),
              const SizedBox(width: 8),
            ],
            ProductThumb(p, size: 48, radius: 12, dim: !on),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Flexible(
                    child: Text(p.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.bodyStrong.copyWith(fontSize: 15, color: on ? AppColors.textPrimary : AppColors.textDisabled)),
                  ),
                  if (p.draft) ...[const SizedBox(width: 6), ProductStatusPill(p)],
                ]),
                const SizedBox(height: 2),
                Row(children: [
                  Text(money(p.price), style: AppText.label.copyWith(fontWeight: FontWeight.w700, color: on ? AppColors.textPrimary : AppColors.textDisabled)),
                  const SizedBox(width: 6),
                  Container(width: 6, height: 6, decoration: BoxDecoration(color: dotColor, borderRadius: BorderRadius.circular(3))),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(madeToOrder ? tr(context, 'Made to order · 2 h') : line,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.caption.copyWith(color: lineColor == AppColors.textSecondary ? AppColors.textSecondary : lineColor)),
                  ),
                ]),
              ]),
            ),
            const SizedBox(width: 10),
            AppSwitch(value: on, onChanged: dragIndex != null ? null : (v) => _toggle(p, v)),
          ]),
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.text, this.fg, this.bg, this.onTap);
  final String text;
  final Color fg, bg;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: bg,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            child: Text(text, style: AppText.caption.copyWith(color: fg, fontWeight: FontWeight.w600)),
          ),
        ),
      );
}

