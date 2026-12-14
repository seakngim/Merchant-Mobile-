import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../core/i18n/tr.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/utils/memory_photos.dart';
import '../../core/utils/photo_pick.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/common.dart';
import 'mock_photo.dart';

export 'mock_photo.dart';

/// MQ1t/MQ1g/MQ1f/MQ1k (product) · PF2t/PF2g/PF2k (cover) · PF2lt/PF2lg/PF2lk (logo).
///
/// Pushes the mock camera / gallery / files screen for [source], then the crop
/// screen (product 1:1, cover 12:5 wide, logo 1:1 with a circle guide) and
/// returns the chosen [MockPhoto] — or null if the merchant backs out.
/// "Choose another" on the crop screen goes back to the picker; the camera's
/// gallery thumbnail switches to the gallery picker.
///
/// In the browser the sources are REAL: Gallery / Files open the system file
/// picker and Camera opens the device camera; the picked photo then goes
/// through the same crop screen. Elsewhere the mock screens are used.
Future<MockPhoto?> pickPhoto(BuildContext context, {required PhotoTarget target, required PhotoSource source}) async {
  final nav = Navigator.of(context);
  var src = source;
  while (true) {
    if (!context.mounted) return null;
    _Picked? picked;
    if (PhotoPicker.supported && src != PhotoSource.camera) {
      final real = await _pickRealFile(context, target);
      picked = real == null ? null : _Picked.photo(real);
    } else {
      picked = await nav.push<_Picked>(MaterialPageRoute(
        builder: (_) => switch (src) {
          PhotoSource.camera => PhotoPicker.supported ? _RealCameraScreen(target: target) : _CameraScreen(target: target),
          PhotoSource.gallery => _GalleryScreen(target: target),
          PhotoSource.files => _FilesScreen(target: target),
        },
      ));
    }
    if (picked == null) return null;
    if (picked.switchTo != null) {
      src = picked.switchTo!;
      continue;
    }
    final photo = picked.photo!;
    final cropped = await nav.push<_Cropped>(MaterialPageRoute(
      builder: (_) => _CropScreen(photo: photo, target: target, retake: src == PhotoSource.camera),
    ));
    if (cropped == null) return null;
    if (cropped.again) continue;
    return cropped.photo;
  }
}

/// Size rules shown on the sheets: logo 512×512 · max 5 MB, cover 1200×500 ·
/// max 10 MB, product 800×800 · max 10 MB.
(int, Size) _limits(PhotoTarget t) => switch (t) {
      PhotoTarget.logo => (5, const Size(512, 512)),
      PhotoTarget.cover => (10, const Size(1200, 500)),
      PhotoTarget.product => (10, const Size(800, 800)),
    };

/// Checks real bytes and wraps them as a [MockPhoto] backed by the picture.
Future<MockPhoto?> _realPhoto(BuildContext context, Uint8List bytes, PhotoTarget target, {required String label}) async {
  final (maxMb, min) = _limits(target);
  final (size, problem) = await PhotoPicker.inspect(bytes, maxMb: maxMb, min: min);
  if (!context.mounted) return null;
  if (size == null) {
    showToast(context, problem ?? 'That file isn’t a photo we can read · use JPG or PNG', icon: Icons.error_outline_rounded);
    return null;
  }
  return MockPhoto(
    emoji: '',
    tint: const Color(0xFF1F2937),
    label: label,
    dims: '${size.width.round()}×${size.height.round()}',
    asset: MemoryPhotos.add(bytes, size),
  );
}

/// Web Gallery / Files: the system file picker.
Future<MockPhoto?> _pickRealFile(BuildContext context, PhotoTarget target) async {
  final bytes = await PhotoPicker.pickFile();
  if (bytes == null || !context.mounted) return null;
  return _realPhoto(context, bytes, target, label: 'Photo');
}

class _Picked {
  const _Picked.photo(MockPhoto this.photo) : switchTo = null;
  const _Picked.switchTo(PhotoSource this.switchTo) : photo = null;
  final MockPhoto? photo;
  final PhotoSource? switchTo;
}

class _Cropped {
  const _Cropped(this.photo) : again = false;
  const _Cropped.again()
      : photo = null,
        again = true;
  final MockPhoto? photo;
  final bool again;
}

const _camBg = Color(0xFF0A0D14);
const _glass = Color(0x24FFFFFF); // white 14%

// ══════════════════════════════════════════════════════════════════
// Camera (MQ1t · PF2t · PF2lt)
// ══════════════════════════════════════════════════════════════════
class _CameraScreen extends StatefulWidget {
  const _CameraScreen({required this.target});
  final PhotoTarget target;

