import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/i18n/tr.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/common.dart';
import '../../data/merchant_store.dart';
import '../../data/models.dart';
import '../store/store.dart' show pickPhoto, PhotoTarget, PhotoSource;
import 'product_detail_screen.dart';
import 'product_options_screen.dart';
import 'product_sheets.dart';
import 'product_widgets.dart';

/// PM3 Add product · PM3f filled · PM4 Edit product · MQ1 Add product
/// (+ MQ1a photo sheet, MQ1n New category, PM3x Unsaved product, MQ1s Product added).
class AddProductScreen extends StatefulWidget {
  const AddProductScreen({super.key, this.edit});

  /// Product to edit (PM4); null = add a new one (PM3 / MQ1).
  final Product? edit;

  @override
  State<AddProductScreen> createState() => _AddProductScreenState();
}

class _Photo {
  _Photo(this.emoji, this.tint, [this.asset, this.crop, this.turns = 0]);
  final String emoji;
  final Color tint;
  final String? asset;
  final Rect? crop;
  final int turns;
}

class _AddProductScreenState extends State<AddProductScreen> {
  final _name = TextEditingController();
  final _desc = TextEditingController();
  final _price = TextEditingController();
  final _compare = TextEditingController();
  final _cost = TextEditingController();

  final List<_Photo> _photos = [];
  late final List<String> _categories = [...MerchantStore.instance.categories];
  String? _category;
  bool _track = true;
  int _qty = 20;
  int _lowAt = 5;
  int _status = 0; // 0 active · 1 hidden · 2 scheduled
  List<ProductSize> _sizes = [];
  List<ProductAddOn> _addOns = [];

  bool _dirty = false;
  bool _submitted = false;

  bool get _editing => widget.edit != null;

  @override
  void initState() {
    super.initState();
    final p = widget.edit;
    if (p != null) {
      _name.text = p.name;
      _desc.text = p.description;
      _price.text = p.price.toStringAsFixed(2);
      if (p.oldPrice != null) _compare.text = p.oldPrice!.toStringAsFixed(2);
      _cost.text = productCost(p).toStringAsFixed(2);
      // Load every saved photo (cover first); older products only have the cover.
      if (p.photos.isEmpty) {
        _photos.add(_Photo(p.emoji, p.tint, productAsset(p)));
      } else {
        _photos.addAll([for (final i in p.photos) _Photo(i.emoji, i.tint, i.asset, i.crop, i.turns)]);
      }
      _category = p.category;
      if (!_categories.contains(p.category)) _categories.add(p.category);
      _track = !untrackedStock.contains(p.id);
      _qty = p.stock;
      _lowAt = p.lowStockAt;
      _status = scheduledProducts.contains(p.id) ? 2 : (p.status == ProductStatus.hidden || p.draft ? 1 : 0);
      _sizes = [for (final s in p.sizes) ProductSize(s.name, s.price)];
      _addOns = [];
      for (final a in p.addOns) {
        final copy = ProductAddOn(a.name, a.price);
        if (hiddenAddOns.contains(a)) hiddenAddOns.add(copy);
        _addOns.add(copy);
      }
    }
  }

  @override
  void dispose() {
    for (final c in [_name, _desc, _price, _compare, _cost]) {
      c.dispose();
    }
    super.dispose();
  }

  void _touch([VoidCallback? f]) => setState(() {
        f?.call();
        _dirty = true;
      });

  double? _num(TextEditingController c) {
    final v = double.tryParse(c.text.trim().replaceAll(',', '.'));
    return v == null ? null : double.parse(v.toStringAsFixed(2));
  }

  // ── Validation ──────────────────────────────────────────────────
  String? get _nameError => _submitted && _name.text.trim().isEmpty ? 'Enter a product name' : null;
  String? get _categoryError => _submitted && _category == null ? 'Pick a category' : null;
  String? get _priceError {
    if (!_submitted) return null;
    final v = _num(_price);
    return v == null || v <= 0 ? 'Enter a price above \$0' : null;
  }

  String? get _compareError {
    if (!_submitted || _compare.text.trim().isEmpty) return null;
    final c = _num(_compare), p = _num(_price);
    if (c == null) return 'Enter a valid price';
    return p != null && c <= p ? 'Must be higher than the price' : null;
  }

