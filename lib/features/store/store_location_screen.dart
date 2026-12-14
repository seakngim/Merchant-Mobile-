import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/i18n/tr.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/theme/dark_mode.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/common.dart';
import 'store_media.dart';

/// PF2m · Store location (+ PF2ms search results, PF2m2 pin moved).
///
/// A stylised BKK1 street map: drag the map (or tap a spot) to move the pin,
/// search for a street / landmark, then "Confirm location" pops the new street
/// line as a `String` (e.g. "No. 15B, St. 57, BKK1"). It also updates
/// [StoreMedia.instance]. The caller shows the PF2lo toast ("Store location updated").
class StoreLocationScreen extends StatefulWidget {
  const StoreLocationScreen({super.key, this.initialAddress});

  /// Current street line; defaults to [StoreMedia.address].
  final String? initialAddress;

  @override
  State<StoreLocationScreen> createState() => _StoreLocationScreenState();
}

class _Place {
  const _Place(this.name, this.area, this.point);
  final String name, area;
  final Offset point;
}

// World is ~1 px = 1 m.
const _worldSize = Size(1300, 1250);
const _vRoads = <double>[60, 330, 600, 870, 1140];
const _vNames = ['St. 63', 'St. 57', 'St. 51', 'St. 49', 'St. 41'];
const _hRoads = <double>[400, 730, 1060];
const _hNames = ['St. 278', 'St. 294', 'St. 308'];
const _blvdY = 70.0;

const _places = <_Place>[
  _Place('No. 42, St. 278, BKK1', 'BKK1, Chamkarmon', Offset(470, 412)),
  _Place('No. 15B, St. 57, BKK1', 'BKK1, Chamkarmon', Offset(342, 300)),
  _Place('St. 57 × St. 278 (corner)', 'BKK1, Chamkarmon', Offset(342, 412)),
  _Place('St. 57 near Boeung Keng Kang Market', 'BKK1, Chamkarmon', Offset(342, 1010)),
  _Place('No. 9, St. 51, BKK1', 'BKK1, Chamkarmon', Offset(612, 560)),
  _Place('No. 120, St. 294, BKK1', 'BKK1, Chamkarmon', Offset(720, 742)),
  _Place('No. 7, St. 63, BKK1', 'BKK1, Chamkarmon', Offset(72, 600)),
  _Place('No. 3, Sihanouk Blvd', 'Chamkarmon', Offset(500, 92)),
];

int _metres(Offset a, Offset b) => ((a - b).distance / 10).round() * 10;

class _StoreLocationScreenState extends State<StoreLocationScreen> with SingleTickerProviderStateMixin {
  late final _Place _home = _places.firstWhere(
    (p) => p.name == (widget.initialAddress ?? StoreMedia.instance.address),
    orElse: () => _places.first,
  );
  late Offset _centre = _home.point;
  bool _dragging = false;
  bool _searching = false;

  final _query = TextEditingController();
  final _focus = FocusNode();
  late final _landmark = TextEditingController(text: StoreMedia.instance.landmark);

  late final AnimationController _anim = AnimationController(vsync: this, duration: const Duration(milliseconds: 420));
  Animation<Offset>? _tween;

  @override
  void initState() {
    super.initState();
    _anim.addListener(() {
      final t = _tween;
      if (t != null) setState(() => _centre = t.value);
    });
  }

  @override
  void dispose() {
    _anim.dispose();
    _query.dispose();
    _focus.dispose();
    _landmark.dispose();
    super.dispose();
  }

  int get _moved => _metres(_centre, _home.point);

  _Place get _nearest {
    if (_moved == 0) return _home;
    return _places.reduce((a, b) => (a.point - _centre).distance <= (b.point - _centre).distance ? a : b);
  }

  Offset _clamp(Offset o) => Offset(o.dx.clamp(0.0, _worldSize.width), o.dy.clamp(0.0, _worldSize.height));

  void _flyTo(Offset target) {
    _tween = Tween<Offset>(begin: _centre, end: _clamp(target)).animate(CurvedAnimation(parent: _anim, curve: Curves.easeOutCubic));
    _anim.forward(from: 0);
  }

  void _closeSearch() {
    _focus.unfocus();
    setState(() {
      _searching = false;
      _query.clear();
    });
  }