  @override
  State<_CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<_CameraScreen> {
  int _zoom = 1; // 0 = 0.5×, 1 = 1×, 2 = 2×
  bool _flash = false;
  bool _front = false;
  bool _shooting = false;

  PhotoTarget get t => widget.target;

  Future<void> _shoot() async {
    if (_shooting) return;
    setState(() => _shooting = true);
    await Future.delayed(const Duration(milliseconds: 220));
    if (!mounted) return;
    final base = defaultPhotoFor(t, PhotoSource.camera);
    final photo = MockPhoto(
      emoji: base.emoji,
      tint: base.tint,
      label: 'IMG_2142.jpg',
      dims: t == PhotoTarget.cover ? '4032×1680' : '3024×3024',
      repeat: base.repeat,
      logoText: base.logoText,
    );
    Navigator.pop(context, _Picked.photo(photo));
  }

  @override
  Widget build(BuildContext context) {
    final hint = switch (t) {
      PhotoTarget.product => 'Centre the product in the square',
      PhotoTarget.cover => 'Fit your shopfront inside the wide frame',
      PhotoTarget.logo => 'Centre your logo in the square',
    };
    final scene = defaultPhotoFor(t, PhotoSource.camera);
    final zoomScale = const [0.75, 1.0, 1.5][_zoom];
    return Scaffold(
      backgroundColor: _camBg,
      body: SafeArea(
        child: Column(children: [
          // Top bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(children: [
              _RoundGlass(icon: Icons.close_rounded, tooltip: 'Close', onTap: () => Navigator.maybePop(context)),
              Expanded(
                child: Center(
                  child: _GlassChip(icon: Icons.star_border_rounded, label: tr(context, 'Auto light: good')),
                ),
              ),
              _RoundGlass(
                icon: _flash ? Icons.flash_on_rounded : Icons.local_fire_department_outlined,
                tooltip: _flash ? 'Flash on' : 'Flash off',
                active: _flash,
                onTap: () {
                  setState(() => _flash = !_flash);
                  showToast(context, _flash ? 'Flash on' : 'Flash off', icon: Icons.flash_on_rounded);
                },
              ),
            ]),
          ),
          // Viewfinder
          Expanded(
            child: LayoutBuilder(builder: (context, box) {
              final w = box.maxWidth, h = box.maxHeight;
              final Size frame = t == PhotoTarget.cover
                  ? Size(w - 32, (w - 32) * 5 / 12)
                  : Size(math.min(w - 70, h - 120), math.min(w - 70, h - 120));
              final top = math.max(12.0, (h - frame.height) / 2 - 40);
              return ClipRect(
                child: Stack(children: [
                  Positioned.fill(
                    child: AnimatedScale(
                      scale: zoomScale,
                      duration: const Duration(milliseconds: 200),
                      child: Transform.flip(
                        flipX: _front,
                        child: MockPhotoView(scene, size: h, width: w, radius: 0),
                      ),
                    ),
                  ),
                  Positioned(
                    left: (w - frame.width) / 2,
                    top: top,
                    child: CustomPaint(
                      size: frame,
                      painter: _DashedRectPainter(color: const Color(0xE6FFFFFF), radius: 16),
                    ),
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    top: top + frame.height + 20,
                    child: Center(
                      child: _GlassChip(icon: Icons.check_circle_outline_rounded, label: tr(context, hint), bg: const Color(0x8C000000), vertical: 7),
                    ),
                  ),
                  Positioned.fill(
                    child: IgnorePointer(
                      child: AnimatedOpacity(
                        opacity: _shooting ? 0.85 : 0,
                        duration: const Duration(milliseconds: 120),
                        child: const ColoredBox(color: Colors.white),
                      ),
                    ),
                  ),
                ]),
              );
            }),
          ),
          // Zoom
          Padding(
            padding: const EdgeInsets.only(top: 12, bottom: 14),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              for (var i = 0; i < 3; i++) ...[
                if (i > 0) const SizedBox(width: 8),
                GestureDetector(
                  onTap: () => setState(() => _zoom = i),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(color: i == _zoom ? const Color(0xE6FFFFFF) : _glass, borderRadius: BorderRadius.circular(14)),
                    child: Text(const ['0.5×', '1×', '2×'][i],
                        style: AppText.caption.copyWith(fontWeight: FontWeight.w700, color: i == _zoom ? _camBg : Colors.white)),
                  ),
                ),
              ],
            ]),
          ),
          // Controls
          Padding(
            padding: const EdgeInsets.fromLTRB(36, 0, 36, 16),
            child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Tooltip(
                message: tr(context, 'Choose from gallery'),
                child: GestureDetector(
                  onTap: () => Navigator.pop(context, const _Picked.switchTo(PhotoSource.gallery)),
                  child: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.white, width: 2)),
                    child: MockPhotoView(defaultPhotoFor(PhotoTarget.product, PhotoSource.gallery), size: 44, radius: 10),
                  ),
                ),
              ),
              Semantics(
                button: true,
                label: tr(context, 'Take photo'),
                child: GestureDetector(
                  onTap: _shoot,
                  child: Container(
                    width: 80,
                    height: 80,
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 4)),
                    child: AnimatedScale(
                      scale: _shooting ? 0.85 : 1,
                      duration: const Duration(milliseconds: 120),
                      child: const DecoratedBox(decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle)),
                    ),
                  ),
                ),
              ),
              _RoundGlass(
                icon: Icons.cached_rounded,
                size: 48,
                tooltip: 'Flip camera',
                onTap: () => setState(() => _front = !_front),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _RoundGlass extends StatelessWidget {
  const _RoundGlass({required this.icon, required this.onTap, this.size = 40, this.tooltip, this.active = false});
  final IconData icon;
  final VoidCallback onTap;
  final double size;
  final String? tooltip;
  final bool active;

  @override
  Widget build(BuildContext context) => Tooltip(
        message: tooltip == null ? '' : tr(context, tooltip!),
        child: Material(
          color: active ? const Color(0xE6FFFFFF) : _glass,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: SizedBox(
              width: size,
              height: size,
              child: Icon(icon, size: size * 0.45, color: active ? _camBg : Colors.white),
            ),
          ),
        ),
      );
}