  bool get _valid => _nameError == null && _categoryError == null && _priceError == null && _compareError == null;

  // ── Save ────────────────────────────────────────────────────────
  void _apply(Product p, {required bool draft}) {
    final cover = _photos.isEmpty ? null : _photos.first;
    p
      ..name = _name.text.trim().isEmpty ? tr(context, 'Untitled product') : _name.text.trim()
      ..category = _category ?? (_categories.isEmpty ? 'Pastries' : _categories.first)
      ..description = _desc.text.trim()
      ..price = _num(_price) ?? p.price
      ..oldPrice = _compare.text.trim().isEmpty ? null : _num(_compare)
      ..stock = _track ? _qty : (p.stock == 0 ? p.maxStock : p.stock)
      ..lowStockAt = _lowAt
      ..sizes = _sizes
      ..addOns = _addOns
      ..draft = draft
      ..status = draft || _status != 0 ? ProductStatus.hidden : (_track && _qty == 0 ? ProductStatus.soldOut : ProductStatus.active);
    if (_qty > p.maxStock) p.maxStock = _qty;
    // Save ALL photos in their order; the first one is the cover.
    p.photos = [for (final ph in _photos) ProductImage(ph.emoji, ph.tint, ph.asset, ph.crop, ph.turns)];
    if (cover != null) {
      p
        ..emoji = cover.emoji
        ..tint = cover.tint
        ..asset = cover.asset;
    }
    final cost = _num(_cost);
    if (cost != null) productCosts[p.id] = cost;
    _track ? untrackedStock.remove(p.id) : untrackedStock.add(p.id);
    _status == 2 && !draft ? scheduledProducts.add(p.id) : scheduledProducts.remove(p.id);
  }

  Product _newProduct() => Product(
        id: 'p${DateTime.now().millisecondsSinceEpoch}',
        name: '',
        category: _category ?? 'Pastries',
        price: 0,
        stock: 0,
        emoji: categoryEmoji(_category),
        tint: photoTints.first,
      );

