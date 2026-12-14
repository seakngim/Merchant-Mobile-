import 'package:flutter/material.dart';

import '../../core/i18n/tr.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/theme/dark_mode.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/common.dart';
import '../../data/merchant_store.dart';
import '../../data/models.dart';
import '../products/product_widgets.dart' show ProductPhoto, ProductThumb, productAsset;
import '../profile/edit_store_profile_screen.dart';
import '../profile/profile_state.dart';
import '../profile/profile_widgets.dart' show MiniMap;
import 'mock_photo.dart';
import 'share_store_sheet.dart';
import 'store_media.dart';
import '../../data/merchant_account.dart';

/// PV1 · Preview store page — the customer view of the store (+ PV1b
/// "preview only" toast, PV2 item card sheet, PV3 share sheet).
class StorePreviewScreen extends StatefulWidget {
  const StorePreviewScreen({super.key, this.onEditProfile});

  /// "Edit profile" in the bottom bar. Defaults to pushing [EditStoreProfileScreen]
  /// (pass `() => Navigator.pop(context)` when opened from that screen).
  final VoidCallback? onEditProfile;

  @override
  State<StorePreviewScreen> createState() => _StorePreviewScreenState();
}

class _StorePreviewScreenState extends State<StorePreviewScreen> {
  int _tab = 0;
  bool _all = false;
  bool _fav = false;

  final _ps = ProfileState.instance;
  final _store = MerchantStore.instance;

  void _previewOnly() => showToast(context, 'Preview only — customers add to cart here', icon: Icons.info_outline_rounded);

  List<Product> get _visible => _store.products.where((p) => p.status != ProductStatus.hidden && !p.draft).toList();