class _GlassChip extends StatelessWidget {
  const _GlassChip({required this.icon, required this.label, this.bg = _glass, this.vertical = 5});
  final IconData icon;
  final String label;
  final Color bg;
  final double vertical;

  @override
  Widget build(BuildContext context) => Container(
        padding: EdgeInsets.symmetric(horizontal: 12, vertical: vertical),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(14)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 14, color: Colors.white),
          const SizedBox(width: 6),
          Flexible(child: Text(label, style: AppText.caption.copyWith(fontWeight: FontWeight.w600, color: Colors.white))),
        ]),
      );
}

// ══════════════════════════════════════════════════════════════════
// Gallery (MQ1g · PF2g · PF2lg)
// ══════════════════════════════════════════════════════════════════
const _galleryTints = [
  Color(0xFFD98C66), Color(0xFFF2D9B2), Color(0xFF997359), Color(0xFFE5999E), Color(0xFFF2D9B2), //
  Color(0xFFBFD1E5), Color(0xFFFAE599), Color(0xFF809973), Color(0xFFF2BF80), Color(0xFFB28073), //
  Color(0xFFE0E0E5), Color(0xFFFAB266), Color(0xFFCCB299), Color(0xFF99B2CC), Color(0xFFE5CCBF),
];
const _galleryEmoji = ['🍰', '🥖', '☕', '🧁', '', '🍩', '🍋', '🥗', '🥯', '🍪', '🍽️', '🥭', '🍞', '🧋', '🍮'];

List<MockPhoto> _galleryPhotos(PhotoTarget t) => [
      for (var i = 0; i < _galleryTints.length; i++)
        i == 4
            ? defaultPhotoFor(t, PhotoSource.gallery)
            : MockPhoto(
                emoji: _galleryEmoji[i],
                tint: _galleryTints[i],
                label: 'IMG_${2030 + i}.jpg',
                dims: '3024×4032',
              ),
    ];

class _GalleryScreen extends StatefulWidget {
  const _GalleryScreen({required this.target});
  final PhotoTarget target;

  @override
  State<_GalleryScreen> createState() => _GalleryScreenState();
}

class _GalleryScreenState extends State<_GalleryScreen> {
  late final List<MockPhoto> _all = _galleryPhotos(widget.target);
  late MockPhoto? _selected = _all[4];
  int _tab = 0;

  List<MockPhoto> get _shown => switch (_tab) {
        1 => _all.reversed.toList(),
        2 => [_all[4], _all[0], _all[8], _all[11]],
        _ => _all,
      };

  @override
  Widget build(BuildContext context) {
    final t = widget.target;
    final title = switch (t) {
      PhotoTarget.product => 'Choose photo',
      PhotoTarget.cover => 'Choose cover',
      PhotoTarget.logo => 'Choose logo',
    };
    final tip = switch (t) {
      PhotoTarget.product => 'Tip: pick a bright, square-ish photo. You can crop next.',
      PhotoTarget.cover => 'Tip: pick a wide photo of your shop or best-sellers.',
      PhotoTarget.logo => 'Tip: pick a square logo with a plain background.',
    };
    final sel = _selected;
    return Scaffold(
      backgroundColor: AppColors.bgMuted,
      appBar: MerchantBar(title),
      body: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const SizedBox(height: 12),
        _ChipTabs(
          labels: const ['Recents', 'Albums', 'Favourites'],
          selected: _tab,
          onSelected: (i) => setState(() => _tab = i),
        ),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(children: [
            Icon(Icons.info_outline_rounded, size: 14, color: AppColors.textSecondary),
            const SizedBox(width: 6),
            Expanded(child: T(tip, style: AppText.caption)),
          ]),
        ),
        const SizedBox(height: 12),
        Expanded(
          child: GridView.builder(
            padding: EdgeInsets.zero,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, mainAxisSpacing: 3, crossAxisSpacing: 3),
            itemCount: _shown.length,
            itemBuilder: (context, i) {
              final p = _shown[i];
              final on = identical(p, sel);
              return LayoutBuilder(builder: (context, box) {
                final s = box.maxWidth;
                return GestureDetector(
                  onTap: () => setState(() => _selected = on ? null : p),
                  child: Stack(children: [
                    MockPhotoView(p, size: s, radius: 0),
                    if (on)
                      Positioned.fill(
                        child: DecoratedBox(decoration: BoxDecoration(border: Border.all(color: AppColors.textLink, width: 4))),
                      ),
                    Positioned(
                      right: 8,
                      top: 8,
                      child: Container(
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: on ? AppColors.actionPrimary : const Color(0x40FFFFFF),
                          border: on ? null : Border.all(color: Colors.white, width: 2),
                        ),
                        child: on ? const Icon(Icons.check_rounded, size: 14, color: Colors.white) : null,
                      ),
                    ),
                  ]),
                );
              });
            },
          ),
        ),
        Container(
          padding: EdgeInsets.fromLTRB(16, 12, 16, 12 + MediaQuery.paddingOf(context).bottom),
          decoration: BoxDecoration(color: AppColors.bgCanvas, border: Border(top: BorderSide(color: AppColors.borderDefault))),
          child: Row(children: [
            if (sel != null) ...[MockPhotoView(sel, size: 44, radius: 10), const SizedBox(width: 12)],
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                T(sel == null ? 'No photo selected' : '1 photo selected', style: AppText.bodyStrong.copyWith(fontWeight: FontWeight.w700)),
                Text(sel == null ? tr(context, 'Tap a photo to select it') : '${sel.label} · ${sel.dims}',
                    style: AppText.caption.copyWith(fontSize: 11, fontWeight: FontWeight.w400)),
              ]),
            ),
            const SizedBox(width: 12),
            AppButton(
              label: 'Next',
              expand: false,
              onPressed: sel == null ? null : () => Navigator.pop(context, _Picked.photo(sel)),
            ),
          ]),
        ),
      ]),
    );
  }
}

