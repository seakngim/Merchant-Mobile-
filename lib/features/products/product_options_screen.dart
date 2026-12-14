import 'package:flutter/material.dart';

import '../../core/i18n/tr.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/common.dart';
import '../../data/merchant_store.dart';
import '../../data/models.dart';
import 'product_widgets.dart';

/// MQ5 Sizes (+ MQ5a Add a size, MQ5d Remove size) and
/// MQ6 Add-ons (+ MQ6a Add an add-on). Both pop with the edited list.

// ── MQ5 Sizes ─────────────────────────────────────────────────────
class ProductSizesScreen extends StatefulWidget {
  const ProductSizesScreen({super.key, required this.sizes, required this.basePrice});
  final List<ProductSize> sizes;
  final double basePrice;

  @override
  State<ProductSizesScreen> createState() => _ProductSizesScreenState();
}

class _ProductSizesScreenState extends State<ProductSizesScreen> {
  late final List<ProductSize> _sizes = [for (final s in widget.sizes) ProductSize(s.name, s.price)];
  late bool _offer = widget.sizes.isNotEmpty;
  int _preview = 0;

  double get _base => _sizes.isNotEmpty ? _sizes.first.price : widget.basePrice;

  Future<void> _add() async {
    final s = await showCardSheet<(ProductSize, bool)>(context, scroll: true, builder: (_) => _AddSizeSheet(basePrice: _base, taken: [for (final s in _sizes) s.name]));
    if (s == null || !mounted) return;
    setState(() {
      _offer = true;
      if (s.$2) {
        _sizes.insert(0, s.$1);
      } else {
        _sizes.add(s.$1);
      }
    });
    showToast(context, trn(context, 'Size “{name}” added', {'name': s.$1.name}));
  }