  List<Product> _items(List<String> cats) {
    final vis = _visible;
    if (_tab == 0) {
      final sorted = [...vis]..sort((a, b) => b.soldToday.compareTo(a.soldToday));
      return _all ? sorted : sorted.take(5).toList();
    }
    final c = cats[_tab - 1];
    return vis.where((p) => p.category == c).toList();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([_ps, _store, StoreMedia.instance]),
      builder: (context, _) {
        final cats = {for (final p in _visible) p.category}.toList();
        if (_tab > cats.length) _tab = 0;
        final items = _items(cats);
        return Scaffold(
          backgroundColor: AppColors.bgMuted,
          appBar: const MerchantBar('Store preview'),
          body: ListView(
            padding: const EdgeInsets.only(top: 14, bottom: 24),
            children: [
              _pad(_banner()),
              const SizedBox(height: 14),
              _pad(_cover()),
              const SizedBox(height: 14),
              _pad(_head()),
              const SizedBox(height: 14),
              _pad(_stats()),
              const SizedBox(height: 14),
              _pad(_promo()),
              const SizedBox(height: 14),
              FilterChips(
                labels: ['Popular', ...cats],
                selected: _tab,
                dark: true,
                onSelected: (i) => setState(() {
                  _tab = i;
                  _all = false;
                }),
              ),
              const SizedBox(height: 14),
              _pad(_overline(_tab == 0 ? 'Popular' : cats[_tab - 1])),
              const SizedBox(height: 14),
              _pad(_itemsCard(items)),
              if (_tab == 0) ...[
                const SizedBox(height: 14),
                _pad(_fullMenuButton()),
              ],
              const SizedBox(height: 14),
              _pad(_overline('Store info')),
              const SizedBox(height: 14),
              _pad(_infoCard()),
              const SizedBox(height: 14),
              _pad(_overline('What customers say')),
              const SizedBox(height: 14),
              _pad(_review()),
            ],
          ),
          bottomNavigationBar: _bottomBar(),
        );
      },
    );
  }

  Widget _pad(Widget w) => Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: w);

  Widget _overline(String text) =>
      Text(tr(context, text).toUpperCase(), style: AppText.overline.copyWith(color: AppColors.textSecondary, letterSpacing: 0.4));

  Widget _banner() => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(color: AppColors.infoBg, borderRadius: BorderRadius.circular(12)),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(padding: EdgeInsets.only(top: 1), child: Icon(Icons.info_outline_rounded, size: 16, color: AppColors.info)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              trn(context, 'Customer view · this is how {store} looks in the Red Ant app. Ordering is off in preview.', {'store': _ps.storeName}),
              style: AppText.caption.copyWith(fontWeight: FontWeight.w400, color: AppColors.textBody),
            ),
          ),
        ]),
      );

  // ── Cover ──────────────────────────────────────────────────────
  Widget _cover() {
    final media = StoreMedia.instance;
    final status = _store.status;
    final (String pill, Color pillBg) = switch (status) {
      StoreStatus.open => (trn(context, 'OPEN · until {t}', {'t': _ps.today.close}), AppColors.success),
      StoreStatus.paused => (tr(context, 'BUSY · orders paused'), AppColors.warning),
      StoreStatus.closed => (tr(context, 'CLOSED'), AppColors.bgInverse),
    };
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: SizedBox(
        height: 170,
        child: LayoutBuilder(builder: (context, box) {
          final w = box.maxWidth;
          return Stack(children: [
            Positioned.fill(
              child: media.cover != null
                  ? MockPhotoView(media.cover!, size: 170, width: w, radius: 0)
                  : _ps.hasCover
                      ? const DarkExempt(child: CustomPaint(painter: _BakeryCoverPainter()))
                      : DecoratedBox(
                          decoration: BoxDecoration(gradient: LinearGradient(colors: [AppColors.brandTint2, AppColors.brandTint])),
                        ),
            ),
            const Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0x00000000), Color(0x00000000), Color(0x40000000)],
                  ),
                ),
              ),
            ),
            Positioned(
              left: 12,
              top: 12,
              child: Container(
                padding: const EdgeInsets.fromLTRB(10, 4, 10, 4),
                decoration: BoxDecoration(color: pillBg, borderRadius: BorderRadius.circular(999)),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Container(width: 6, height: 6, decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle)),
                  const SizedBox(width: 5),
                  Text(pill, style: AppText.overline.copyWith(color: Colors.white, letterSpacing: 0.2)),
                ]),
              ),
            ),
            Positioned(
              right: 12,
              top: 10,
              child: Tooltip(
                message: tr(context, 'Favourite'),
                child: Material(
                  color: AppColors.bgCanvas,
                  shape: const CircleBorder(),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: () {
                      setState(() => _fav = !_fav);
                      _previewOnly();
                    },
                    child: SizedBox(
                      width: 36,
                      height: 36,
                      child: Icon(_fav ? Icons.star_rounded : Icons.star_border_rounded, size: 20, color: _fav ? AppColors.star : AppColors.textPrimary),
                    ),
                  ),
                ),
              ),
            ),
            Positioned(left: 12, bottom: 12, child: _logo()),
          ]);
        }),
      ),
    );
  }

  Widget _logo() {
    final media = StoreMedia.instance;
    final logo = media.logo ?? (_ps.hasLogo ? defaultPhotoFor(PhotoTarget.logo, PhotoSource.gallery) : null);
    return Container(
      width: 64,
      height: 64,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: logo == null ? AppColors.bgInverse : const Color(0xFFFDF0DF),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.bgCanvas, width: 2),
      ),
      alignment: Alignment.center,
      child: logo != null
          ? MockPhotoView(logo, size: 52, circle: true)
          : Text(_initials(_ps.storeName), style: AppText.h3.copyWith(color: Colors.white)),
    );
  }

  String _initials(String name) {
    final parts = name.split(RegExp(r'\s+')).where((s) => s.isNotEmpty).toList();
    return parts.take(2).map((s) => s[0].toUpperCase()).join();
  }

  // ── Head + stats + promo ───────────────────────────────────────
  Widget _head() {
    final cats = _ps.categories.map((c) => tr(context, c)).join(' · ');
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(_ps.storeName, style: AppText.h2),
      const SizedBox(height: 4),
      Text([if (cats.isNotEmpty) cats, if (_ps.about.isNotEmpty) _ps.about].join(' · '),
          style: AppText.label.copyWith(fontWeight: FontWeight.w400, color: AppColors.textSecondary)),
    ]);
  }

  Widget _stats() {
    Widget stat(IconData icon, String value, String label, {Color? iconColor}) => Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
            decoration: BoxDecoration(color: AppColors.bgCanvas, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.borderDefault)),
            child: Column(children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(icon, size: 14, color: iconColor ?? AppColors.textPrimary),
                  const SizedBox(width: 4),
                  Text(value, style: AppText.bodyStrong.copyWith(fontWeight: FontWeight.w700)),
                ]),
              ),
              const SizedBox(height: 2),
              Text(tr(context, label), maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.caption.copyWith(fontSize: 11, fontWeight: FontWeight.w400)),
            ]),
          ),
        );
    return Row(children: [
      stat(Icons.star_border_rounded, Accounts.current.rating.toStringAsFixed(1), trn(context, '{n} reviews', {'n': Accounts.current.reviews}),
          iconColor: AppColors.star),
      const SizedBox(width: 8),
      stat(Icons.schedule_rounded, '${_ps.prepMin}–${_ps.prepMin + 10} ${tr(context, 'min')}', 'Delivery'),
      const SizedBox(width: 8),
      stat(Icons.local_shipping_outlined, money(0.5), 'Delivery fee'),
      const SizedBox(width: 8),
      stat(Icons.location_on_outlined, '1.2 km', 'From you'),
    ]);
  }

  Widget _promo() => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: AppColors.actionPrimarySubtle, borderRadius: BorderRadius.circular(14)),
        child: Row(children: [
          IconTile(Icons.card_giftcard_rounded, fg: Colors.white, bg: AppColors.actionPrimary, size: 34, iconSize: 18, radius: 10),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              T('10% off all pastries', style: AppText.bodyStrong.copyWith(fontWeight: FontWeight.w700, color: AppColors.textLink)),
              const SizedBox(height: 2),
              T('Mon–Fri · 14:00–17:00 · until 30 Sep', style: AppText.caption.copyWith(fontWeight: FontWeight.w400, color: AppColors.textBody)),
            ]),
          ),
        ]),
      );

  // ── Items ──────────────────────────────────────────────────────
  Widget _itemsCard(List<Product> items) {
    if (items.isEmpty) {
      return const AppCard(child: EmptyState(icon: Icons.restaurant_menu_rounded, title: 'Nothing here yet', body: 'Products you add to this category show up here.'));
    }
    return Container(
      decoration: BoxDecoration(color: AppColors.bgCanvas, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.borderDefault)),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: Column(children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) Divider(height: 1, color: AppColors.borderDefault),
            _itemRow(items[i]),
          ],
        ]),
      ),
    );
  }

  Widget _itemRow(Product p) {
    final (String, Color, Color)? tag = p.soldOut
        ? (tr(context, 'Sold out today'), AppColors.textSecondary, AppColors.bgMuted)
        : p.lowStock
            ? (trn(context, 'Only {n} left', {'n': p.stock}), AppColors.warningText, AppColors.warningBg)
            : p.category == 'Pastries'
                ? ('−10% 14:00–17:00', AppColors.actionPrimary, AppColors.actionPrimarySubtle)
                : null;
    return InkWell(
      onTap: () => _openItem(p),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(children: [
          ProductThumb(p, size: 80, radius: 14, dim: p.soldOut),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(p.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.bodyLarge.copyWith(fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
              if (p.description.isNotEmpty) ...[
                const SizedBox(height: 3),
                Text(p.description, maxLines: 2, overflow: TextOverflow.ellipsis, style: AppText.caption.copyWith(fontWeight: FontWeight.w400)),
              ],
              const SizedBox(height: 4),
              Wrap(spacing: 6, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
                Text(money(p.price), style: AppText.bodyStrong.copyWith(fontWeight: FontWeight.w700)),
                if (tag != null)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(color: tag.$3, borderRadius: BorderRadius.circular(6)),
                    child: Text(tag.$1, style: AppText.caption.copyWith(fontSize: 11, fontWeight: FontWeight.w700, color: tag.$2)),
                  ),
              ]),
            ]),
          ),
          const SizedBox(width: 12),
          Tooltip(
            message: tr(context, 'Add to cart'),
            child: Material(
              color: p.soldOut ? AppColors.borderDefault : AppColors.actionPrimary,
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: p.soldOut ? null : _previewOnly,
                child: SizedBox(
                  width: 34,
                  height: 34,
                  child: Icon(Icons.add_rounded, size: 22, color: p.soldOut ? AppColors.textDisabled : Colors.white),
                ),
              ),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _fullMenuButton() => Material(
        color: AppColors.bgCanvas,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: AppColors.borderDefault)),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => setState(() => _all = !_all),
          child: SizedBox(
            height: 44,
            child: Center(
              child: Text(
                _all ? tr(context, 'Show less') : trn(context, 'See full menu · {n} items', {'n': _visible.length}),
                style: AppText.bodyStrong.copyWith(color: AppColors.textLink),
              ),
            ),
          ),
        ),
      );

  Future<void> _openItem(Product p) => showCardSheet<void>(context, scroll: true, builder: (_) => _ItemSheet(product: p));

  // ── Store info ─────────────────────────────────────────────────
  Widget _infoCard() {
    final media = StoreMedia.instance;
    final today = _ps.today;
    final kitchen = minusMinutes(today.close, _ps.lastOrderMin);
    final delivery = _ps.redAntDelivery
        ? (_ps.selfPickup ? 'Red Ant delivery · pickup available' : 'Red Ant delivery')
        : 'Pickup only';
    Widget row(IconData icon, String title, String sub, {VoidCallback? onTap}) => InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(children: [
              IconTile(icon, fg: AppColors.textPrimary, bg: AppColors.bgMuted, size: 32, iconSize: 16, radius: 10),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(title, style: AppText.bodyStrong),
                  const SizedBox(height: 2),
                  Text(sub, style: AppText.caption.copyWith(fontWeight: FontWeight.w400)),
                ]),
              ),
            ]),
          ),
        );
    return Container(
      decoration: BoxDecoration(color: AppColors.bgCanvas, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.borderDefault)),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: Column(children: [
          const DarkExempt(child: MiniMap(height: 110)),
          row(Icons.location_on_outlined, media.address, '${tr(context, media.area)}, ${tr(context, 'Phnom Penh')} · 1.2 km'),
          Divider(height: 1, color: AppColors.borderDefault),
          row(
            Icons.schedule_rounded,
            today.enabled ? trn(context, 'Open today · {hours}', {'hours': today.label}) : tr(context, 'Closed today'),
            trn(context, 'Mon–Sun · kitchen closes {t}', {'t': kitchen}),
          ),
          Divider(height: 1, color: AppColors.borderDefault),
          row(
            Icons.local_shipping_outlined,
            tr(context, delivery),
            trn(context, 'Min. order {m} · ready in ~{n} min', {'m': money(_ps.minOrder), 'n': _ps.prepMin}),
          ),
          Divider(height: 1, color: AppColors.borderDefault),
          row(Icons.phone_outlined, '+855 ${_ps.storePhone}', tr(context, 'Call the store'),
              onTap: () => showToast(context, 'Calling is off in preview', icon: Icons.info_outline_rounded)),
        ]),
      ),
    );
  }

  Widget _review() => Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(color: AppColors.bgCanvas, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.borderDefault)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Text('★★★★★', style: AppText.bodyStrong.copyWith(color: AppColors.star, letterSpacing: 1)),
            const SizedBox(width: 6),
            Flexible(child: Text('Sokha M. · ${tr(context, '2 days ago')}', style: AppText.caption.copyWith(fontWeight: FontWeight.w400))),
          ]),
          const SizedBox(height: 6),
          T('“Best almond croissant in BKK1 — still warm when it arrived. Friendly, fast and well packed.”',
              style: AppText.body.copyWith(color: AppColors.textBody)),
        ]),
      );

  Widget _bottomBar() => Container(
        padding: EdgeInsets.fromLTRB(16, 13, 16, 13 + MediaQuery.paddingOf(context).bottom),
        decoration: BoxDecoration(color: AppColors.bgCanvas, border: Border(top: BorderSide(color: AppColors.borderDefault))),
        child: Row(children: [
          Expanded(
            child: AppButton(
              label: 'Edit profile',
              type: ButtonType.ghost,
              onPressed: widget.onEditProfile ?? () => Navigator.push(context, MaterialPageRoute(builder: (_) => const EditStoreProfileScreen())),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(child: AppButton(label: 'Share store link', onPressed: () => showShareStoreLinkSheet(context))),
        ]),
      );
}

// ══════════════════════════════════════════════════════════════════
// PV2 · Item card (customer view of one product)
// ══════════════════════════════════════════════════════════════════
class _ItemSheet extends StatefulWidget {
  const _ItemSheet({required this.product});
  final Product product;

  @override
  State<_ItemSheet> createState() => _ItemSheetState();
}

class _ItemSheetState extends State<_ItemSheet> {
  int _size = 0;
  final Set<int> _addOns = {};

  Product get p => widget.product;

  double get _total {
    final base = p.sizes.isEmpty ? p.price : p.sizes[_size].price;
    return base + _addOns.fold<double>(0, (a, i) => a + p.addOns[i].price);
  }

  @override
  Widget build(BuildContext context) {
    final promo = p.category == 'Pastries' && !p.soldOut;
    final base = p.sizes.isEmpty ? p.price : p.sizes[_size].price;
    return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      LayoutBuilder(
        builder: (context, box) => ProductPhoto(emoji: p.emoji, tint: p.tint, asset: productAsset(p), size: 170, width: box.maxWidth, radius: 18, dim: p.soldOut),
      ),
      const SizedBox(height: 14),
      Text(p.name, style: AppText.h2),
      if (p.description.isNotEmpty) ...[
        const SizedBox(height: 4),
        Text(p.description, style: AppText.body.copyWith(color: AppColors.textSecondary)),
      ],
      const SizedBox(height: 10),
      Wrap(spacing: 8, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
        Text(money(base), style: AppText.h3.copyWith(fontWeight: FontWeight.w700)),
        if (promo)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(color: AppColors.actionPrimarySubtle, borderRadius: BorderRadius.circular(6)),
            child: Text(trn(context, '{p} with 10% off · 14:00–17:00', {'p': money(base * 0.9)}),
                style: AppText.caption.copyWith(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.textLink)),
          ),
        if (p.soldOut) Pill.neutral('Sold out today'),
      ]),
      if (p.sizes.isNotEmpty) ...[
        const SizedBox(height: 14),
        _label('Size'),
        const SizedBox(height: 8),
        _box([
          for (var i = 0; i < p.sizes.length; i++)
            _optRow(
              selected: _size == i,
              radio: true,
              title: tr(context, p.sizes[i].name),
              trailing: money(p.sizes[i].price),
              onTap: () => setState(() => _size = i),
            ),
        ]),
      ],
      if (p.addOns.isNotEmpty) ...[
        const SizedBox(height: 14),
        _label('Add-ons'),
        const SizedBox(height: 8),
        _box([
          for (var i = 0; i < p.addOns.length; i++)
            _optRow(
              selected: _addOns.contains(i),
              title: tr(context, p.addOns[i].name),
              trailing: p.addOns[i].price == 0 ? tr(context, 'Free') : '+${money(p.addOns[i].price)}',
              onTap: () => setState(() {
                if (!_addOns.remove(i)) _addOns.add(i);
              }),
            ),
        ]),
      ],
      const SizedBox(height: 14),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(color: AppColors.infoBg, borderRadius: BorderRadius.circular(12)),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(Icons.info_outline_rounded, size: 16, color: AppColors.info),
          const SizedBox(width: 8),
          Expanded(
            child: T('Preview only. Customers choose add-ons and add to cart here.',
                style: AppText.caption.copyWith(fontWeight: FontWeight.w400, color: AppColors.textBody)),
          ),
        ]),
      ),
      const SizedBox(height: 14),
      AppButton(label: trn(context, 'Add to cart · {p}', {'p': money(_total)})),
      const SizedBox(height: 8),
      SizedBox(
        height: 48,
        child: TextButton(
          onPressed: () => Navigator.pop(context),
          style: TextButton.styleFrom(foregroundColor: AppColors.actionPrimary),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            T('Close preview', style: AppText.title.copyWith(color: AppColors.textLink)),
            const SizedBox(width: 8),
            Icon(Icons.arrow_forward_rounded, size: 20, color: AppColors.textLink),
          ]),
        ),
      ),
    ]);
  }

  Widget _label(String t) => Text(tr(context, t).toUpperCase(), style: AppText.overline.copyWith(color: AppColors.textSecondary, letterSpacing: 0.4));

  Widget _box(List<Widget> rows) => Container(
        decoration: BoxDecoration(color: AppColors.bgCanvas, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.borderDefault)),
        clipBehavior: Clip.antiAlias,
        child: Material(
          color: Colors.transparent,
          child: Column(children: [
            for (var i = 0; i < rows.length; i++) ...[
              if (i > 0) Divider(height: 1, color: AppColors.borderDefault),
              rows[i],
            ],
          ]),
        ),
      );

  Widget _optRow({required bool selected, required String title, required String trailing, required VoidCallback onTap, bool radio = false}) => InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(children: [
            Icon(
              radio
                  ? (selected ? Icons.radio_button_checked : Icons.radio_button_off)
                  : (selected ? Icons.check_box_rounded : Icons.check_box_outline_blank_rounded),
              size: 22,
              color: selected ? AppColors.actionPrimary : AppColors.borderStrong,
            ),
            const SizedBox(width: 12),
            Expanded(child: Text(title, style: AppText.bodyLarge.copyWith(color: AppColors.textPrimary))),
            Text(trailing, style: AppText.label.copyWith(fontWeight: FontWeight.w400, color: AppColors.textSecondary)),
          ]),
        ),
      );
}