/// Rounded tab chips (red outline when selected) — gallery / files sources.
class _ChipTabs extends StatelessWidget {
  const _ChipTabs({required this.labels, required this.selected, required this.onSelected, this.icons});
  final List<String> labels;
  final List<IconData>? icons;
  final int selected;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(children: [
          for (var i = 0; i < labels.length; i++) ...[
            if (i > 0) const SizedBox(width: 8),
            Material(
              color: i == selected ? AppColors.actionPrimarySubtle : AppColors.bgCanvas,
              shape: StadiumBorder(side: BorderSide(color: i == selected ? AppColors.textLink : AppColors.borderDefault)),
              child: InkWell(
                customBorder: const StadiumBorder(),
                onTap: () => onSelected(i),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    if (icons != null) ...[
                      Icon(icons![i], size: 15, color: i == selected ? AppColors.textLink : AppColors.textSecondary),
                      const SizedBox(width: 6),
                    ],
                    Text(tr(context, labels[i]),
                        style: AppText.label.copyWith(color: i == selected ? AppColors.textLink : AppColors.textPrimary)),
                  ]),
                ),
              ),
            ),
          ],
        ]),
      );
}

// ══════════════════════════════════════════════════════════════════
// Files (MQ1f)
// ══════════════════════════════════════════════════════════════════
class _MockFile {
  const _MockFile(this.name, this.size, this.dims, this.when, {this.photo, this.problem});
  final String name, size, dims, when;
  final MockPhoto? photo;

  /// 'Not a photo' or 'too large (max 10 MB)' — row is disabled.
  final String? problem;
}

List<_MockFile> _filesFor(PhotoTarget t, int source) {
  final base = defaultPhotoFor(t, PhotoSource.files);
  MockPhoto ph(String name, String dims, {Color? tint}) => MockPhoto(
        emoji: base.emoji,
        tint: tint ?? base.tint,
        label: name,
        dims: dims,
        repeat: base.repeat,
        logoText: base.logoText,
      );
  final List<_MockFile> all = switch (t) {
    PhotoTarget.product => [
        _MockFile('croissant_cover.jpg', '1.2 MB', '1080×1080', 'Today', photo: ph('croissant_cover.jpg', '1080×1080')),
        _MockFile('almond_top_view.png', '2.8 MB', '2048×2048', 'Yesterday', photo: ph('almond_top_view.png', '2048×2048', tint: const Color(0xFFF2D9B2))),
        _MockFile('pastry_tray.heic', '3.4 MB', '4032×3024', '21 Sep', photo: ph('pastry_tray.heic', '4032×3024', tint: const Color(0xFFF2BF80))),
        const _MockFile('menu_price_list.pdf', '', '', 'PDF', problem: 'Not a photo'),
        const _MockFile('latte_art_big.jpg', '14.6 MB', '', '', problem: 'too large (max 10 MB)'),
      ],
    PhotoTarget.cover => [
        _MockFile('shopfront_wide.jpg', '2.1 MB', '2400×1000', 'Today', photo: ph('shopfront_wide.jpg', '2400×1000')),
        _MockFile('bakery_shelf.jpg', '3.0 MB', '4032×1816', 'Yesterday', photo: ph('bakery_shelf.jpg', '4032×1816', tint: const Color(0xFFC98A55))),
        _MockFile('counter_view.heic', '3.6 MB', '4032×3024', '21 Sep', photo: ph('counter_view.heic', '4032×3024', tint: const Color(0xFFE8B985))),
        const _MockFile('menu_price_list.pdf', '', '', 'PDF', problem: 'Not a photo'),
        const _MockFile('shop_tour.jpg', '12.4 MB', '', '', problem: 'too large (max 10 MB)'),
      ],
    PhotoTarget.logo => [
        _MockFile('hera_logo.png', '0.4 MB', '1024×1024', 'Today', photo: ph('hera_logo.png', '1024×1024')),
        _MockFile('hera_logo_cream.png', '0.5 MB', '1200×1200', 'Yesterday', photo: ph('hera_logo_cream.png', '1200×1200', tint: const Color(0xFFF7E1C5))),
        _MockFile('sign_photo.jpg', '2.2 MB', '3024×3024', '21 Sep', photo: ph('sign_photo.jpg', '3024×3024', tint: const Color(0xFFE5CCBF))),
        const _MockFile('brand_guide.pdf', '', '', 'PDF', problem: 'Not a photo'),
        const _MockFile('logo_print.jpg', '18.2 MB', '', '', problem: 'too large (max 10 MB)'),
      ],
  };
  return switch (source) {
    1 => [all[1], all[3]],
    2 => [all[2]],
    _ => all,
  };
}

class _FilesScreen extends StatefulWidget {
  const _FilesScreen({required this.target});
  final PhotoTarget target;

  @override
  State<_FilesScreen> createState() => _FilesScreenState();
}

class _FilesScreenState extends State<_FilesScreen> {
  int _source = 0;
  late List<_MockFile> _files = _filesFor(widget.target, 0);
  late _MockFile? _sel = _files.first;