  void _confirm() {
    final p = _nearest;
    StoreMedia.instance.setAddress(p.name, area: p.area.split(', ').last, landmark: _landmark.text.trim());
    Navigator.pop(context, p.name);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF2EFE9),
      resizeToAvoidBottomInset: true,
      appBar: const MerchantBar('Store location'),
      body: LayoutBuilder(
        builder: (context, box) => Column(children: [
          Expanded(child: _mapArea()),
          ConstrainedBox(
            constraints: BoxConstraints(maxHeight: box.maxHeight * 0.72),
            child: SingleChildScrollView(child: _card()),
          ),
        ]),
      ),
    );
  }

  // ── Map ────────────────────────────────────────────────────────
  Widget _mapArea() => LayoutBuilder(builder: (context, box) {
        final anchor = Offset(box.maxWidth / 2, math.max(150, box.maxHeight * 0.5));
        final moved = _moved;
        final tip = _dragging
            ? trn(context, 'Pin moved {m} m · release to set it here', {'m': moved})
            : moved == 0
                ? tr(context, 'Your store is here · drag the map to adjust')
                : trn(context, 'Pin moved {m} m · tap Confirm to save', {'m': moved});
        return Stack(clipBehavior: Clip.hardEdge, children: [
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onPanStart: (_) {
                _anim.stop();
                if (_searching) _closeSearch();
                setState(() => _dragging = true);
              },
              onPanUpdate: (d) => setState(() => _centre = _clamp(_centre - d.delta)),
              onPanEnd: (_) => setState(() => _dragging = false),
              onTapUp: (d) {
                if (_searching) {
                  _closeSearch();
                  return;
                }
                _flyTo(_centre + (d.localPosition - anchor));
              },
              child: DarkExempt(
                child: CustomPaint(
                  painter: _BkkMapPainter(centre: _centre, anchor: anchor, home: _home.point, showHome: moved > 0),
                ),
              ),
            ),
          ),
          // Radius + pin
          Positioned(
            left: anchor.dx - 60,
            top: anchor.dy - 60,
            child: IgnorePointer(
              child: Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0x2EDC2626),
                  border: Border.all(color: const Color(0x80DC2626)),
                ),
              ),
            ),
          ),
          Positioned(
            left: anchor.dx - 22,
            top: anchor.dy - 70,
            child: IgnorePointer(
              child: AnimatedSlide(
                offset: Offset(0, _dragging ? -0.18 : 0),
                duration: const Duration(milliseconds: 140),
                child: const _Pin(),
              ),
            ),
          ),
          Positioned(
            left: anchor.dx - 5,
            top: anchor.dy - 3,
            child: IgnorePointer(
              child: Container(
                width: 10,
                height: 6,
                decoration: BoxDecoration(color: const Color(0x590F172A), borderRadius: BorderRadius.circular(5), border: Border.all(color: Colors.white)),
              ),
            ),
          ),
          // Tooltip
          Positioned(
            left: 16,
            right: 16,
            top: anchor.dy - 112,
            child: IgnorePointer(
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(color: AppColors.bgInverse, borderRadius: BorderRadius.circular(8)),
                  child: Text(tip, textAlign: TextAlign.center, style: AppText.caption.copyWith(color: Colors.white, fontWeight: FontWeight.w600)),
                ),
              ),
            ),
          ),
          // Locate me
          Positioned(
            right: 16,
            bottom: 16,
            child: Tooltip(
              message: tr(context, 'Back to my store'),
              child: Material(
                color: AppColors.bgCanvas,
                elevation: 4,
                shadowColor: const Color(0x3D0F1729),
                shape: CircleBorder(side: BorderSide(color: AppColors.borderDefault)),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () => _flyTo(_home.point),
                  child: SizedBox(width: 44, height: 44, child: Icon(Icons.near_me_outlined, size: 20, color: AppColors.info)),
                ),
              ),
            ),
          ),
          // Search + results
          Positioned(
            left: 16,
            right: 16,
            top: 13,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              _searchBox(),
              if (_searching) ...[const SizedBox(height: 8), _results()],
            ]),
          ),
        ]);
      });

  Widget _searchBox() => Container(
        height: 48,
        decoration: BoxDecoration(
          color: AppColors.bgCanvas,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _searching ? AppColors.actionPrimary : AppColors.borderDefault, width: _searching ? 1.5 : 1),
          boxShadow: const [BoxShadow(color: Color(0x240F1729), blurRadius: 18, offset: Offset(0, 6))],
        ),
        padding: const EdgeInsets.only(left: 14, right: 6),
        child: Row(children: [
          Icon(Icons.search_rounded, size: 20, color: AppColors.textSecondary),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: _query,
              focusNode: _focus,
              onTap: () => setState(() => _searching = true),
              onChanged: (_) => setState(() => _searching = true),
              textInputAction: TextInputAction.search,
              style: AppText.bodyLarge.copyWith(color: AppColors.textPrimary),
              cursorColor: AppColors.actionPrimary,
              decoration: InputDecoration(
                isCollapsed: true,
                filled: false,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                hintText: tr(context, 'Search street, building or landmark'),
                hintStyle: AppText.bodyLarge.copyWith(color: AppColors.textSecondary),
              ),
            ),
          ),
          if (_searching)
            IconButton(
              tooltip: tr(context, 'Clear'),
              onPressed: () {
                if (_query.text.isEmpty) {
                  _closeSearch();
                } else {
                  setState(() => _query.clear());
                }
              },
              icon: Icon(Icons.cancel_outlined, size: 20, color: AppColors.textSecondary),
            ),
        ]),
      );

  Widget _results() {
    final q = _query.text.trim().toLowerCase();
    final list = _places.where((p) => q.isEmpty || p.name.toLowerCase().contains(q) || p.area.toLowerCase().contains(q)).toList()
      ..sort((a, b) => (a.point - _centre).distance.compareTo((b.point - _centre).distance));
    final shown = list.take(3).toList();
    return Container(
      decoration: BoxDecoration(
        color: AppColors.bgCanvas,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderDefault),
        boxShadow: const [BoxShadow(color: Color(0x240F1729), blurRadius: 18, offset: Offset(0, 6))],
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
            child: Text(tr(context, 'Results near your pin').toUpperCase(),
                style: AppText.overline.copyWith(color: AppColors.textSecondary, letterSpacing: 0.4)),
          ),
          if (shown.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
              child: T('No matches near your pin. Try a street number.', style: AppText.body.copyWith(color: AppColors.textSecondary)),
            ),
          for (final p in shown) ...[
            _resultRow(
              icon: Icons.location_on_outlined,
              fg: AppColors.textSecondary,
              bg: AppColors.bgMuted,
              title: p.name,
              sub: '${p.area} · ${_metres(p.point, _centre)} m',
              onTap: () {
                _closeSearch();
                _flyTo(p.point);
              },
            ),
            Divider(height: 1, color: AppColors.borderDefault),
          ],
          _resultRow(
            icon: Icons.near_me_outlined,
            fg: AppColors.info,
            bg: AppColors.infoBg,
            title: tr(context, 'Use my current location'),
            titleColor: AppColors.info,
            sub: tr(context, 'GPS · accurate to 12 m'),
            onTap: () {
              _closeSearch();
              _flyTo(_home.point);
            },
          ),
        ]),
      ),
    );
  }

  Widget _resultRow({
    required IconData icon,
    required Color fg,
    required Color bg,
    required String title,
    required String sub,
    required VoidCallback onTap,
    Color? titleColor,
  }) =>
      InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(children: [
            IconTile(icon, fg: fg, bg: bg, size: 36, iconSize: 18, radius: 10),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.bodyLarge.copyWith(fontWeight: FontWeight.w700, color: titleColor ?? AppColors.textPrimary)),
                Text(sub, style: AppText.caption.copyWith(fontWeight: FontWeight.w400)),
              ]),
            ),
          ]),
        ),
      );

  // ── Bottom card ────────────────────────────────────────────────
  Widget _card() {
    final p = _nearest;
    final moved = _moved;
    final area = p.area.split(', ').last;
    final sub = moved == 0
        ? '$area, ${tr(context, 'Phnom Penh')} 12302'
        : '$area · ${trn(context, 'moved {m} m', {'m': moved})}';
    return Container(
      decoration: BoxDecoration(
        color: AppColors.bgCanvas,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [BoxShadow(color: Color(0x1F0F1729), blurRadius: 20, offset: Offset(0, -4))],
      ),
      padding: EdgeInsets.fromLTRB(16, 10, 16, 16 + MediaQuery.paddingOf(context).bottom),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Center(
          child: Container(width: 40, height: 5, decoration: BoxDecoration(color: AppColors.borderDefault, borderRadius: BorderRadius.circular(3))),
        ),
        const SizedBox(height: 14),
        Text(tr(context, 'Store pin').toUpperCase(), style: AppText.overline.copyWith(color: AppColors.textSecondary, letterSpacing: 0.4)),
        const SizedBox(height: 14),
        Row(children: [
          const IconTile(Icons.location_on_outlined, size: 40, iconSize: 20, radius: 12),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(p.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.title.copyWith(fontWeight: FontWeight.w600)),
              const SizedBox(height: 2),
              Text(sub, style: AppText.label.copyWith(fontWeight: FontWeight.w400, color: AppColors.textSecondary)),
            ]),
          ),
          if (moved > 0)
            TextButton(
              onPressed: () => _flyTo(_home.point),
              style: TextButton.styleFrom(foregroundColor: AppColors.actionPrimary),
              child: Text(tr(context, 'Reset'), style: AppText.bodyStrong.copyWith(color: AppColors.textLink)),
            ),
        ]),
        const SizedBox(height: 14),
        AppTextField(label: 'Building, floor or landmark (optional)', controller: _landmark, hint: 'e.g. Ground floor, next to the pharmacy'),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(color: AppColors.infoBg, borderRadius: BorderRadius.circular(12)),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(Icons.info_outline_rounded, size: 16, color: AppColors.info),
            const SizedBox(width: 8),
            Expanded(
              child: T('Riders and customers see this pin. Put it on your entrance, not the middle of the street.',
                  style: AppText.caption.copyWith(fontWeight: FontWeight.w400, color: AppColors.textBody)),
            ),
          ]),
        ),
        const SizedBox(height: 14),
        AppButton(label: 'Confirm location', trailingIcon: Icons.arrow_forward_rounded, onPressed: _confirm),
      ]),
    );
  }
}

