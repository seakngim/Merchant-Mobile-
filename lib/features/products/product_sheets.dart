import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/i18n/tr.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/common.dart';
import '../../data/merchant_store.dart';
import '../../data/models.dart';
import 'product_widgets.dart';

/// Product action sheets (Figma PM5 Change price · PM6 Update stock ·
/// PM7 Product status · PM8 Delete product — all "· Card" sheets).

// ── Radio rows (PM7 / PM3 status card) ───────────────────────────
class RadioOption {
  const RadioOption(this.label, this.sub);
  final String label, sub;
}

/// Grouped card of radio rows, radio on the left (Figma PM7 / PM3 "STATUS").
class RadioRowsCard extends StatelessWidget {
  const RadioRowsCard({super.key, required this.options, required this.selected, required this.onSelected});
  final List<RadioOption> options;
  final int selected;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) => RowsCard(children: [
        for (var i = 0; i < options.length; i++)
          InkWell(
            onTap: () => onSelected(i),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(children: [
                _Radio(on: i == selected),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(tr(context, options[i].label), style: AppText.bodyStrong.copyWith(fontSize: 15)),
                    const SizedBox(height: 2),
                    Text(tr(context, options[i].sub), style: AppText.caption.copyWith(fontWeight: FontWeight.w400)),
                  ]),
                ),
              ]),
            ),
          ),
      ]);
}

class _Radio extends StatelessWidget {
  const _Radio({required this.on});
  final bool on;

  @override
  Widget build(BuildContext context) => Container(
        width: 20,
        height: 20,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: on ? AppColors.actionPrimary : AppColors.bgCanvas,
          border: Border.all(color: on ? AppColors.actionPrimary : AppColors.borderStrong, width: on ? 2 : 1.5),
        ),
        child: on ? Container(width: 8, height: 8, decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle)) : null,
      );
}

/// Segmented control (PM6 Add / Remove / Set exact).
class Segmented extends StatelessWidget {
  const Segmented({super.key, required this.labels, required this.selected, required this.onSelected});
  final List<String> labels;
  final int selected;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(color: AppColors.bgMuted, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.borderDefault)),
        child: Row(children: [
          for (var i = 0; i < labels.length; i++)
            Expanded(
              child: GestureDetector(
                onTap: () => onSelected(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  height: 34,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: i == selected ? AppColors.bgCanvas : Colors.transparent,
                    borderRadius: BorderRadius.circular(9),
                    boxShadow: i == selected ? const [BoxShadow(color: Color(0x140F172A), blurRadius: 4, offset: Offset(0, 1))] : null,
                  ),
                  child: Text(tr(context, labels[i]),
                      style: AppText.label.copyWith(color: i == selected ? AppColors.textPrimary : AppColors.textSecondary)),
                ),
              ),
            ),
        ]),
      );
}

/// Outline chip used for amounts (−$0.10, +12 …): red tint when selected.
class AmountChip extends StatelessWidget {
  const AmountChip(this.label, {super.key, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Expanded(
        child: Material(
          color: selected ? AppColors.actionPrimarySubtle : AppColors.bgCanvas,
          shape: StadiumBorder(side: BorderSide(color: selected ? AppColors.textLink : AppColors.borderDefault)),
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: onTap,
            child: SizedBox(
              height: 34,
              child: Center(
                child: Text(tr(context, label),
                    style: AppText.label.copyWith(color: selected ? AppColors.textLink : AppColors.textPrimary, fontWeight: FontWeight.w500)),
              ),
            ),
          ),
        ),
      );
}

// ── PM5 Change price ──────────────────────────────────────────────
Future<void> showChangePriceSheet(BuildContext context, Product p) async {
  final newPrice = await showCardSheet<double>(context, scroll: true, builder: (_) => _PriceSheet(p));
  if (newPrice == null || !context.mounted || newPrice == p.price) return;
  final old = p.price;
  MerchantStore.instance.updateProduct(p, (x) => x.price = newPrice);
  showToast(context, trn(context, 'Price updated · {a} → {b}', {'a': money(old), 'b': money(newPrice)}));
}

class _PriceSheet extends StatefulWidget {
  const _PriceSheet(this.p);
  final Product p;
  @override
  State<_PriceSheet> createState() => _PriceSheetState();
}

class _PriceSheetState extends State<_PriceSheet> {
  late final _c = TextEditingController(text: widget.p.price.toStringAsFixed(2));
  int _chip = -1;
  static const _steps = [-0.10, 0.10, 0.30, 0.50];