  void _setSource(int i) => setState(() {
        _source = i;
        _files = _filesFor(widget.target, i);
        _sel = _files.firstWhere((f) => f.problem == null);
      });

  @override
  Widget build(BuildContext context) {
    final folder = switch (widget.target) {
      PhotoTarget.product => 'Product photos',
      PhotoTarget.cover => 'Store photos',
      PhotoTarget.logo => 'Logos',
    };
    final root = const ['Downloads', 'My Drive', 'iCloud Drive'][_source];
    final note = widget.target == PhotoTarget.cover
        ? 'JPG, PNG or HEIC up to 10 MB. Wide photos at least 1200×500 px look best.'
        : 'JPG, PNG or HEIC up to 10 MB. Square photos at least 800×800 px look best.';
    final sel = _sel;
    return Scaffold(
      backgroundColor: AppColors.bgMuted,
      appBar: const MerchantBar('Import from files'),
      body: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Expanded(
          child: ListView(padding: const EdgeInsets.only(top: 14, bottom: 24), children: [
            _ChipTabs(
              labels: const ['On this phone', 'Google Drive', 'iCloud'],
              icons: const [Icons.phone_iphone_rounded, Icons.folder_outlined, Icons.public_rounded],
              selected: _source,
              onSelected: _setSource,
            ),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(children: [
                Icon(Icons.folder_outlined, size: 16, color: AppColors.textSecondary),
                const SizedBox(width: 6),
                T(root, style: AppText.label.copyWith(fontWeight: FontWeight.w500, color: AppColors.textSecondary)),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 4),
                  child: Icon(Icons.chevron_right_rounded, size: 16, color: AppColors.textSecondary),
                ),
                Flexible(child: T(folder, style: AppText.label.copyWith(fontWeight: FontWeight.w700))),
              ]),
            ),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Container(
                decoration: BoxDecoration(
                  color: AppColors.bgCanvas,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.borderDefault),
                ),
                clipBehavior: Clip.antiAlias,
                child: Material(
                  color: Colors.transparent,
                  child: Column(children: [
                    for (var i = 0; i < _files.length; i++) ...[
                      if (i > 0) Divider(height: 1, color: AppColors.borderDefault),
                      _fileRow(_files[i]),
                    ],
                  ]),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(color: AppColors.infoBg, borderRadius: BorderRadius.circular(12)),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Icon(Icons.info_outline_rounded, size: 16, color: AppColors.info),
                  const SizedBox(width: 8),
                  Expanded(child: T(note, style: AppText.caption.copyWith(fontWeight: FontWeight.w400, color: AppColors.textBody))),
                ]),
              ),
            ),
          ]),
        ),
        Container(
          padding: EdgeInsets.fromLTRB(16, 12, 16, 12 + MediaQuery.paddingOf(context).bottom),
          decoration: BoxDecoration(color: AppColors.bgCanvas, border: Border(top: BorderSide(color: AppColors.borderDefault))),
          child: AppButton(
            label: sel == null ? 'Import' : trn(context, 'Import {name}', {'name': sel.name}),
            onPressed: sel?.photo == null ? null : () => Navigator.pop(context, _Picked.photo(sel!.photo!)),
          ),
        ),
      ]),
    );
  }

  Widget _fileRow(_MockFile f) {
    final on = identical(f, _sel);
    final disabled = f.problem != null;
    final String sub;
    if (f.problem == 'Not a photo') {
      sub = '${tr(context, 'Not a photo')} · ${f.when}';
    } else if (disabled) {
      sub = '${f.size} · ${tr(context, f.problem!)}';
    } else {
      sub = '${f.size} · ${f.dims} · ${tr(context, f.when)}';
    }
    return InkWell(
      onTap: () {
        if (disabled) {
          showToast(context, f.problem == 'Not a photo' ? 'That file isn’t a photo' : 'That photo is over 10 MB', icon: Icons.error_outline_rounded);
          return;
        }
        setState(() => _sel = f);
      },
      child: Container(
        color: on ? AppColors.actionPrimarySubtle : null,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(children: [
          if (f.photo != null)
            MockPhotoView(f.photo!, size: 44, radius: 10)
          else
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(color: AppColors.bgSubtle, borderRadius: BorderRadius.circular(10)),
              child: Icon(Icons.insert_drive_file_outlined, size: 22, color: AppColors.textDisabled),
            ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(f.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.bodyLarge.copyWith(fontWeight: FontWeight.w600, color: disabled ? AppColors.textDisabled : AppColors.textPrimary)),
              Text(sub,
                  style: AppText.caption.copyWith(
                    fontSize: 11,
                    fontWeight: FontWeight.w400,
                    color: f.problem != null && f.problem != 'Not a photo' ? AppColors.red400 : (disabled ? AppColors.textDisabled : AppColors.textSecondary),
                  )),
            ]),
          ),
          const SizedBox(width: 8),
          Icon(on ? Icons.radio_button_checked : Icons.radio_button_off,
              size: 22, color: on ? AppColors.actionPrimary : (disabled ? AppColors.borderDefault : AppColors.borderStrong)),
        ]),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════
// Crop (MQ1k · PF2k · PF2lk)
// ══════════════════════════════════════════════════════════════════
class _CropScreen extends StatefulWidget {
  const _CropScreen({required this.photo, required this.target, required this.retake});
  final MockPhoto photo;
  final PhotoTarget target;
  final bool retake;

