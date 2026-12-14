import 'package:flutter/material.dart';

import '../../core/i18n/tr.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/skeleton.dart';
import '../../data/merchant_store.dart';
import '../../data/models.dart';
import 'add_product_screen.dart';
import 'product_detail_screen.dart';
import 'product_sheets.dart';
import 'product_widgets.dart';

/// PM1 · Products (+ PM1a added, PM1d deleted with Undo, PM1dr draft saved).
class ProductsScreen extends StatefulWidget {
  const ProductsScreen({super.key});

  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

enum _Sort { category, name, priceLow, stockLow }

class _ProductsScreenState extends State<ProductsScreen> {
  final _search = TextEditingController();
  String _q = '';
  int _filter = 0;
  _Sort _sort = _Sort.category;
  bool _selecting = false;
  final Set<String> _selected = {};

  static const _filters = [ProductFilter.all, ProductFilter.active, ProductFilter.low, ProductFilter.soldOut, ProductFilter.hidden];

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<Product> _visible(List<Product> all) {
    final q = _q.trim().toLowerCase();
    final list = all
        .where((p) => matchesFilter(p, _filters[_filter]))
        .where((p) => q.isEmpty || p.name.toLowerCase().contains(q) || p.category.toLowerCase().contains(q))
        .toList();
    switch (_sort) {
      case _Sort.category:
        break;
      case _Sort.name:
        list.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
      case _Sort.priceLow:
        list.sort((a, b) => a.price.compareTo(b.price));
      case _Sort.stockLow:
        list.sort((a, b) => a.stock.compareTo(b.stock));
    }
    return list;
  }

