import 'package:flutter/material.dart';

import '../../core/i18n/tr.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/common.dart';
import '../../data/merchant_store.dart';
import '../../data/models.dart';
import 'promo_widgets.dart';

/// MQ4i · Choose items — pick menu items a promotion applies to.
/// Pops with the chosen product ids (`Set<String>`), or null on back.
class ChooseItemsScreen extends StatefulWidget {
  const ChooseItemsScreen({super.key, this.selected = const {}});
  final Set<String> selected;

  @override
  State<ChooseItemsScreen> createState() => _ChooseItemsScreenState();
}

class _ChooseItemsScreenState extends State<ChooseItemsScreen> {
  late final Set<String> _sel = {...widget.selected};
  final _search = TextEditingController();
  String _q = '';
  int _filter = 0; // 0 = All, then categories

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  String _stockText(BuildContext c, Product p) {
    if (p.soldOut) return '${money(p.price)} · ${tr(c, 'Sold out')}';
    return '${money(p.price)} · ${trn(c, '{n} in stock', {'n': p.stock})}';
  }

  @override
  Widget build(BuildContext context) {
    final store = MerchantStore.instance;
    final cats = <String>{for (final p in store.products) p.category}.toList();
    final q = _q.trim().toLowerCase();
    final list = store.products
        .where((p) => !p.draft)
        .where((p) => _filter == 0 || p.category == cats[_filter - 1])
        .where((p) => q.isEmpty || p.name.toLowerCase().contains(q))
        .toList();
    final groups = <String>{for (final p in list) p.category}.toList();
    // Count only items that still exist on the menu, so the label, Clear all
    // and the CTA always match the ticked rows.
    _sel.retainAll({for (final p in store.products) if (!p.draft) p.id});
    final n = _sel.length;

    return Scaffold(
      backgroundColor: AppColors.bgMuted,
      appBar: const MerchantBar('Choose items'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        children: [
          TextField(
            controller: _search,
            onChanged: (s) => setState(() => _q = s),
            style: AppText.bodyLarge.copyWith(color: AppColors.textPrimary),
            decoration: InputDecoration(
              hintText: tr(context, 'Search your menu'),
              prefixIcon: Icon(Icons.search_rounded, size: 20, color: AppColors.textDisabled),
              fillColor: AppColors.bgSubtle,
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(spacing: 8, runSpacing: 8, children: [
            PromoChip('All', selected: _filter == 0, onTap: () => setState(() => _filter = 0)),
            for (var i = 0; i < cats.length; i++)
              PromoChip(cats[i], selected: _filter == i + 1, onTap: () => setState(() => _filter = i + 1)),
          ]),
          if (list.isEmpty)
            const EmptyState(icon: Icons.search_off_rounded, title: 'No items found', body: 'Try another name or category.'),
          for (final g in groups) ...[
            const SizedBox(height: 14),
            PromoSectionLabel(g),
            const SizedBox(height: 10),
            AppCard(
              radius: 16,
              padding: EdgeInsets.zero,
              child: Column(children: [
                for (final p in list.where((p) => p.category == g)) _row(p, last: p == list.lastWhere((x) => x.category == g)),
              ]),
            ),
          ],
        ],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(color: AppColors.bgCanvas, border: Border(top: BorderSide(color: AppColors.borderDefault))),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        child: SafeArea(
          top: false,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Row(children: [
              Expanded(
                child: Text(n == 1 ? tr(context, '1 item selected') : trn(context, '{n} items selected', {'n': n}),
                    style: AppText.label),
              ),
              if (n > 0)
                InkWell(
                  onTap: () => setState(_sel.clear),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: T('Clear all', style: AppText.label.copyWith(color: AppColors.textLink)),
                  ),
                ),
            ]),
            const SizedBox(height: 10),
            AppButton(
              label: n == 0 ? 'Choose at least 1 item' : (n == 1 ? 'Apply to 1 item' : trn(context, 'Apply to {n} items', {'n': n})),
              onPressed: n == 0 ? null : () => Navigator.pop(context, {..._sel}),
            ),
          ]),
        ),
      ),
    );
  }

  /// Selected row tint: #FFF7ED in Light, 14 % terracotta over the card in Dark.
  Color get _selectedRowBg => AppColors.dark
      ? Color.alphaBlend(const Color(0xFFC2410C).withValues(alpha: 0.14), AppColors.bgCanvas)
      : const Color(0xFFFFF7ED);

  Widget _row(Product p, {required bool last}) {
    final on = _sel.contains(p.id);
    return Material(
      color: on ? _selectedRowBg : AppColors.bgCanvas,
      child: InkWell(
        onTap: () => setState(() => on ? _sel.remove(p.id) : _sel.add(p.id)),
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 10, 14, 10),
          decoration: BoxDecoration(border: last ? null : Border(bottom: BorderSide(color: AppColors.borderDefault))),
          child: Row(children: [
            PromoThumb(p),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(p.name, style: AppText.bodyStrong.copyWith(fontSize: 15)),
                const SizedBox(height: 2),
                Text(_stockText(context, p), style: AppText.caption.copyWith(fontWeight: FontWeight.w400)),
              ]),
            ),
            const SizedBox(width: 8),
            AnimatedContainer(
              duration: const Duration(milliseconds: 120),
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                color: on ? AppColors.actionPrimary : AppColors.bgCanvas,
                borderRadius: BorderRadius.circular(6),
                border: on ? null : Border.all(color: AppColors.borderStrong, width: 2),
              ),
              child: on ? const Icon(Icons.check_rounded, size: 16, color: Colors.white) : null,
            ),
          ]),
        ),
      ),
    );
  }
}