  Future<void> _remove(int i) async {
    final s = _sizes[i];
    final ok = await showCardSheet<bool>(
      context,
      builder: (ctx) => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const IconTile(Icons.cancel_outlined, size: 48),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(trn(ctx, 'Remove “{name}”?', {'name': s.name}), style: AppText.h3.copyWith(fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              T('Customers won’t be able to choose this size anymore.', style: AppText.body.copyWith(color: AppColors.textSecondary)),
            ]),
          ),
        ]),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: AppColors.bgSubtle, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.borderDefault)),
          child: Row(children: [
            IconTile(Icons.inventory_2_outlined, fg: AppColors.textSecondary, bg: AppColors.bgCanvas, size: 40),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(s.name, style: AppText.title),
                Text(trn(ctx, 'Ordered {n} times this month', {'n': 38 - i * 7}), style: AppText.caption.copyWith(fontWeight: FontWeight.w400)),
              ]),
            ),
            Text(money(s.price), style: AppText.title.copyWith(fontWeight: FontWeight.w800)),
          ]),
        ),
        const SizedBox(height: 12),
        const TipBox('Orders already placed keep this size. You can add it back any time.', icon: Icons.warning_amber_rounded, warning: true),
        const SizedBox(height: 16),
        AppButton(label: 'Remove size', onPressed: () => Navigator.pop(ctx, true)),
        const SizedBox(height: 6),
        SheetTextButton('Keep size', onTap: () => Navigator.pop(ctx)),
      ]),
    );
    if (ok != true || !mounted) return;
    setState(() {
      _sizes.removeAt(i);
      if (_preview >= _sizes.length) _preview = 0;
    });
    showToast(context, trn(context, 'Size “{name}” removed', {'name': s.name}));
  }

  Future<void> _editPrice(int i) async {
    final c = TextEditingController(text: _sizes[i].price.toStringAsFixed(2));
    final v = await showCardSheet<double>(
      context,
      builder: (ctx) => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SheetHeader(_sizes[i].name, subtitle: 'Price (USD)'),
        const SizedBox(height: 14),
        AppTextField(label: 'Price (USD)', controller: c, prefixText: '\$ ', keyboard: const TextInputType.numberWithOptions(decimal: true)),
        const SizedBox(height: 16),
        AppButton(label: 'Save', onPressed: () {
          final v = double.tryParse(c.text.replaceAll(',', '.'));
          if (v != null && v > 0) Navigator.pop(ctx, double.parse(v.toStringAsFixed(2)));
        }),
        const SizedBox(height: 6),
        SheetTextButton('Cancel', onTap: () => Navigator.pop(ctx)),
      ]),
    );
    if (v != null && mounted) setState(() => _sizes[i].price = v);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgMuted,
      appBar: const MerchantBar('Sizes'),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 32), children: [
        AppCard(
          radius: 16,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                T('Offer multiple sizes', style: AppText.bodyStrong.copyWith(fontSize: 15)),
                const SizedBox(height: 2),
                T('Customers pick one before adding to cart', style: AppText.caption.copyWith(fontWeight: FontWeight.w400)),
              ]),
            ),
            AppSwitch(value: _offer, onChanged: (v) => setState(() => _offer = v)),
          ]),
        ),
        if (_offer) ...[
          const SizedBox(height: 12),
          GroupLabel(trn(context, 'SIZES · {n}', {'n': _sizes.length}), color: AppColors.textDisabled),
          const SizedBox(height: 8),
          if (_sizes.isNotEmpty)
            Container(
              decoration: BoxDecoration(color: AppColors.bgCanvas, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.borderDefault)),
              clipBehavior: Clip.antiAlias,
              child: ReorderableListView(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                buildDefaultDragHandles: false,
                onReorderItem: (a, b) => setState(() {
                  _sizes.insert(b, _sizes.removeAt(a));
                }),
                children: [
                  for (var i = 0; i < _sizes.length; i++) _sizeRow(i),
                ],
              ),
            ),
          const SizedBox(height: 12),
          SizedBox(
            height: 50,
            child: DashedBox(
              color: AppColors.actionPrimary,
              fill: AppColors.actionPrimarySubtle,
              onTap: _add,
              child: Center(child: T('+ Add size', style: AppText.bodyStrong.copyWith(color: AppColors.textLink))),
            ),
          ),
          if (_sizes.isNotEmpty) ...[
            const SizedBox(height: 12),
            GroupLabel(tr(context, 'CUSTOMER PREVIEW'), color: AppColors.textDisabled),
            const SizedBox(height: 8),
            AppCard(
              radius: 16,
              padding: const EdgeInsets.all(14),
              child: Column(children: [
                Row(children: [
                  Expanded(child: T('Choose a size', style: AppText.title)),
                  Pill('Required · pick 1', fg: AppColors.warning, bg: AppColors.warningBg, radius: 6),
                ]),
                const SizedBox(height: 10),
                for (var i = 0; i < _sizes.length; i++) ...[
                  if (i > 0) const SizedBox(height: 8),
                  _previewOption(i),
                ],
              ]),
            ),
          ],
        ],
        const SizedBox(height: 16),
        AppButton(label: 'Save sizes', onPressed: () => Navigator.pop(context, _offer ? _sizes : <ProductSize>[])),
      ]),
    );
  }

  Widget _sizeRow(int i) {
    final s = _sizes[i];
    final diff = s.price - _base;
    return Container(
      key: ObjectKey(s),
      decoration: BoxDecoration(
        color: AppColors.bgCanvas,
        border: i < _sizes.length - 1 ? Border(bottom: BorderSide(color: AppColors.borderDefault)) : null,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(children: [
        ReorderableDragStartListener(
          index: i,
          child: Tooltip(message: tr(context, 'Drag to reorder'), child: Icon(Icons.drag_handle_rounded, size: 18, color: AppColors.textSecondary)),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Flexible(child: Text(s.name, style: AppText.bodyStrong.copyWith(fontSize: 15), overflow: TextOverflow.ellipsis)),
              if (i == 0) ...[
                const SizedBox(width: 6),
                Pill('DEFAULT', fg: AppColors.success, bg: AppColors.successBg, radius: 6, uppercase: true),
              ],
            ]),
            const SizedBox(height: 2),
            Text(
              i == 0
                  ? tr(context, 'Default · base price')
                  : trn(context, '{d} on base price', {'d': '${diff >= 0 ? '+' : '−'}${money(diff.abs())}'}),
              style: AppText.caption.copyWith(fontWeight: FontWeight.w400),
            ),
          ]),
        ),
        Material(
          color: AppColors.bgSubtle,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10), side: BorderSide(color: AppColors.borderDefault)),
          child: InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: () => _editPrice(i),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              child: Text(money(s.price), style: AppText.bodyStrong),
            ),
          ),
        ),
        IconButton(
          tooltip: tr(context, 'Remove size'),
          visualDensity: VisualDensity.compact,
          onPressed: () => _remove(i),
          icon: Icon(Icons.close_rounded, size: 18, color: AppColors.textSecondary),
        ),
      ]),
    );
  }

  Widget _previewOption(int i) {
    final on = i == _preview;
    return Material(
      color: on ? AppColors.actionPrimarySubtle : AppColors.bgCanvas,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: on ? AppColors.textLink : AppColors.borderDefault),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => setState(() => _preview = i),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          child: Row(children: [
            Icon(on ? Icons.radio_button_checked : Icons.radio_button_off, size: 20, color: on ? AppColors.textLink : AppColors.borderStrong),
            const SizedBox(width: 10),
            Expanded(child: Text(_sizes[i].name, style: AppText.body.copyWith(color: AppColors.textPrimary, fontWeight: on ? FontWeight.w600 : FontWeight.w500))),
            Text(money(_sizes[i].price), style: AppText.bodyStrong.copyWith(color: on ? AppColors.textLink : AppColors.textSecondary)),
          ]),
        ),
      ),
    );
  }
}