  void _publish() {
    setState(() => _submitted = true);
    if (!_valid) {
      showToast(context, 'Check the highlighted fields', icon: Icons.error_outline_rounded);
      return;
    }
    final store = MerchantStore.instance;
    final e = widget.edit;
    if (e != null) {
      store.updateProduct(e, (p) => _apply(p, draft: false));
      showToast(context, 'Changes saved');
      Navigator.pop(context);
      return;
    }
    final p = _newProduct();
    _apply(p, draft: false);
    store.addProduct(p);
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => ProductAddedScreen(productId: p.id)));
  }

  void _saveDraft() {
    final store = MerchantStore.instance;
    final e = widget.edit;
    if (e != null) {
      store.updateProduct(e, (p) => _apply(p, draft: true));
    } else {
      final p = _newProduct();
      _apply(p, draft: true);
      store.addProduct(p);
    }
    showToast(context, 'Product saved as draft');
    Navigator.pop(context);
  }

  // ── Leaving with changes (PM3x) ─────────────────────────────────
  Future<void> _confirmLeave() async {
    final r = await showCardSheet<String>(
      context,
      builder: (ctx) => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const IconTile(Icons.lock_outline_rounded, size: 48),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              T('Leave without saving?', style: AppText.h3.copyWith(fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              T(_editing ? 'Your changes to this product will be lost. Save it as a draft to finish later.'
                      : 'This product isn’t on your menu yet. Save it as a draft to finish later.',
                  style: AppText.body.copyWith(color: AppColors.textSecondary)),
            ]),
          ),
        ]),
        const SizedBox(height: 16),
        AppButton(label: 'Save draft', onPressed: () => Navigator.pop(ctx, 'draft')),
        const SizedBox(height: 6),
        SheetTextButton('Discard', onTap: () => Navigator.pop(ctx, 'discard')),
        SheetTextButton('Keep editing', color: AppColors.textSecondary, onTap: () => Navigator.pop(ctx)),
      ]),
    );
    if (!mounted) return;
    if (r == 'draft') _saveDraft();
    if (r == 'discard') Navigator.pop(context);
  }

  // ── Photos (MQ1a) ───────────────────────────────────────────────
  /// Camera / gallery / files sheet. [replace] = index of the photo being
  /// replaced (changes the title), null when adding a new one.
  Future<PhotoSource?> _chooseSource({int? replace}) => showCardSheet<PhotoSource>(
        context,
        scroll: true,
        builder: (ctx) => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SheetHeader(
            replace == null ? 'Add product photo' : (replace == 0 ? 'Replace cover photo' : 'Replace photo'),
            subtitle: replace == null
                ? 'Square · min 800×800 px · JPG or PNG, max 10 MB'
                : 'Choose a new photo — it keeps the same spot',
            icon: Icons.photo_camera_outlined,
          ),
          const SizedBox(height: 16),
          RowsCard(children: [
            _SourceRow(icon: Icons.photo_camera_outlined, title: 'Take photo', sub: 'Use your camera · hold steady, good light', onTap: () => Navigator.pop(ctx, PhotoSource.camera)),
            _SourceRow(icon: Icons.image_outlined, title: 'Choose from gallery', sub: 'Pick from Recents, Albums or Favourites', onTap: () => Navigator.pop(ctx, PhotoSource.gallery)),
            _SourceRow(icon: Icons.folder_outlined, title: 'Import from files', sub: 'Browse Files, Google Drive or iCloud', onTap: () => Navigator.pop(ctx, PhotoSource.files)),
          ]),
          const SizedBox(height: 14),
          const TipBox('Tip: centre the product on a plain, light background. We’ll crop it to a square for you.'),
          const SizedBox(height: 8),
          SheetTextButton('Cancel', onTap: () => Navigator.pop(ctx)),
        ]),
      );

  Future<void> _addPhoto() async {
    if (_photos.length >= 5) {
      showToast(context, 'You can add up to 5 photos', icon: Icons.info_outline_rounded);
      return;
    }
    final src = await _chooseSource();
    if (src == null || !mounted) return;
    final p = await pickPhoto(context, target: PhotoTarget.product, source: src);
    if (p == null || !mounted) return;
    _touch(() => _photos.add(_Photo(p.emoji, p.tint, p.asset, p.crop, p.turns)));
    showToast(context, _photos.length == 1 ? 'Cover photo added' : 'Photo added');
  }

  /// Picks a new photo (camera / gallery / files → crop) and puts it in the
  /// same slot, so the cover stays the cover. Backing out changes nothing.
  Future<void> _replacePhoto(int i) async {
    final src = await _chooseSource(replace: i);
    if (src == null || !mounted) return;
    final p = await pickPhoto(context, target: PhotoTarget.product, source: src);
    if (p == null || !mounted || i >= _photos.length) return;
    final old = _photos[i];
    _touch(() => _photos[i] = _Photo(p.emoji, p.tint, p.asset, p.crop, p.turns));
    showToast(context, 'Photo replaced', action: 'Undo', onAction: () {
      if (mounted && i < _photos.length) _touch(() => _photos[i] = old);
    });
  }

  /// Removes the photo; the next one becomes the cover. Undo puts it back.
  void _removePhoto(int i) {
    final old = _photos[i];
    final wasCover = i == 0;
    _touch(() => _photos.removeAt(i));
    showToast(context, wasCover ? 'Cover photo removed' : 'Photo removed', icon: Icons.delete_outline_rounded, action: 'Undo',
        onAction: () {
      if (mounted && _photos.length < 5) _touch(() => _photos.insert(i.clamp(0, _photos.length), old));
    });
  }

  Future<void> _photoActions(int i) async {
    final r = await showCardSheet<String>(
      context,
      builder: (ctx) => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SheetHeader(i == 0 ? 'Cover photo' : 'Photo'),
        const SizedBox(height: 12),
        RowsCard(children: [
          if (i != 0) _SourceRow(icon: Icons.star_outline_rounded, title: 'Make cover photo', onTap: () => Navigator.pop(ctx, 'cover')),
          _SourceRow(icon: Icons.photo_camera_outlined, title: 'Replace photo', onTap: () => Navigator.pop(ctx, 'replace')),
          _SourceRow(icon: Icons.delete_outline_rounded, title: 'Remove photo', danger: true, onTap: () => Navigator.pop(ctx, 'remove')),
        ]),
        const SizedBox(height: 6),
        SheetTextButton('Cancel', onTap: () => Navigator.pop(ctx)),
      ]),
    );
    if (!mounted || r == null) return;
    switch (r) {
      case 'cover':
        _touch(() => _photos.insert(0, _photos.removeAt(i)));
        showToast(context, 'Cover photo updated');
      case 'replace':
        await _replacePhoto(i);
      case 'remove':
        _removePhoto(i);
    }
  }

  // ── Category (MQ1n) ─────────────────────────────────────────────
  Future<void> _newCategory() async {
    final name = await showCardSheet<String>(context, scroll: true, builder: (_) => const _NewCategorySheet());
    if (name == null || !mounted) return;
    _touch(() {
      if (!_categories.contains(name)) _categories.add(name);
      _category = name;
    });
    showToast(context, trn(context, 'Category “{name}” added', {'name': name}));
  }

  // ── Options (MQ5 / MQ6) ─────────────────────────────────────────
  Future<void> _openSizes() async {
    final r = await Navigator.push<List<ProductSize>>(
      context,
      MaterialPageRoute(builder: (_) => ProductSizesScreen(sizes: _sizes, basePrice: _num(_price) ?? 0)),
    );
    if (r != null && mounted) _touch(() => _sizes = r);
  }

  Future<void> _openAddOns() async {
    final r = await Navigator.push<List<ProductAddOn>>(
      context,
      MaterialPageRoute(builder: (_) => ProductAddOnsScreen(addOns: _addOns, productName: _name.text.trim(), basePrice: _num(_price) ?? 0)),
    );
    if (r != null && mounted) _touch(() => _addOns = r);
  }

  // ── Build ───────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final price = _num(_price);
    final cost = _num(_cost);
    return PopScope(
      canPop: !_dirty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmLeave();
      },
      child: Scaffold(
        backgroundColor: AppColors.bgMuted,
        appBar: MerchantBar(
          _editing ? 'Edit product' : 'Add product',
          actions: [
            if (!_editing || widget.edit!.draft)
              TextButton(
                onPressed: _saveDraft,
                child: T('Draft', style: AppText.bodyStrong.copyWith(color: AppColors.textLink)),
              ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          children: [
            GroupLabel(trn(context, 'PHOTOS · {n} / 5', {'n': _photos.length})),
            const SizedBox(height: 8),
            _photosRow(),
            const SizedBox(height: 16),
            GroupLabel(tr(context, 'BASICS')),
            const SizedBox(height: 8),
            AppTextField(
              label: 'Product name',
              controller: _name,
              hint: 'e.g. Almond croissant',
              error: _nameError,
              helper: _nameError == null ? '${_name.text.length}/40' : null,
              onChanged: (s) {
                if (s.length > 40) {
                  _name.text = s.substring(0, 40);
                  _name.selection = const TextSelection.collapsed(offset: 40);
                }
                _touch();
              },
            ),
            const SizedBox(height: 12),
            T('Category', style: AppText.label.copyWith(color: AppColors.textBody, fontWeight: FontWeight.w500)),
            const SizedBox(height: 6),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final c in _categories) ChoiceChipX(c, selected: _category == c, onTap: () => _touch(() => _category = c)),
              ChoiceChipX('+ New', selected: false, accent: true, onTap: _newCategory),
            ]),
            if (_categoryError != null) ...[
              const SizedBox(height: 6),
              T(_categoryError!, style: AppText.caption.copyWith(color: AppColors.danger)),
            ],
            const SizedBox(height: 12),
            AppTextField(
              label: 'Description',
              controller: _desc,
              hint: 'What makes it special? Ingredients, size, allergens…',
              maxLines: 3,
              helper: '${_desc.text.length}/160',
              onChanged: (s) {
                if (s.length > 160) {
                  _desc.text = s.substring(0, 160);
                  _desc.selection = const TextSelection.collapsed(offset: 160);
                }
                _touch();
              },
            ),
            const SizedBox(height: 16),
            GroupLabel(tr(context, 'PRICE')),
            const SizedBox(height: 8),
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  _LabelAside(label: 'Price', aside: 'Required'),
                  _MoneyField(controller: _price, hint: '0.00', error: _priceError, onChanged: () => _touch()),
                ]),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  _LabelAside(label: 'Compare-at'),
                  _MoneyField(controller: _compare, hint: tr(context, 'Optional'), error: _compareError, onChanged: () => _touch()),
                ]),
              ),
            ]),
            const SizedBox(height: 12),
            _LabelAside(label: 'Cost per item'),
            _MoneyField(controller: _cost, hint: tr(context, 'Optional'), onChanged: () => _touch()),
            if (price != null && price > 0 && cost != null) ...[
              const SizedBox(height: 6),
              Text(
                trn(context, 'Profit {v} per item · {pct}% margin', {'v': money(price - cost), 'pct': marginPct(price, cost)}),
                style: AppText.caption.copyWith(fontSize: 11, fontWeight: FontWeight.w400, color: price > cost ? AppColors.success : AppColors.danger),
              ),
            ],
            const SizedBox(height: 16),
            GroupLabel(tr(context, 'STOCK')),
            const SizedBox(height: 8),
            RowsCard(children: [
              _SettingRow(
                title: 'Track stock',
                sub: 'Off = always available (made to order)',
                trailing: AppSwitch(value: _track, onChanged: (v) => _touch(() => _track = v)),
              ),
              if (_track) ...[
                _SettingRow(
                  title: 'Quantity in stock',
                  sub: 'Units ready to sell now',
                  trailing: QtyStepper(value: _qty, onChanged: (v) => _touch(() => _qty = v)),
                ),
                _SettingRow(
                  title: 'Low-stock alert',
                  sub: 'Notify me at this number',
                  trailing: QtyStepper(value: _lowAt, min: 1, max: 99, onChanged: (v) => _touch(() => _lowAt = v)),
                ),
              ],
            ]),
            const SizedBox(height: 16),
            GroupLabel(tr(context, 'STATUS')),
            const SizedBox(height: 8),
            RadioRowsCard(
              options: const [
                RadioOption('Active', 'Customers can order it now'),
                RadioOption('Hidden', 'Saved, but not shown to customers'),
                RadioOption('Scheduled', 'Show from a date and time you pick'),
              ],
              selected: _status,
              onSelected: (i) => _touch(() => _status = i),
            ),
            const SizedBox(height: 16),
            GroupLabel(tr(context, 'OPTIONS')),
            const SizedBox(height: 8),
            RowsCard(children: [
              _OptionRow(
                title: 'Sizes',
                value: _sizes.isEmpty ? tr(context, 'None') : trn(context, '{n} sizes', {'n': _sizes.length}),
                onTap: _openSizes,
              ),
              _OptionRow(
                title: 'Add-ons',
                value: _addOns.isEmpty
                    ? tr(context, 'None')
                    : (_addOns.length == 1 ? tr(context, '1 add-on') : trn(context, '{n} add-ons', {'n': _addOns.length})),
                onTap: _openAddOns,
              ),
            ]),
          ],
        ),
        bottomNavigationBar: ProductBottomBar(
          child: AppButton(label: _editing ? 'Save changes' : 'Publish product', onPressed: _publish),
        ),
      ),
    );
  }

  Widget _photosRow() => SizedBox(
        height: 96,
        child: ListView(
          scrollDirection: Axis.horizontal,
          children: [
            for (var i = 0; i < _photos.length; i++) ...[
              GestureDetector(
                onTap: () => _photoActions(i),
                child: Stack(children: [
                  ProductPhoto(emoji: _photos[i].emoji, tint: _photos[i].tint, asset: _photos[i].asset, crop: _photos[i].crop, turns: _photos[i].turns, size: 96, radius: 14),
                  if (i == 0)
                    Positioned(
                      left: 6,
                      top: 6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(color: AppColors.bgInverse, borderRadius: BorderRadius.circular(6)),
                        child: Text(tr(context, 'COVER'), style: AppText.overline.copyWith(color: Colors.white, fontSize: 11, letterSpacing: 0.4)),
                      ),
                    ),
                ]),
              ),
              const SizedBox(width: 10),
            ],
            if (_photos.length < 5)
              SizedBox(
                width: 96,
                height: 96,
                child: DashedBox(
                  color: _photos.isEmpty ? AppColors.actionPrimary : AppColors.textDisabled,
                  fill: _photos.isEmpty ? AppColors.actionPrimarySubtle : AppColors.bgCanvas,
                  onTap: _addPhoto,
                  child: Center(
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      Icon(Icons.photo_camera_outlined, size: 22, color: AppColors.textLink),
                      const SizedBox(height: 4),
                      T('Add photo', style: AppText.overline.copyWith(color: AppColors.textLink, letterSpacing: 0, fontWeight: FontWeight.w600)),
                    ]),
                  ),
                ),
              ),
            if (_photos.isEmpty) ...[
              const SizedBox(width: 12),
              SizedBox(
                width: 220,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
                  T('Product photo', style: AppText.title),
                  const SizedBox(height: 4),
                  T('Square, at least 800×800 px. Good light and a plain background sell more.', style: AppText.caption.copyWith(fontWeight: FontWeight.w400), maxLines: 3),
                ]),
              ),
            ],
          ],
        ),
      );
}