  double? get _value {
    final v = double.tryParse(_c.text.replaceAll(',', '.'));
    return v == null || v <= 0 ? null : double.parse(v.toStringAsFixed(2));
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.p;
    final v = _value;
    final cost = productCost(p);
    final profit = (v ?? p.price) - cost;
    final promo = p.category == 'Pastries';
    return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SheetHeader('Change price', subtitle: trn(context, '{name} · now {price}', {'name': p.name, 'price': money(p.price)})),
      const SizedBox(height: 16),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
        decoration: BoxDecoration(
          color: AppColors.bgCanvas,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: v == null ? AppColors.danger : AppColors.actionPrimary, width: 1.5),
        ),
        child: Row(children: [
          Text('\$', style: AppText.display.copyWith(color: AppColors.textSecondary)),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: _c,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
              onChanged: (_) => setState(() => _chip = -1),
              style: AppText.display.copyWith(fontSize: 34),
              decoration: const InputDecoration(
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                fillColor: Colors.transparent,
                contentPadding: EdgeInsets.symmetric(vertical: 10),
              ),
            ),
          ),
        ]),
      ),
      const SizedBox(height: 12),
      Row(children: [
        for (var i = 0; i < _steps.length; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          AmountChip('${_steps[i] < 0 ? '−' : '+'}\$${_steps[i].abs().toStringAsFixed(2)}', selected: _chip == i, onTap: () {
            final base = p.price + _steps[i];
            if (base <= 0) return;
            setState(() {
              _chip = i;
              _c.text = base.toStringAsFixed(2);
            });
          }),
        ],
      ]),
      const SizedBox(height: 14),
      Container(
        decoration: BoxDecoration(color: AppColors.bgSubtle, borderRadius: BorderRadius.circular(14)),
        child: Column(children: [
          KeyValueRow('Compare-at price', p.oldPrice == null ? '—' : money(p.oldPrice!), bold: true),
          const Divider(height: 1),
          KeyValueRow('Cost per item', money(cost), bold: true),
          const Divider(height: 1),
          KeyValueRow('New profit per item',
              trn(context, '{profit} · {pct}% margin', {'profit': money(profit), 'pct': marginPct(v ?? p.price, cost)}),
              valueColor: profit > 0 ? AppColors.success : AppColors.danger, bold: true),
        ]),
      ),
      const SizedBox(height: 12),
      TipBox(
        promo
            ? trn(context, 'Customers see the new price right away. Orders already placed keep {old}. Your 10% pastry deal becomes {deal}.',
                {'old': money(p.price), 'deal': money((v ?? p.price) * 0.9)})
            : trn(context, 'Customers see the new price right away. Orders already placed keep {old}.', {'old': money(p.price)}),
        translate: false,
      ),
      const SizedBox(height: 16),
      AppButton(
        label: v == null ? 'Enter a price' : trn(context, 'Save price · {price}', {'price': money(v)}),
        onPressed: v == null ? null : () => Navigator.pop(context, v),
      ),
      const SizedBox(height: 6),
      SheetTextButton('Cancel', onTap: () => Navigator.pop(context)),
    ]);
  }
}

// ── PM6 Update stock ──────────────────────────────────────────────
Future<void> showUpdateStockSheet(BuildContext context, Product p) async {
  final newStock = await showCardSheet<int>(context, scroll: true, builder: (_) => _StockSheet(p));
  if (newStock == null || !context.mounted) return;
  final old = p.stock;
  untrackedStock.remove(p.id);
  MerchantStore.instance.setStock(p.id, newStock);
  showToast(context, trn(context, 'Stock updated · {a} → {b}', {'a': old, 'b': newStock}));
}

class _StockSheet extends StatefulWidget {
  const _StockSheet(this.p);
  final Product p;
  @override
  State<_StockSheet> createState() => _StockSheetState();
}

class _StockSheetState extends State<_StockSheet> {
  int _mode = 0; // 0 add · 1 remove · 2 set exact
  late int _amount = 12;
  int _chip = 0;
  int _reason = 0;
  bool _custom = false;
  final _customC = TextEditingController();