/// MQ5a — returns (size, setAsDefault).
class _AddSizeSheet extends StatefulWidget {
  const _AddSizeSheet({required this.basePrice, required this.taken});
  final double basePrice;
  final List<String> taken;
  @override
  State<_AddSizeSheet> createState() => _AddSizeSheetState();
}

class _AddSizeSheetState extends State<_AddSizeSheet> {
  final _name = TextEditingController();
  final _price = TextEditingController();
  bool _default = false;
  static const _suggestions = ['Small', 'Medium', 'Box of 6', 'Family box'];

  @override
  void dispose() {
    _name.dispose();
    _price.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final name = _name.text.trim();
    final price = double.tryParse(_price.text.replaceAll(',', '.'));
    final dup = widget.taken.any((t) => t.toLowerCase() == name.toLowerCase());
    final diff = (price ?? 0) - widget.basePrice;
    return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const SheetHeader('Add a size', subtitle: 'Customers choose one size before adding to cart.', icon: Icons.inventory_2_outlined, inline: true),
      const SizedBox(height: 16),
      AppTextField(
        label: 'Size name',
        controller: _name,
        hint: 'e.g. Large',
        error: dup ? 'This size already exists' : null,
        helper: dup ? null : trn(context, '{n}/20 characters', {'n': _name.text.length}),
        onChanged: (s) {
          if (s.length > 20) {
            _name.text = s.substring(0, 20);
            _name.selection = const TextSelection.collapsed(offset: 20);
          }
          setState(() {});
        },
      ),
      const SizedBox(height: 10),
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final s in _suggestions)
          ChoiceChipX(s, selected: name == tr(context, s), onTap: () => setState(() {
                _name.text = tr(context, s);
                _name.selection = TextSelection.collapsed(offset: _name.text.length);
              })),
      ]),
      const SizedBox(height: 14),
      AppTextField(
        label: 'Price (USD)',
        controller: _price,
        hint: '0.00',
        prefixText: '\$  ',
        keyboard: const TextInputType.numberWithOptions(decimal: true),
        helper: price == null
            ? null
            : trn(context, '{d} on the base price of {base}', {'d': '${diff >= 0 ? '+' : '−'}${money(diff.abs())}', 'base': money(widget.basePrice)}),
        onChanged: (_) => setState(() {}),
      ),
      const SizedBox(height: 14),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.borderDefault)),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              T('Set as default size', style: AppText.bodyStrong.copyWith(fontSize: 15)),
              const SizedBox(height: 2),
              T('Pre-selected when customers open the product', style: AppText.caption.copyWith(fontWeight: FontWeight.w400)),
            ]),
          ),
          AppSwitch(value: _default, onChanged: (v) => setState(() => _default = v)),
        ]),
      ),
      const SizedBox(height: 16),
      AppButton(
        label: 'Add size',
        onPressed: name.isEmpty || dup || price == null || price <= 0
            ? null
            : () => Navigator.pop(context, (ProductSize(name, double.parse(price.toStringAsFixed(2))), _default)),
      ),
      const SizedBox(height: 6),
      SheetTextButton('Cancel', onTap: () => Navigator.pop(context)),
    ]);
  }
}

// ── MQ6 Add-ons ───────────────────────────────────────────────────
class ProductAddOnsScreen extends StatefulWidget {
  const ProductAddOnsScreen({super.key, required this.addOns, this.productName = '', this.basePrice = 0});
  final List<ProductAddOn> addOns;
  final String productName;
  final double basePrice;

  @override
  State<ProductAddOnsScreen> createState() => _ProductAddOnsScreenState();
}

class _ProductAddOnsScreenState extends State<ProductAddOnsScreen> {
  late final List<ProductAddOn> _list = [...widget.addOns];
  late final Set<ProductAddOn> _hidden = Set<ProductAddOn>.identity()..addAll(widget.addOns.where(hiddenAddOns.contains));
  int _max = 2;
  bool _required = false;

