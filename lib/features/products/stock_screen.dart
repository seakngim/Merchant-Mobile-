import 'package:flutter/material.dart';

import '../../core/i18n/tr.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/skeleton.dart';
import '../../data/merchant_store.dart';
import '../../data/models.dart';
import 'product_detail_screen.dart';
import 'product_sheets.dart';
import 'product_widgets.dart';

/// MQ2 · Stock — stock levels with steppers, quick set (PM6 sheet) and
/// on/off switches; low-stock rows are highlighted.
class StockScreen extends StatefulWidget {
  const StockScreen({super.key});

  @override
  State<StockScreen> createState() => _StockScreenState();
}

class _StockScreenState extends State<StockScreen> {
  final _search = TextEditingController();
  String _q = '';
  int _filter = 0; // 0 all · 1 low · 2 sold out

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  bool _match(Product p, int f) => switch (f) {
        1 => matchesFilter(p, ProductFilter.low),
        2 => matchesFilter(p, ProductFilter.soldOut),
        _ => true,
      };

  void _step(Product p, int delta) {
    final n = p.stock + delta;
    if (n < 0) return;
    untrackedStock.remove(p.id);
    MerchantStore.instance.setStock(p.id, n);
    if (n == 0) showToast(context, trn(context, '{name} is sold out', {'name': p.name}), icon: Icons.info_outline_rounded);
  }