  @override
  State<_CropScreen> createState() => _CropScreenState();
}

class _CropScreenState extends State<_CropScreen> {
  int _turns = 0;
  bool _fixed = false;
  double _scale = 1, _startScale = 1;
  Offset _offset = Offset.zero, _startOffset = Offset.zero, _startFocal = Offset.zero;

  // Last laid-out geometry, used to turn the on-screen frame into a crop.
  Rect _frame = Rect.zero;
  Size _view = Size.zero, _img = Size.zero;

  /// The crop frame as fractions (0–1) of the whole photo.
  Rect get _cropFraction {
    final iw = _img.width * _scale, ih = _img.height * _scale;
    if (iw <= 0 || ih <= 0) return const Rect.fromLTWH(0, 0, 1, 1);
    final left = _view.width / 2 + _offset.dx - iw / 2;
    final top = _view.height / 2 + _offset.dy - ih / 2;
    final l = ((_frame.left - left) / iw).clamp(0.0, 1.0);
    final t = ((_frame.top - top) / ih).clamp(0.0, 1.0);
    final r = ((_frame.right - left) / iw).clamp(0.0, 1.0);
    final b = ((_frame.bottom - top) / ih).clamp(0.0, 1.0);
    return Rect.fromLTRB(l, t, r, b);
  }

  PhotoTarget get t => widget.target;

  @override
  Widget build(BuildContext context) {
    final title = switch (t) {
      PhotoTarget.product => 'Crop photo',
      PhotoTarget.cover => 'Crop cover',
      PhotoTarget.logo => 'Crop logo',
    };
    final use = switch (t) {
      PhotoTarget.product => 'Use photo',
      PhotoTarget.cover => 'Use cover',
      PhotoTarget.logo => 'Use logo',
    };
    final hint = t == PhotoTarget.logo ? 'Pinch to zoom · the circle shows how it looks in the app' : 'Pinch to zoom · drag to move';
    final photo = widget.photo.copyWith(turns: _turns, enhanced: _fixed);
    return Scaffold(
      backgroundColor: _camBg,
      body: SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(children: [
              _RoundGlass(icon: Icons.close_rounded, tooltip: 'Close', onTap: () => Navigator.maybePop(context)),
              Expanded(
                child: Text(tr(context, title),
                    textAlign: TextAlign.center, style: AppText.title.copyWith(fontSize: 17, color: Colors.white)),
              ),
              const SizedBox(width: 40),
            ]),
          ),
          Expanded(
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Flexible(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 440),
                  child: LayoutBuilder(builder: (context, box) {
                    final w = box.maxWidth, h = box.maxHeight;
                    final Rect crop;
                    if (t == PhotoTarget.cover) {
                      final cw = w - 24, ch = (w - 24) * 5 / 12;
                      crop = Rect.fromLTWH(12, (h - ch) / 2, cw, ch);
                    } else {
                      final s = math.min(w - 60, h - 40);
                      crop = Rect.fromLTWH((w - s) / 2, (h - s) / 2, s, s);
                    }
                    var imgW = t == PhotoTarget.cover ? w + 40 : math.max(w + 50, h);
                    var imgH = t == PhotoTarget.cover ? h : math.max(w + 50, h);
                    // A real photo keeps its own shape: smallest size that still
                    // covers the frame, so the crop matches what's saved.
                    final px = MemoryPhotos.size(widget.photo.asset);
                    if (px != null && px.width > 0 && px.height > 0) {
                      final a = px.width / px.height;
                      imgH = math.max(crop.height, crop.width / a);
                      imgW = imgH * a;
                    }
                    _frame = crop;
                    _view = Size(w, h);
                    _img = Size(imgW, imgH);
                    return GestureDetector(
                      onScaleStart: (d) {
                        _startScale = _scale;
                        _startOffset = _offset;
                        _startFocal = d.focalPoint;
                      },
                      onScaleUpdate: (d) => setState(() {
                        _scale = (_startScale * d.scale).clamp(1.0, 3.0);
                        _offset = _startOffset + (d.focalPoint - _startFocal);
                        final maxDx = math.max(0.0, (imgW * _scale - crop.width) / 2);
                        final maxDy = math.max(0.0, (imgH * _scale - crop.height) / 2);
                        _offset = Offset(_offset.dx.clamp(-maxDx, maxDx), _offset.dy.clamp(-maxDy, maxDy));
                      }),
                      onDoubleTap: () => setState(() {
                        _scale = 1;
                        _offset = Offset.zero;
                      }),
                      child: ClipRect(
                        child: Stack(children: [
                          Positioned.fill(child: ColoredBox(color: Color.lerp(widget.photo.tint, _camBg, 0.55)!)),
                          Center(
                            child: Transform.translate(
                              offset: _offset,
                              child: Transform.scale(
                                scale: _scale,
                                child: MockPhotoView(photo, size: imgH, width: imgW, radius: 0),
                              ),
                            ),
                          ),
                          Positioned.fill(child: CustomPaint(painter: _CropOverlayPainter(crop: crop, circle: t.circle))),
                        ]),
                      ),
                    );
                  }),
                ),
              ),
              const SizedBox(height: 12),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: T(hint, textAlign: TextAlign.center, style: AppText.caption.copyWith(color: const Color(0x99FFFFFF))),
              ),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 8, bottom: 16),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
              _Tool(icon: Icons.rotate_right_rounded, label: 'Rotate', onTap: () => setState(() => _turns = (_turns + 1) % 4)),
              const SizedBox(width: 28),
              _Tool(
                icon: Icons.tune_rounded,
                label: t == PhotoTarget.cover ? 'Wide 12:5' : 'Square 1:1',
                onTap: () => showToast(context,
                    t == PhotoTarget.cover ? 'Covers are always cropped wide (12:5)' : 'This photo is always cropped square (1:1)',
                    icon: Icons.info_outline_rounded),
              ),
              const SizedBox(width: 28),
              _Tool(
                icon: _fixed ? Icons.star_rounded : Icons.star_border_rounded,
                label: 'Auto fix',
                active: _fixed,
                onTap: () {
                  setState(() => _fixed = !_fixed);
                  showToast(context, _fixed ? 'Auto fix on · brighter, sharper' : 'Auto fix off', icon: Icons.auto_awesome_outlined);
                },
              ),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Row(children: [
              Expanded(
                child: _CropButton(
                  label: widget.retake ? 'Retake' : 'Choose another',
                  color: _glass,
                  onTap: () => Navigator.pop(context, const _Cropped.again()),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _CropButton(label: use, color: AppColors.actionPrimary, onTap: () => Navigator.pop(context, _Cropped(photo.copyWith(crop: _cropFraction)))),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _Tool extends StatelessWidget {
  const _Tool({required this.icon, required this.label, required this.onTap, this.active = false});
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool active;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 76,
        child: Column(children: [
          Material(
            color: active ? const Color(0xE6FFFFFF) : _glass,
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onTap,
              child: SizedBox(width: 48, height: 48, child: Icon(icon, size: 22, color: active ? _camBg : Colors.white)),
            ),
          ),
          const SizedBox(height: 6),
          Text(tr(context, label),
              textAlign: TextAlign.center,
              style: AppText.caption.copyWith(fontSize: 11, color: const Color(0xBFFFFFFF))),
        ]),
      );
}

class _CropButton extends StatelessWidget {
  const _CropButton({required this.label, required this.color, required this.onTap});
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: color,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: SizedBox(
            height: 52,
            child: Center(
              child: Text(tr(context, label),
                  maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.button.copyWith(fontSize: 15, color: Colors.white)),
            ),
          ),
        ),
      );
}