  Future<void> _add() async {
    final r = await showCardSheet<(ProductAddOn, bool)>(
      context,
      scroll: true,
      builder: (_) => _AddAddOnSheet(productName: widget.productName, basePrice: widget.basePrice, taken: [for (final a in _list) a.name]),
    );
    if (r == null || !mounted) return;
    setState(() {
      _list.add(r.$1);
      if (!r.$2) _hidden.add(r.$1);
    });
    showToast(context, trn(context, 'Add-on “{name}” added', {'name': r.$1.name}));
  }

  void _save() {
    for (final a in _list) {
      _hidden.contains(a) ? hiddenAddOns.add(a) : hiddenAddOns.remove(a);
    }
    Navigator.pop(context, _list);
  }

  Future<void> _rowActions(ProductAddOn a) async {
    final r = await showCardSheet<String>(
      context,
      builder: (ctx) => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SheetHeader(a.name, subtitle: a.price == 0 ? 'Free' : '+${money(a.price)}'),
        const SizedBox(height: 16),
        AppButton(label: 'Delete add-on', type: ButtonType.destructive, icon: Icons.delete_outline_rounded, onPressed: () => Navigator.pop(ctx, 'delete')),
        const SizedBox(height: 6),
        SheetTextButton('Cancel', onTap: () => Navigator.pop(ctx)),
      ]),
    );
    if (r == 'delete' && mounted) {
      setState(() => _list.remove(a));
      showToast(context, trn(context, 'Add-on “{name}” deleted', {'name': a.name}));
    }
  }

  @override
  Widget build(BuildContext context) {
    final total = _list.length;
    return Scaffold(
      backgroundColor: AppColors.bgMuted,
      appBar: const MerchantBar('Add-ons'),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 32), children: [
        const TipBox('Add-ons are optional extras shown under the product. Turn one off to hide it without deleting.'),
        const SizedBox(height: 12),
        GroupLabel(trn(context, 'ADD-ONS · {n}', {'n': total}), color: AppColors.textDisabled),
        const SizedBox(height: 8),
        if (_list.isEmpty)
          AppCard(radius: 16, child: EmptyState(icon: Icons.card_giftcard_rounded, title: 'No add-ons yet', body: 'Add extras like an extra shot or a sauce.'))
        else
          RowsCard(children: [
            for (var i = 0; i < _list.length; i++) _addOnRow(i),
          ]),
        const SizedBox(height: 12),
        SizedBox(
          height: 50,
          child: DashedBox(
            color: AppColors.actionPrimary,
            fill: AppColors.actionPrimarySubtle,
            onTap: _add,
            child: Center(child: T('+ Add add-on', style: AppText.bodyStrong.copyWith(color: AppColors.textLink))),
          ),
        ),
        const SizedBox(height: 12),
        GroupLabel(tr(context, 'RULES'), color: AppColors.textDisabled),
        const SizedBox(height: 8),
        RowsCard(children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  T('Max add-ons per item', style: AppText.bodyStrong.copyWith(fontSize: 15)),
                  const SizedBox(height: 2),
                  Text(trn(context, 'Customers can pick up to {n}', {'n': _max}), style: AppText.caption.copyWith(fontWeight: FontWeight.w400)),
                ]),
              ),
              QtyStepper(value: _max, min: 1, max: 10, redPlus: true, onChanged: (v) => setState(() => _max = v)),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  T('Required', style: AppText.bodyStrong.copyWith(fontSize: 15)),
                  const SizedBox(height: 2),
                  T('Customers must pick at least one', style: AppText.caption.copyWith(fontWeight: FontWeight.w400)),
                ]),
              ),
              AppSwitch(value: _required, onChanged: (v) => setState(() => _required = v)),
            ]),
          ),
        ]),
        const SizedBox(height: 16),
        AppButton(label: 'Save add-ons', onPressed: _save),
      ]),
    );
  }

  Widget _addOnRow(int i) {
    final a = _list[i];
    final on = !_hidden.contains(a);
    final share = [42, 18, 11, 7, 4][i % 5];
    return InkWell(
      onLongPress: () => _rowActions(a),
      onTap: () => _rowActions(a),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Flexible(
                  child: Text(a.name, overflow: TextOverflow.ellipsis,
                      style: AppText.bodyStrong.copyWith(fontSize: 15, color: on ? AppColors.textPrimary : AppColors.textSecondary)),
                ),
                const SizedBox(width: 6),
                Text(a.price == 0 ? tr(context, 'Free') : '+${money(a.price)}',
                    style: AppText.label.copyWith(color: on ? AppColors.textLink : AppColors.textDisabled)),
              ]),
              const SizedBox(height: 2),
              Text(
                on
                    ? (i == 0 ? trn(context, 'Most picked · {n}% of orders', {'n': share}) : trn(context, '{n}% of orders', {'n': share}))
                    : tr(context, 'Hidden from menu'),
                style: AppText.caption.copyWith(fontWeight: FontWeight.w400),
              ),
            ]),
          ),
          AppSwitch(value: on, onChanged: (v) => setState(() => v ? _hidden.remove(a) : _hidden.add(a))),
        ]),
      ),
    );
  }
}