// ── Form pieces ───────────────────────────────────────────────────
class _LabelAside extends StatelessWidget {
  const _LabelAside({required this.label, this.aside});
  final String label;
  final String? aside;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(left: 2, bottom: 6),
        child: Row(children: [
          Expanded(child: T(label, style: AppText.label.copyWith(color: AppColors.textBody, fontWeight: FontWeight.w500))),
          if (aside != null) T(aside!, style: AppText.caption.copyWith(fontSize: 11, color: AppColors.textDisabled)),
        ]),
      );
}

class _MoneyField extends StatelessWidget {
  const _MoneyField({required this.controller, required this.hint, required this.onChanged, this.error});
  final TextEditingController controller;
  final String hint; // translated
  final String? error;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) => TextField(
        controller: controller,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
        onChanged: (_) => onChanged(),
        style: AppText.bodyLarge.copyWith(color: AppColors.textPrimary, fontWeight: FontWeight.w500),
        decoration: InputDecoration(
          hintText: hint,
          // Always-visible "$" (prefixText only shows while focused).
          prefixIcon: Padding(
            padding: const EdgeInsets.only(left: 14, right: 6),
            child: Text('\$', style: AppText.bodyLarge.copyWith(color: AppColors.textSecondary)),
          ),
          prefixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
          errorText: error == null ? null : tr(context, error!),
          errorMaxLines: 2,
          fillColor: error != null ? AppColors.dangerBg : AppColors.bgCanvas,
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        ),
      );
}