// ── Painters ─────────────────────────────────────────────────────
/// Dims outside [crop], draws the white frame, thirds grid and corner handles
/// (+ a dashed circle guide for logos).
class _CropOverlayPainter extends CustomPainter {
  _CropOverlayPainter({required this.crop, required this.circle});
  final Rect crop;
  final bool circle;

  @override
  void paint(Canvas canvas, Size size) {
    final dim = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(Offset.zero & size)
      ..addRect(crop);
    canvas.drawPath(dim, Paint()..color = const Color(0x8C000000));

    final grid = Paint()
      ..color = const Color(0x66FFFFFF)
      ..strokeWidth = 1;
    for (var i = 1; i < 3; i++) {
      final x = crop.left + crop.width * i / 3;
      final y = crop.top + crop.height * i / 3;
      canvas.drawLine(Offset(x, crop.top), Offset(x, crop.bottom), grid);
      canvas.drawLine(Offset(crop.left, y), Offset(crop.right, y), grid);
    }
    canvas.drawRect(
        crop,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2);

    if (circle) {
      final path = Path()..addOval(crop.deflate(4));
      _drawDashed(canvas, path, Paint()
        ..color = const Color(0x99FFFFFF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5, dash: 5, gap: 4);
    }

    final handle = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4;
    const hs = 26.0;
    for (final c in [crop.topLeft, crop.topRight, crop.bottomLeft, crop.bottomRight]) {
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: c + Offset(c.dx == crop.left ? 11 : -11, c.dy == crop.top ? 11 : -11), width: hs, height: hs), const Radius.circular(4)), handle);
    }
  }

  @override
  bool shouldRepaint(_CropOverlayPainter old) => old.crop != crop || old.circle != circle;
}

class _DashedRectPainter extends CustomPainter {
  _DashedRectPainter({required this.color, this.radius = 16});
  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()..addRRect(RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius)));
    _drawDashed(canvas, path, Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2, dash: 8, gap: 6);
  }

  @override
  bool shouldRepaint(_DashedRectPainter old) => old.color != color || old.radius != radius;
}

void _drawDashed(Canvas canvas, Path path, Paint paint, {required double dash, required double gap}) {
  for (final m in path.computeMetrics()) {
    var d = 0.0;
    while (d < m.length) {
      canvas.drawPath(m.extractPath(d, math.min(d + dash, m.length)), paint);
      d += dash + gap;
    }
  }
}

// ══════════════════════════════════════════════════════════════════
// Camera on web — the device camera (getUserMedia) with the target's frame
// (square for product / logo, wide 12:5 for the cover). The first time, the
// browser asks for permission. Shutter → crop; the gallery button switches
// to the file picker.
// ══════════════════════════════════════════════════════════════════
class _RealCameraScreen extends StatefulWidget {
  const _RealCameraScreen({required this.target});
  final PhotoTarget target;

  @override
  State<_RealCameraScreen> createState() => _RealCameraScreenState();
}

class _RealCameraScreenState extends State<_RealCameraScreen> {
  final _cam = PhotoPicker.createCamera();
  CameraStart? _state; // null = starting
  bool _front = false, _busy = false;