  static const _quick = [12, 24, 40];
  static const _addReasons = ['Fresh batch', 'Delivery', 'Correction'];
  static const _removeReasons = ['Damaged', 'Sold in store', 'Correction'];

  @override
  void dispose() {
    _customC.dispose();
    super.dispose();
  }

  int get _result {
    final s = widget.p.stock;
    return switch (_mode) {
      0 => s + _amount,
      1 => s - _amount < 0 ? 0 : s - _amount,
      _ => _amount,
    };
  }

  void _setAmount(int v) {
    final lo = _mode == 2 ? 0 : 1;
    setState(() => _amount = v < lo ? lo : (v > 9999 ? 9999 : v));
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.p;
    final sign = _mode == 0 ? '+' : (_mode == 1 ? '−' : '');
    final reasons = _mode == 1 ? _removeReasons : _addReasons;
    final cta = switch (_mode) {
      0 => trn(context, 'Add {n} to stock', {'n': _amount}),
      1 => trn(context, 'Remove {n} from stock', {'n': _amount}),
      _ => trn(context, 'Set stock to {n}', {'n': _amount}),
    };
    return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SheetHeader('Update stock', subtitle: trn(context, '{name} · {n} in stock', {'name': p.name, 'n': p.stock})),
      const SizedBox(height: 16),
      Segmented(
        labels: const ['Add', 'Remove', 'Set exact'],
        selected: _mode,
        onSelected: (i) => setState(() {
          _mode = i;
          _reason = 0;
          if (i == 2) {
            _amount = p.stock;
            _chip = -1;
          } else if (_amount < 1) {
            _amount = 1;
          }
        }),
      ),
      const SizedBox(height: 16),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        _RoundBtn(Icons.remove_rounded, 'Decrease', () => setState(() {
              _chip = -1;
              _setAmount(_amount - 1);
            })),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 96),
            child: Text('$sign$_amount', textAlign: TextAlign.center, style: AppText.display.copyWith(fontSize: 40, height: 1.1)),
          ),
        ),
        _RoundBtn(Icons.add_rounded, 'Increase', () => setState(() {
              _chip = -1;
              _setAmount(_amount + 1);
            })),
      ]),
      const SizedBox(height: 14),
      Row(children: [
        for (var i = 0; i < _quick.length; i++) ...[
          AmountChip('${_mode == 2 ? '' : sign}${_quick[i]}', selected: !_custom && _chip == i, onTap: () => setState(() {
                _custom = false;
                _chip = i;
                _amount = _quick[i];
              })),
          const SizedBox(width: 8),
        ],
        AmountChip('Custom', selected: _custom, onTap: () => setState(() {
              _custom = true;
              _customC.text = '$_amount';
            })),
      ]),
      if (_custom) ...[
        const SizedBox(height: 10),
        AppTextField(
          label: 'Quantity',
          controller: _customC,
          keyboard: TextInputType.number,
          onChanged: (s) {
            final n = int.tryParse(s);
            if (n != null) _setAmount(n);
          },
        ),
      ],
      if (_mode != 2) ...[
        const SizedBox(height: 16),
        GroupLabel(tr(context, 'REASON')),
        const SizedBox(height: 8),
        Row(children: [
          for (var i = 0; i < reasons.length; i++) ...[
            if (i > 0) const SizedBox(width: 8),
            AmountChip(reasons[i], selected: _reason == i, onTap: () => setState(() => _reason = i)),
          ],
        ]),
      ],
      const SizedBox(height: 14),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(color: AppColors.successBg, borderRadius: BorderRadius.circular(12)),
        child: Row(children: [
          Expanded(child: T('After update', style: AppText.body.copyWith(color: AppColors.success))),
          Text(trn(context, '{a} → {b} in stock', {'a': p.stock, 'b': _result}),
              style: AppText.title.copyWith(color: AppColors.success, fontWeight: FontWeight.w800)),
        ]),
      ),
      const SizedBox(height: 16),
      AppButton(label: cta, onPressed: () => Navigator.pop(context, _result)),
      const SizedBox(height: 6),
      SheetTextButton('Cancel', onTap: () => Navigator.pop(context)),
    ]);
  }
}