  void _toggle(Product p, bool on) {
    setAvailable(p, on);
    showToast(context, on ? trn(context, '{name} is back on the menu', {'name': p.name}) : trn(context, '{name} hidden from customers', {'name': p.name}));
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: MerchantStore.instance,
        builder: (context, _) {
          final all = MerchantStore.instance.products.where((p) => !p.draft).toList();
          final low = all.where((p) => _match(p, 1)).length;
          final sold = all.where((p) => _match(p, 2)).length;
          final q = _q.trim().toLowerCase();
          final list = all.where((p) => _match(p, _filter) && (q.isEmpty || p.name.toLowerCase().contains(q))).toList()
            // Most urgent first: sold out, then low, then the rest.
            ..sort((a, b) => _rank(a).compareTo(_rank(b)));
          return Scaffold(
            backgroundColor: AppColors.bgMuted,
            appBar: const MerchantBar('Stock'),
            body: LoadingGate(
              id: 'stock',
              skeleton: const MenuSkeleton(),
              child: ListView(
              padding: const EdgeInsets.only(top: 16, bottom: 40),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(children: [
                    _SummaryTile(value: all.length, label: 'Items', fg: AppColors.textPrimary, bg: AppColors.bgCanvas, border: true, onTap: () => setState(() => _filter = 0)),
                    const SizedBox(width: 8),
                    _SummaryTile(value: low, label: 'Low stock', fg: AppColors.warning, bg: AppColors.warningBg, onTap: () => setState(() => _filter = 1)),
                    const SizedBox(width: 8),
                    _SummaryTile(value: sold, label: 'Sold out', fg: AppColors.danger, bg: AppColors.dangerBg, onTap: () => setState(() => _filter = 2)),
                  ]),
                ),
                const SizedBox(height: 12),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: SearchBox(controller: _search, hint: tr(context, 'Search products'), onChanged: (s) => setState(() => _q = s)),
                ),
                const SizedBox(height: 12),
                _DarkChips(
                  labels: [
                    trn(context, 'All · {n}', {'n': all.length}),
                    trn(context, 'Low stock · {n}', {'n': low}),
                    trn(context, 'Sold out · {n}', {'n': sold}),
                  ],
                  selected: _filter,
                  onSelected: (i) => setState(() => _filter = i),
                ),
                const SizedBox(height: 12),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: list.isEmpty
                      ? AppCard(
                          radius: 16,
                          child: EmptyState(
                            icon: _filter == 0 ? Icons.search_off_rounded : Icons.check_circle_outline_rounded,
                            title: _filter == 0 ? 'No products found' : 'All good here',
                            body: _filter == 0 ? 'Try another name.' : 'Nothing needs restocking right now.',
                          ),
                        )
                      : RowsCard(children: [for (final p in list) _row(p)]),
                ),
                const SizedBox(height: 12),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16),
                  child: TipBox('Switch an item off to hide it from customers straight away. It comes back when you switch it on.'),
                ),
              ],
            ),
            ),
          );
        },
      );

  int _rank(Product p) => p.soldOut ? 0 : (p.lowStock ? 1 : 2);

  Widget _row(Product p) {
    final on = isAvailable(p);
    final untracked = untrackedStock.contains(p.id);
    final (String label, Color fg, Color bg) = untracked
        ? ('Made to order', AppColors.info, AppColors.infoBg)
        : p.soldOut
            ? ('Sold out', AppColors.danger, AppColors.dangerBg)
            : p.lowStock
                ? (trn(context, '{n} left', {'n': p.stock}), AppColors.warning, AppColors.warningBg)
                : (trn(context, '{n} in stock', {'n': p.stock}), AppColors.success, AppColors.successBg);
    return InkWell(
      onTap: () => showUpdateStockSheet(context, p),
      onLongPress: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ProductDetailScreen(productId: p.id))),
      child: Container(
        color: p.lowStock ? (AppColors.dark ? AppColors.warningBg : const Color(0xFFFFFBEB)) : null,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          ProductThumb(p, size: 44, radius: 10, dim: !on),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(p.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.bodyStrong.copyWith(fontSize: 15, color: on ? AppColors.textPrimary : AppColors.textSecondary)),
                    const SizedBox(height: 2),
                    Text('${catLabel(context, p.category)} · ${money(p.price)}', style: AppText.caption.copyWith(fontWeight: FontWeight.w400)),
                  ]),
                ),
                const SizedBox(width: 10),
                AppSwitch(value: on, onChanged: (v) => _toggle(p, v)),
              ]),
              const SizedBox(height: 6),
              Row(children: [
                Pill(label, fg: fg, bg: bg, radius: 8),
                const Spacer(),
                if (!untracked)
                  QtyStepper(value: p.stock, max: 9999, onChanged: (v) => _step(p, v - p.stock))
                else
                  TextButton(
                    onPressed: () => showUpdateStockSheet(context, p),
                    child: T('Track stock', style: AppText.label.copyWith(color: AppColors.textLink)),
                  ),
              ]),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _SummaryTile extends StatelessWidget {
  const _SummaryTile({required this.value, required this.label, required this.fg, required this.bg, required this.onTap, this.border = false});
  final int value;
  final String label;
  final Color fg, bg;
  final bool border;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Expanded(
        child: AppCard(
          color: bg,
          borderColor: border ? AppColors.borderDefault : bg,
          radius: 14,
          padding: const EdgeInsets.all(12),
          onTap: onTap,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('$value', style: AppText.h2.copyWith(color: fg)),
            const SizedBox(height: 2),
            T(label, style: AppText.caption),
          ]),
        ),
      );
}

/// Black-selected chips without count badges (MQ2 "All · 18").
class _DarkChips extends StatelessWidget {
  const _DarkChips({required this.labels, required this.selected, required this.onSelected});
  final List<String> labels; // translated
  final int selected;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 36,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          itemCount: labels.length,
          separatorBuilder: (_, _) => const SizedBox(width: 8),
          itemBuilder: (_, i) {
            final on = i == selected;
            return Material(
              color: on ? AppColors.bgInverse : AppColors.bgCanvas,
              shape: StadiumBorder(side: BorderSide(color: on ? AppColors.bgInverse : AppColors.borderDefault)),
              child: InkWell(
                customBorder: const StadiumBorder(),
                onTap: () => onSelected(i),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: Center(child: Text(labels[i], style: AppText.label.copyWith(color: on ? Colors.white : AppColors.textPrimary))),
                ),
              ),
            );
          },
        ),
      );
}