/// Red map pin with a store icon and a short stem (tip at the bottom).
class _Pin extends StatelessWidget {
  const _Pin();

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 44,
        height: 70,
        child: Column(children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.actionPrimary,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 3),
              boxShadow: const [BoxShadow(color: Color(0x4D0F172A), blurRadius: 8, offset: Offset(0, 3))],
            ),
            child: const Icon(Icons.storefront_outlined, size: 20, color: Colors.white),
          ),
          Container(width: 3, height: 24, decoration: BoxDecoration(color: AppColors.actionPrimary, borderRadius: BorderRadius.circular(2))),
        ]),
      );
}

/// Stylised BKK1 map: beige land, light blocks with buildings, white streets,
/// the yellow boulevard and street / district labels.
class _BkkMapPainter extends CustomPainter {
  _BkkMapPainter({required this.centre, required this.anchor, required this.home, required this.showHome});
  final Offset centre, anchor, home;
  final bool showHome;

  static const _land = Color(0xFFF2EFE9);
  static const _block = Color(0xFFE8E3DA);
  static const _blockEdge = Color(0xFFDCD7CD);
  static const _bldA = Color(0xFFE4DED3);
  static const _bldB = Color(0xFFDCD7CD);
  static const _blvd = Color(0xFFFCE6A4);
  static const _blvdEdge = Color(0xFFF3C85C);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = _land);
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.translate(anchor.dx - centre.dx, anchor.dy - centre.dy);

    final view = Rect.fromLTWH(centre.dx - anchor.dx, centre.dy - anchor.dy, size.width, size.height).inflate(40);
    const ext = 400.0; // streets run past the world edge
    final xs = [-ext + 60, ..._vRoads, _worldSize.width + ext];
    final ys = [_blvdY, ..._hRoads, _worldSize.height + ext];

    // Blocks + buildings.
    final blockPaint = Paint()..color = _block;
    final edgePaint = Paint()
      ..color = _blockEdge
      ..style = PaintingStyle.stroke;
    for (var i = 0; i < xs.length - 1; i++) {
      for (var j = 0; j < ys.length - 1; j++) {
        final r = Rect.fromLTRB(xs[i] + 10, ys[j] + (j == 0 ? 16 : 10), xs[i + 1] - 10, ys[j + 1] - 10);
        if (!r.overlaps(view)) continue;
        final rr = RRect.fromRectAndRadius(r, const Radius.circular(4));
        canvas.drawRRect(rr, blockPaint);
        canvas.drawRRect(rr, edgePaint);
        _buildings(canvas, r, i * 31 + j * 17 + 3);
      }
    }
    // North of the boulevard.
    final north = Rect.fromLTRB(-ext, _blvdY - 400, _worldSize.width + ext, _blvdY - 16);
    if (north.overlaps(view)) {
      canvas.drawRect(north, blockPaint);
      _buildings(canvas, north.deflate(10), 99);
    }

    // Streets.
    final road = Paint()..color = Colors.white;
    for (final x in _vRoads) {
      canvas.drawRect(Rect.fromLTRB(x - 6, _blvdY, x + 6, _worldSize.height + ext), road);
    }
    for (final y in _hRoads) {
      canvas.drawRect(Rect.fromLTRB(-ext, y - 6, _worldSize.width + ext, y + 6), road);
    }
    // Boulevard.
    canvas.drawRect(Rect.fromLTRB(-ext, _blvdY - 13, _worldSize.width + ext, _blvdY + 13), Paint()..color = _blvdEdge);
    canvas.drawRect(Rect.fromLTRB(-ext, _blvdY - 10, _worldSize.width + ext, _blvdY + 10), Paint()..color = _blvd);

    // Labels.
    for (var i = 0; i < _vRoads.length; i++) {
      for (final y in [250.0, 560.0, 900.0]) {
        _label(canvas, _vNames[i], Offset(_vRoads[i], y), vertical: true);
      }
    }
    for (var i = 0; i < _hRoads.length; i++) {
      for (final x in [200.0, 740.0, 1010.0]) {
        _label(canvas, _hNames[i], Offset(x, _hRoads[i]));
      }
    }
    _label(canvas, 'Sihanouk Blvd', const Offset(760, _blvdY), size: 10, color: const Color(0xFF8A6A1A));
    _label(canvas, 'BOEUNG KENG KANG 1', const Offset(465, 560), size: 11, color: const Color(0xFF8A8478), weight: FontWeight.w800, spacing: 0.8, halo: true);
    _label(canvas, 'BOEUNG KENG KANG 2', const Offset(1005, 900), size: 11, color: const Color(0xFF8A8478), weight: FontWeight.w800, spacing: 0.8, halo: true);

    // Old pin spot.
    if (showHome) {
      canvas.drawCircle(home, 6, Paint()..color = Colors.white);
      canvas.drawCircle(home, 4.5, Paint()..color = const Color(0xFF64748B));
    }
    canvas.restore();
  }

  void _buildings(Canvas canvas, Rect block, int seed) {
    var s = seed;
    double rnd() {
      s = (s * 1103515245 + 12345) & 0x7fffffff;
      return (s % 1000) / 1000;
    }

    final a = Paint()..color = _bldA;
    final b = Paint()..color = _bldB;
    const cell = 34.0;
    for (var y = block.top + 8; y + 20 < block.bottom - 6; y += cell) {
      for (var x = block.left + 8; x + 20 < block.right - 6; x += cell) {
        if (rnd() < 0.28) continue;
        final w = 16 + rnd() * 14, h = 14 + rnd() * 14;
        canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromLTWH(x, y, math.min(w, block.right - 6 - x), math.min(h, block.bottom - 6 - y)), const Radius.circular(2)),
          rnd() < 0.5 ? a : b,
        );
      }
    }
  }

  void _label(Canvas canvas, String text, Offset at,
      {bool vertical = false, double size = 10, Color color = const Color(0xFF8A8478), FontWeight weight = FontWeight.w600, double spacing = 0, bool halo = false}) {
    TextPainter tp(Paint? fg) => TextPainter(
          text: TextSpan(
            text: text,
            style: TextStyle(
              fontSize: size,
              fontWeight: weight,
              letterSpacing: spacing,
              color: fg == null ? color : null,
              foreground: fg,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
    canvas.save();
    canvas.translate(at.dx, at.dy);
    if (vertical) canvas.rotate(-math.pi / 2);
    if (halo) {
      final h = tp(Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = Colors.white);
      h.paint(canvas, Offset(-h.width / 2, -h.height / 2));
    }
    final p = tp(null);
    p.paint(canvas, Offset(-p.width / 2, -p.height / 2));
    canvas.restore();
  }

  @override
  bool shouldRepaint(_BkkMapPainter old) => old.centre != centre || old.anchor != anchor || old.showHome != showHome || old.home != home;
}