class _SettingRow extends StatelessWidget {
  const _SettingRow({required this.title, required this.sub, required this.trailing});
  final String title, sub;
  final Widget trailing;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              T(title, style: AppText.bodyStrong.copyWith(fontSize: 15)),
              const SizedBox(height: 2),
              T(sub, style: AppText.caption.copyWith(fontWeight: FontWeight.w400)),
            ]),
          ),
          const SizedBox(width: 10),
          trailing,
        ]),
      );
}

class _OptionRow extends StatelessWidget {
  const _OptionRow({required this.title, required this.value, required this.onTap});
  final String title, value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          child: Row(children: [
            Expanded(child: T(title, style: AppText.bodyStrong.copyWith(fontSize: 15))),
            Text(value, style: AppText.label.copyWith(color: AppColors.textSecondary, fontWeight: FontWeight.w400)),
            const SizedBox(width: 6),
            Icon(Icons.chevron_right_rounded, size: 18, color: AppColors.textSecondary),
          ]),
        ),
      );
}

class _SourceRow extends StatelessWidget {
  const _SourceRow({required this.icon, required this.title, required this.onTap, this.sub, this.danger = false});
  final IconData icon;
  final String title;
  final String? sub;
  final VoidCallback onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(children: [
            IconTile(icon, size: 40),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                T(title, style: AppText.title.copyWith(color: danger ? AppColors.textLink : AppColors.textPrimary)),
                if (sub != null) ...[
                  const SizedBox(height: 2),
                  T(sub!, style: AppText.caption.copyWith(fontWeight: FontWeight.w400)),
                ],
              ]),
            ),
            Icon(Icons.chevron_right_rounded, size: 18, color: AppColors.textSecondary),
          ]),
        ),
      );
}