  PhotoTarget get t => widget.target;

  @override
  void initState() {
    super.initState();
    // Logo / sign shots usually use the back camera; laptops only have one.
    _start();
  }

  @override
  void dispose() {
    _cam.stop();
    super.dispose();
  }

  Future<void> _start() async {
    setState(() => _state = null);
    var r = await _cam.start(front: _front);
    // No back camera (laptop) → use the one there is.
    if (r == CameraStart.noCamera && !_front) {
      _front = true;
      r = await _cam.start(front: true);
    }
    if (mounted) setState(() => _state = r);
  }

  Future<void> _shoot() async {
    if (_busy || _state != CameraStart.ok) return;
    setState(() => _busy = true);
    final bytes = await _cam.capture();
    if (!mounted) return;
    setState(() => _busy = false);
    if (bytes == null) {
      showToast(context, 'Camera isn’t ready yet · try again', icon: Icons.info_outline_rounded);
      return;
    }
    final photo = await _realPhoto(context, bytes, t, label: 'Camera photo');
    if (photo == null || !mounted) return;
    _cam.stop();
    Navigator.pop(context, _Picked.photo(photo));
  }

  @override
  Widget build(BuildContext context) {
    final ok = _state == CameraStart.ok;
    final hint = switch (t) {
      PhotoTarget.product => 'Centre the product in the square',
      PhotoTarget.cover => 'Fit your shopfront inside the wide frame',
      PhotoTarget.logo => 'Centre your logo in the square',
    };
    return Scaffold(
      backgroundColor: _camBg,
      body: SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(children: [
              _RoundGlass(icon: Icons.close_rounded, tooltip: 'Close', onTap: () => Navigator.maybePop(context)),
              const Spacer(),
            ]),
          ),
          Expanded(
            child: LayoutBuilder(builder: (context, box) {
              final w = box.maxWidth, h = box.maxHeight;
              final Rect frame;
              if (t == PhotoTarget.cover) {
                final fw = w - 32, fh = (w - 32) * 5 / 12;
                frame = Rect.fromLTWH(16, (h - fh) / 2, fw, fh);
              } else {
                final s = math.min(w - 48, h - 48);
                frame = Rect.fromLTWH((w - s) / 2, (h - s) / 2, s, s);
              }
              return Stack(fit: StackFit.expand, children: [
                if (_state != CameraStart.denied && _state != CameraStart.noCamera && _state != CameraStart.failed) _cam.view(),
                if (ok) IgnorePointer(child: CustomPaint(painter: _CropOverlayPainter(crop: frame, circle: t.circle))),
                if (_state == null) const Center(child: CircularProgressIndicator(color: Colors.white)),
                if (_state != null && !ok) _problem(),
              ]);
            }),
          ),
          const SizedBox(height: 14),
          T(ok ? hint : 'Camera is off', textAlign: TextAlign.center, style: AppText.bodyStrong.copyWith(color: Colors.white)),
          const SizedBox(height: 18),
          Padding(
            padding: const EdgeInsets.fromLTRB(32, 0, 32, 24),
            child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              _RoundGlass(
                icon: Icons.photo_library_outlined,
                size: 48,
                tooltip: 'Choose from gallery',
                onTap: () {
                  _cam.stop();
                  Navigator.pop(context, const _Picked.switchTo(PhotoSource.gallery));
                },
              ),
              Semantics(
                button: true,
                label: tr(context, 'Take photo'),
                child: GestureDetector(
                  onTap: _shoot,
                  child: AnimatedOpacity(
                    duration: const Duration(milliseconds: 200),
                    opacity: ok && !_busy ? 1 : 0.4,
                    child: Container(
                      width: 76,
                      height: 76,
                      padding: const EdgeInsets.all(5),
                      decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 4)),
                      child: const DecoratedBox(decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle)),
                    ),
                  ),
                ),
              ),
              _RoundGlass(
                icon: Icons.cameraswitch_outlined,
                size: 48,
                tooltip: 'Switch camera',
                onTap: () {
                  _front = !_front;
                  _start();
                },
              ),
            ]),
          ),
        ]),
      ),
    );
  }

  /// Permission blocked / no camera / camera busy — with a way forward.
  Widget _problem() {
    final (title, body) = switch (_state) {
      CameraStart.denied => (
          'Camera access is blocked',
          'Allow the camera for this site (lock icon in the address bar), then try again — or choose a photo instead.'
        ),
      CameraStart.noCamera => ('No camera found', 'Connect a camera, or choose a photo from your files instead.'),
      _ => ('Camera didn’t start', 'Close other apps using the camera and try again, or choose a photo instead.'),
    };
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.no_photography_outlined, size: 44, color: Color(0x99FFFFFF)),
          const SizedBox(height: 14),
          T(title, textAlign: TextAlign.center, style: AppText.title.copyWith(color: Colors.white)),
          const SizedBox(height: 6),
          T(body, textAlign: TextAlign.center, style: AppText.body.copyWith(color: const Color(0x99FFFFFF))),
          const SizedBox(height: 18),
          AppButton(
            label: 'Choose a photo instead',
            icon: Icons.photo_library_outlined,
            onPressed: () => Navigator.pop(context, const _Picked.switchTo(PhotoSource.gallery)),
          ),
          const SizedBox(height: 6),
          TextButton(onPressed: _start, child: T('Try again', style: AppText.label.copyWith(color: Colors.white))),
        ]),
      ),
    );
  }
}