  Future<void> _sortSheet() async {
    const labels = ['Category', 'Name A–Z', 'Price: low to high', 'Stock: low to high'];
    final r = await showCardSheet<_Sort>(
      context,
      builder: (ctx) => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const SheetHeader('Sort products'),
        const SizedBox(height: 14),
        for (final s in _Sort.values)
          OptionTile(label: labels[s.index], selected: _sort == s, onTap: () => Navigator.pop(ctx, s)),
        const SizedBox(height: 4),
        SheetTextButton('Cancel', onTap: () => Navigator.pop(ctx)),
      ]),
    );
    if (r != null && mounted) setState(() => _sort = r);
  }

  Future<void> _add() async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => const AddProductScreen()));
  }

  void _bulk(String action) {
    final store = MerchantStore.instance;
    final items = [for (final id in _selected) store.product(id)].whereType<Product>().toList();
    if (items.isEmpty) return;
    switch (action) {
      case 'hide':
        for (final p in items) {
          applyStatus(p, 2);
        }
        showToast(context, trn(context, '{n} products hidden', {'n': items.length}));
      case 'soldout':
        for (final p in items) {
          applyStatus(p, 1);
        }
        showToast(context, trn(context, '{n} products marked sold out', {'n': items.length}));
      case 'active':
        for (final p in items) {
          applyStatus(p, 0);
        }
        showToast(context, trn(context, '{n} products back on the menu', {'n': items.length}));
    }
    setState(() {
      _selecting = false;
      _selected.clear();
    });
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: MerchantStore.instance,
        builder: (context, _) {
          final all = MerchantStore.instance.products;
          final counts = [for (final f in _filters) all.where((p) => matchesFilter(p, f)).length];
          final list = _visible(all);
          return Scaffold(
            backgroundColor: AppColors.bgMuted,
            appBar: MerchantBar('Products', actions: [
              SquareButton(icon: Icons.add_rounded, filled: true, tooltip: 'Add product', onTap: _add),
            ]),
            body: LoadingGate(
              id: 'products',
              skeleton: const MenuSkeleton(),
              child: ListView(
              padding: const EdgeInsets.only(top: 16, bottom: 24),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(children: [
                    Expanded(
                      child: SearchBox(
                        controller: _search,
                        white: true,
                        hint: trn(context, 'Search {n} products', {'n': all.length}),
                        onChanged: (s) => setState(() => _q = s),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Tooltip(
                      message: tr(context, 'Sort products'),
                      child: Material(
                        color: _sort == _Sort.category ? AppColors.bgCanvas : AppColors.actionPrimarySubtle,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: BorderSide(color: _sort == _Sort.category ? AppColors.borderDefault : AppColors.actionPrimary),
                        ),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: _sortSheet,
                          child: SizedBox(width: 50, height: 50, child: Icon(Icons.tune_rounded, size: 20, color: AppColors.textPrimary)),
                        ),
                      ),
                    ),
                  ]),
                ),
                const SizedBox(height: 12),
                FilterChips(
                  labels: const ['All', 'Active', 'Low stock', 'Sold out', 'Hidden'],
                  counts: counts,
                  selected: _filter,
                  dark: true,
                  onSelected: (i) => setState(() => _filter = i),
                ),
                const SizedBox(height: 12),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(children: [
                    Expanded(
                      child: T(
                        _sort == _Sort.category ? 'Sorted by category · drag to reorder' : 'Custom sort · tap the filter to change',
                        style: AppText.caption,
                      ),
                    ),
                    InkWell(
                      onTap: () => setState(() {
                        _selecting = !_selecting;
                        _selected.clear();
                      }),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: T(_selecting ? 'Done' : 'Select', style: AppText.label.copyWith(color: AppColors.textLink)),
                      ),
                    ),
                  ]),
                ),
                const SizedBox(height: 12),
                if (list.isEmpty)
                  EmptyState(
                    icon: Icons.search_off_rounded,
                    title: 'No products found',
                    body: 'Try another name or filter.',
                    action: 'Clear filters',
                    onAction: () => setState(() {
                      _filter = 0;
                      _q = '';
                      _search.clear();
                    }),
                  )
                else if (_sort == _Sort.category)
                  for (final cat in {for (final p in list) p.category}) ..._group(cat, list.where((p) => p.category == cat).toList())
                else
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: RowsCard(children: [for (final p in list) _row(p)]),
                  ),
              ],
            ),
            ),
            bottomNavigationBar: ProductBottomBar(
              child: _selecting
                  ? Row(children: [
                      Expanded(
                        child: AppButton(
                          label: trn(context, 'Hide ({n})', {'n': _selected.length}),
                          type: ButtonType.ghost,
                          onPressed: _selected.isEmpty ? null : () => _bulk('hide'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: AppButton(
                          label: trn(context, 'Sold out ({n})', {'n': _selected.length}),
                          type: ButtonType.ghost,
                          onPressed: _selected.isEmpty ? null : () => _bulk('soldout'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: AppButton(
                          label: trn(context, 'Show ({n})', {'n': _selected.length}),
                          onPressed: _selected.isEmpty ? null : () => _bulk('active'),
                        ),
                      ),
                    ])
                  : AppButton(label: 'Add product', onPressed: _add),
            ),
          );
        },
      );

  List<Widget> _group(String cat, List<Product> items) => [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: GroupLabel('${catLabel(context, cat).toUpperCase()} · ${items.length}'),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
          child: RowsCard(children: [for (final p in items) _row(p)]),
        ),
      ];

  Widget _row(Product p) {
    final (line, lineColor) = stockLine(context, p);
    final dim = p.status == ProductStatus.hidden || p.draft;
    final sel = _selected.contains(p.id);
    return InkWell(
      onTap: _selecting
          ? () => setState(() => sel ? _selected.remove(p.id) : _selected.add(p.id))
          : () => Navigator.push(context, MaterialPageRoute(builder: (_) => ProductDetailScreen(productId: p.id))),
      onLongPress: _selecting
          ? null
          : () => setState(() {
                _selecting = true;
                _selected.add(p.id);
              }),
      child: Container(
        color: sel ? AppColors.actionPrimarySubtle : null,
        padding: const EdgeInsets.all(12),
        child: Row(children: [
          if (_selecting) ...[
            Icon(sel ? Icons.check_box_rounded : Icons.check_box_outline_blank_rounded,
                size: 22, color: sel ? AppColors.actionPrimary : AppColors.borderStrong),
            const SizedBox(width: 10),
          ],
          ProductThumb(p, size: 56, radius: 12),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(p.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.bodyStrong.copyWith(fontSize: 15, color: dim ? AppColors.textSecondary : AppColors.textPrimary)),
              const SizedBox(height: 3),
              Row(children: [
                Text(money(p.price), style: AppText.bodyStrong.copyWith(fontWeight: FontWeight.w700)),
                Text('  ·  ', style: AppText.caption.copyWith(color: AppColors.textDisabled)),
                Flexible(
                  child: Text(line, maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: AppText.caption.copyWith(color: lineColor, fontWeight: FontWeight.w400)),
                ),
              ]),
            ]),
          ),
          const SizedBox(width: 8),
          ProductStatusPill(p),
          if (!_selecting) ...[
            const SizedBox(width: 6),
            Icon(Icons.chevron_right_rounded, size: 18, color: AppColors.textSecondary),
          ],
        ]),
      ),
    );
  }
}