// ── MQ1n New category sheet ───────────────────────────────────────
class _NewCategorySheet extends StatefulWidget {
  const _NewCategorySheet();
  @override
  State<_NewCategorySheet> createState() => _NewCategorySheetState();
}

class _NewCategorySheetState extends State<_NewCategorySheet> {
  final _c = TextEditingController();
  bool _show = true;
  static const _suggestions = ['Sandwiches', 'Salads', 'Breakfast', 'Desserts', 'Seasonal'];

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final name = _c.text.trim();
    final exists = MerchantStore.instance.categories.any((c) => c.toLowerCase() == name.toLowerCase());
    return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const SheetHeader('New category', subtitle: 'Group products into menu sections customers can browse.', icon: Icons.description_outlined),
      const SizedBox(height: 16),
      AppTextField(
        label: 'Category name',
        controller: _c,
        hint: 'e.g. Sandwiches',
        error: exists ? 'You already have this category' : null,
        helper: exists ? null : trn(context, '{n}/30 · Shown as a section in the customer app', {'n': _c.text.length}),
        onChanged: (s) {
          if (s.length > 30) {
            _c.text = s.substring(0, 30);
            _c.selection = const TextSelection.collapsed(offset: 30);
          }
          setState(() {});
        },
      ),
      const SizedBox(height: 14),
      GroupLabel(tr(context, 'SUGGESTIONS'), color: AppColors.textDisabled),
      const SizedBox(height: 8),
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final s in _suggestions)
          ChoiceChipX(s, selected: name == tr(context, s), onTap: () => setState(() {
                _c.text = tr(context, s);
                _c.selection = TextSelection.collapsed(offset: _c.text.length);
              })),
      ]),
      const SizedBox(height: 14),
      Container(
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.borderDefault)),
        child: _SettingRow(
          title: 'Show on menu',
          sub: 'Turn off to hide it until products are ready',
          trailing: AppSwitch(value: _show, onChanged: (v) => setState(() => _show = v)),
        ),
      ),
      const SizedBox(height: 16),
      AppButton(label: 'Add category', onPressed: name.isEmpty || exists ? null : () => Navigator.pop(context, name)),
      const SizedBox(height: 6),
      SheetTextButton('Cancel', onTap: () => Navigator.pop(context)),
    ]);
  }
}