/// Default cover: warm bakery counter with rows of pastries (PV1 "Scene").
class _BakeryCoverPainter extends CustomPainter {
  const _BakeryCoverPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFF6E9D6), Color(0xFFEBD3B0)],
        ).createShader(Offset.zero & size),
    );
    final glow = Paint()..color = const Color(0x40FFFFFF);
    canvas.drawCircle(Offset(w * 0.86, h * 0.08), 80, glow);
    canvas.drawCircle(Offset(w * 0.17, h * 0.1), 48, glow);
    canvas.drawRect(Rect.fromLTWH(0, h * 0.11, w, 3), Paint()..color = const Color(0xFFD4A877));
    // Counter.
    canvas.drawRect(Rect.fromLTWH(0, h * 0.58, w, h * 0.42), Paint()..color = const Color(0xFF6E4126));
    canvas.drawRect(Rect.fromLTWH(0, h * 0.58, w, 8), Paint()..color = const Color(0xFF8A5634));

    void bun(double cx, double cy, double rw, double rh) {
      canvas.drawOval(Rect.fromCenter(center: Offset(cx, cy + rh * 0.42), width: rw * 2, height: rh * 0.7), Paint()..color = const Color(0x40000000));
      canvas.drawOval(Rect.fromCenter(center: Offset(cx, cy), width: rw * 2, height: rh * 2), Paint()..color = const Color(0xFFD98A3D));
      canvas.drawOval(Rect.fromCenter(center: Offset(cx, cy - rh * 0.1), width: rw * 1.7, height: rh * 1.5), Paint()..color = const Color(0xFFEDB466));
      canvas.drawOval(Rect.fromCenter(center: Offset(cx - rw * 0.25, cy - rh * 0.45), width: rw * 0.9, height: rh * 0.55), Paint()..color = const Color(0x99FFE7B8));
    }

    final top = h * 0.5;
    for (var x = 30.0; x < w + 40; x += 82) {
      bun(x, top + ((x ~/ 82) % 2) * 4, 46, 19);
    }
    final low = h * 0.8;
    for (var x = 0.0; x < w + 40; x += 82) {
      bun(x + 30, low + ((x ~/ 82) % 2) * 6, 28, 12);
    }
  }

  @override
  bool shouldRepaint(_BakeryCoverPainter old) => false;
}