class _RoundBtn extends StatelessWidget {
  const _RoundBtn(this.icon, this.tip, this.onTap);
  final IconData icon;
  final String tip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Tooltip(
        message: tr(context, tip),
        child: Material(
          color: AppColors.bgMuted,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: SizedBox(width: 48, height: 48, child: Icon(icon, size: 24, color: AppColors.textPrimary)),
          ),
        ),
      );
}

// ── PM7 Product status ────────────────────────────────────────────
const statusOptions = [
  RadioOption('Active', 'Customers can order it now'),
  RadioOption('Sold out today', 'Shown greyed out · back automatically tomorrow 08:00'),
  RadioOption('Hidden', 'Removed from your menu until you show it again'),
  RadioOption('Scheduled', 'Goes live at a time you pick'),
];

int statusIndex(Product p) {
  if (scheduledProducts.contains(p.id)) return 3;
  if (p.status == ProductStatus.hidden || p.draft) return 2;
  if (p.soldOut) return 1;
  return 0;
}

/// Applies a PM7 choice (0 active · 1 sold out today · 2 hidden · 3 scheduled).
void applyStatus(Product p, int i) {
  switch (i) {
    case 0:
      setAvailable(p, true);
      return;
    case 1:
      p.status = ProductStatus.soldOut;
      scheduledProducts.remove(p.id);
    case 2:
      p.status = ProductStatus.hidden;
      scheduledProducts.remove(p.id);
    default:
      p.status = ProductStatus.hidden;
      scheduledProducts.add(p.id);
  }
  p.draft = false;
  MerchantStore.instance.touch();
}

Future<void> showProductStatusSheet(BuildContext context, Product p) async {
  final i = await showCardSheet<int>(context, scroll: true, builder: (_) => _StatusSheet(p));
  if (i == null || !context.mounted || i == statusIndex(p)) return;
  applyStatus(p, i);
  showToast(context, trn(context, 'Status changed · {s}', {'s': tr(context, statusOptions[i].label)}));
}

class _StatusSheet extends StatefulWidget {
  const _StatusSheet(this.p);
  final Product p;
  @override
  State<_StatusSheet> createState() => _StatusSheetState();
}

class _StatusSheetState extends State<_StatusSheet> {
  late int _sel = statusIndex(widget.p);

  @override
  Widget build(BuildContext context) {
    final current = statusIndex(widget.p);
    final cta = _sel == current
        ? const ['Keep active', 'Keep sold out', 'Keep hidden', 'Keep scheduled'][_sel]
        : const ['Make active', 'Mark sold out today', 'Hide product', 'Schedule product'][_sel];
    return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SheetHeader('Product status', subtitle: trn(context, '{name} · choose what customers see', {'name': widget.p.name})),
      const SizedBox(height: 16),
      RadioRowsCard(options: statusOptions, selected: _sel, onSelected: (i) => setState(() => _sel = i)),
      const SizedBox(height: 16),
      AppButton(label: cta, onPressed: () => Navigator.pop(context, _sel)),
      const SizedBox(height: 6),
      SheetTextButton('Cancel', onTap: () => Navigator.pop(context)),
    ]);
  }
}

// ── PM8 Delete product ────────────────────────────────────────────
/// Returns 'delete', 'hide' or null.
Future<String?> showDeleteProductSheet(BuildContext context, Product p) => showCardSheet<String>(
      context,
      scroll: true,
      builder: (ctx) => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const IconTile(Icons.cancel_outlined, size: 48),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(trn(ctx, 'Delete {name}?', {'name': p.name}), style: AppText.h3.copyWith(fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              T('It disappears from your menu and search. Past orders and reports keep it.',
                  style: AppText.body.copyWith(color: AppColors.textSecondary)),
            ]),
          ),
        ]),
        const SizedBox(height: 14),
        const TipBox('Only out for a while? Mark it Sold out or Hidden instead — you keep its photos, price and reviews.'),
        const SizedBox(height: 16),
        AppButton(label: 'Delete product', onPressed: () => Navigator.pop(ctx, 'delete')),
        const SizedBox(height: 10),
        AppButton(label: 'Hide instead', type: ButtonType.ghost, onPressed: () => Navigator.pop(ctx, 'hide')),
        const SizedBox(height: 6),
        SheetTextButton('Cancel', onTap: () => Navigator.pop(ctx)),
      ]),
    );