/// MQ6a — returns (add-on, showOnMenu).
class _AddAddOnSheet extends StatefulWidget {
  const _AddAddOnSheet({required this.productName, required this.basePrice, required this.taken});
  final String productName;
  final double basePrice;
  final List<String> taken;
  @override
  State<_AddAddOnSheet> createState() => _AddAddOnSheetState();
}

class _AddAddOnSheetState extends State<_AddAddOnSheet> {
  final _name = TextEditingController();
  final _price = TextEditingController();
  bool _show = true;
  bool _multi = false;
  static const _suggestions = ['Extra shot', 'Oat milk', 'Caramel sauce', 'Ice cream'];

  @override
  void dispose() {
    _name.dispose();
    _price.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final name = _name.text.trim();
    final price = _price.text.trim().isEmpty ? 0.0 : double.tryParse(_price.text.replaceAll(',', '.'));
    final dup = widget.taken.any((t) => t.toLowerCase() == name.toLowerCase());
    final product = widget.productName.isEmpty ? tr(context, 'Product') : widget.productName;
    return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const SheetHeader('Add an add-on', subtitle: 'An optional extra customers can add to this product.', icon: Icons.card_giftcard_rounded, inline: true),
      const SizedBox(height: 16),
      AppTextField(
        label: 'Add-on name',
        controller: _name,
        hint: 'e.g. Extra shot',
        error: dup ? 'This add-on already exists' : null,
        helper: dup ? null : trn(context, '{n}/24 characters', {'n': _name.text.length}),
        onChanged: (s) {
          if (s.length > 24) {
            _name.text = s.substring(0, 24);
            _name.selection = const TextSelection.collapsed(offset: 24);
          }
          setState(() {});
        },
      ),
      const SizedBox(height: 10),
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final s in _suggestions)
          ChoiceChipX(s, selected: name == tr(context, s), onTap: () => setState(() {
                _name.text = tr(context, s);
                _name.selection = TextSelection.collapsed(offset: _name.text.length);
              })),
      ]),
      const SizedBox(height: 14),
      AppTextField(
        label: 'Extra price (USD)',
        controller: _price,
        hint: '0.00',
        prefixText: '+\$ ⌄',
        keyboard: const TextInputType.numberWithOptions(decimal: true),
        helper: name.isEmpty || price == null
            ? 'Leave empty for a free add-on'
            : '$product ${money(widget.basePrice)} + $name = ${money(widget.basePrice + price)}',
        onChanged: (_) => setState(() {}),
      ),
      const SizedBox(height: 14),
      RowsCard(children: [
        _toggle('Show on menu', 'Customers can pick it right away', _show, (v) => setState(() => _show = v)),
        _toggle('Allow more than one', trn(context, 'e.g. 2× {name} on one item', {'name': name.isEmpty ? tr(context, 'Caramel sauce') : name}), _multi,
            (v) => setState(() => _multi = v)),
      ]),
      const SizedBox(height: 16),
      AppButton(
        label: 'Add add-on',
        onPressed: name.isEmpty || dup || price == null || price < 0
            ? null
            : () => Navigator.pop(context, (ProductAddOn(name, double.parse(price.toStringAsFixed(2))), _show)),
      ),
      const SizedBox(height: 6),
      SheetTextButton('Cancel', onTap: () => Navigator.pop(context)),
    ]);
  }

  Widget _toggle(String title, String sub, bool v, ValueChanged<bool> f) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              T(title, style: AppText.bodyStrong.copyWith(fontSize: 15)),
              const SizedBox(height: 2),
              Text(tr(context, sub), style: AppText.caption.copyWith(fontWeight: FontWeight.w400)),
            ]),
          ),
          AppSwitch(value: v, onChanged: f),
        ]),
      );
}