// ── MQ1s Product added ────────────────────────────────────────────
class ProductAddedScreen extends StatelessWidget {
  const ProductAddedScreen({super.key, required this.productId});
  final String productId;

  @override
  Widget build(BuildContext context) {
    final p = MerchantStore.instance.product(productId);
    final live = p != null && p.status == ProductStatus.active && !p.draft;
    return Scaffold(
      backgroundColor: AppColors.bgMuted,
      appBar: const MerchantBar('Add product'),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 40, 16, 24), children: [
        Center(
          child: Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(color: AppColors.successBg, shape: BoxShape.circle),
            child: Icon(Icons.check_circle_outline_rounded, size: 38, color: AppColors.success),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          p == null ? tr(context, 'Product added') : trn(context, live ? '{name} is live' : '{name} is saved', {'name': p.name}),
          textAlign: TextAlign.center,
          style: AppText.h2,
        ),
        const SizedBox(height: 6),
        Text(
          p == null
              ? ''
              : (live
                  ? trn(context, 'Customers can find it under {cat} now.', {'cat': catLabel(context, p.category)})
                  : tr(context, 'It’s hidden from customers until you make it active.')),
          textAlign: TextAlign.center,
          style: AppText.body.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 20),
        if (p != null)
          AppCard(
            onTap: () => Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => ProductDetailScreen(productId: p.id))),
            child: Row(children: [
              ProductThumb(p, size: 64, radius: 12),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(p.name, style: AppText.title),
                  const SizedBox(height: 2),
                  Text(
                    untrackedStock.contains(p.id)
                        ? '${catLabel(context, p.category)} · ${tr(context, 'Always available')}'
                        : '${catLabel(context, p.category)} · ${trn(context, '{n} in stock', {'n': p.stock})}',
                    style: AppText.caption.copyWith(fontWeight: FontWeight.w400),
                  ),
                  const SizedBox(height: 2),
                  Text(money(p.price), style: AppText.title.copyWith(fontWeight: FontWeight.w800)),
                ]),
              ),
              live ? Pill.success('LIVE', uppercase: true) : ProductStatusPill(p),
            ]),
          ),
      ]),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            AppButton(
              label: 'Add another product',
              type: ButtonType.ghost,
              onPressed: () => Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const AddProductScreen())),
            ),
            const SizedBox(height: 10),
            AppButton(label: 'Done', onPressed: () => Navigator.pop(context)),
          ]),
        ),
      ),
    );
  }
}
