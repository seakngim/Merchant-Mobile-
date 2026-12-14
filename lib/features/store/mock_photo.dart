import 'package:flutter/material.dart';

import '../../core/theme/dark_mode.dart';
import '../../core/utils/memory_photos.dart';

/// What the photo is for — sets titles, hints, mock content and crop aspect.
enum PhotoTarget { product, cover, logo }

/// Where the photo comes from (all mock UIs — no camera / picker plugins).
enum PhotoSource { camera, gallery, files }

extension PhotoTargetX on PhotoTarget {
  /// Crop aspect (width / height): product 1:1, cover 12:5 (1200×500), logo 1:1.
  double get aspect => this == PhotoTarget.cover ? 12 / 5 : 1;

  /// Logo is previewed through a circle mask in the crop step.
  bool get circle => this == PhotoTarget.logo;
}

/// A fake photo: a tinted tile with an emoji (or a round text logo).
/// Rendered by [MockPhotoView].
@immutable
class MockPhoto {
  const MockPhoto({
    required this.emoji,
    required this.tint,
    required this.label,
    this.dims = '',
    this.repeat = 1,
    this.logoText,
    this.turns = 0,
    this.enhanced = false,
    this.crop,
    this.asset,
  });

  /// A real photo (camera / file picker) as a `MemoryPhotos` key; null = mock.
  final String? asset;
  bool get isReal => MemoryPhotos.isMemory(asset);

  /// Main subject (e.g. 🥐). Ignored when [logoText] is set.
  final String emoji;

  /// Background colour of the "photo".
  final Color tint;

  /// File name shown in pickers ("IMG_2041.jpg").
  final String label;

  /// "3024×3024".
  final String dims;

  /// How many subjects across (wide cover photos show a shelf of pastries).
  final int repeat;

  /// When set, the photo is a round red logo with this word ("hera").
  final String? logoText;

  /// Quarter turns applied in the crop step.
  final int turns;

  /// "Auto fix" applied in the crop step (slightly brighter).
  final bool enhanced;

  /// Area kept by the crop step, as fractions (0–1) of the full photo.
  /// Null = the whole photo.
  final Rect? crop;

  MockPhoto copyWith({int? turns, bool? enhanced, Rect? crop}) => MockPhoto(
        emoji: emoji,
        tint: tint,
        label: label,
        dims: dims,
        repeat: repeat,
        logoText: logoText,
        turns: turns ?? this.turns,
        enhanced: enhanced ?? this.enhanced,
        crop: crop ?? this.crop,
        asset: asset,
      );
}

/// Renders a [MockPhoto]. [size] is the height; pass [width] for wide covers.
class MockPhotoView extends StatelessWidget {
  const MockPhotoView(this.photo, {super.key, this.size = 56, this.width, this.radius, this.circle = false});
  final MockPhoto photo;
  final double size;
  final double? width, radius;

  /// Clip to a circle (store logo).
  final bool circle;

  @override
  Widget build(BuildContext context) {
    // width: double.infinity (full-width cover) → measure the real width
    // first; an infinite box can't be cropped or drawn.
    if (width != null && !width!.isFinite) {
      return LayoutBuilder(
        builder: (context, box) => MockPhotoView(
          photo,
          size: size,
          width: box.maxWidth.isFinite ? box.maxWidth : size,
          radius: radius,
          circle: circle,
        ),
      );
    }
    final w = width ?? size;
    final short = w < size ? w : size;
    final c = photo.crop;
    Widget box;
    if (c == null || c.width <= 0 || c.height <= 0) {
      box = _full(w, size);
    } else {
      // Show only the cropped part: draw the whole photo bigger and shift it
      // so the crop area fills this box.
      final fullW = w / c.width, fullH = size / c.height;
      box = SizedBox(
        width: w,
        height: size,
        child: ClipRect(
          child: OverflowBox(
            alignment: Alignment.topLeft,
            minWidth: fullW,
            maxWidth: fullW,
            minHeight: fullH,
            maxHeight: fullH,
            child: Transform.translate(offset: Offset(-c.left * fullW, -c.top * fullH), child: _full(fullW, fullH)),
          ),
        ),
      );
    }
    final clipped = circle
        ? ClipOval(child: box)
        : ClipRRect(borderRadius: BorderRadius.circular(radius ?? short * 0.22), child: box);
    return DarkExempt(child: clipped);
  }

  /// The whole (uncropped) photo at [w]×[size].
  Widget _full(double w, double size) {
    final short = w < size ? w : size;
    Widget content;
    if (photo.isReal) {
      content = assetOrMemoryImage(photo.asset!, width: w, height: size);
    } else if (photo.logoText != null) {
      content = Center(child: _Logo(text: photo.logoText!, size: short * 0.82));
    } else if (photo.repeat > 1) {
      content = Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            for (var i = 0; i < photo.repeat; i++)
              Padding(
                padding: EdgeInsets.symmetric(horizontal: short * 0.04),
                child: Text(photo.emoji, style: TextStyle(fontSize: short * 0.42, height: 1)),
              ),
          ]),
        ),
      );
    } else {
      content = Center(child: Text(photo.emoji, style: TextStyle(fontSize: short * 0.5, height: 1)));
    }
    if (photo.turns % 4 != 0) content = RotatedBox(quarterTurns: photo.turns % 4, child: content);

    Widget box = Container(
      width: w,
      height: size,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color.lerp(photo.tint, Colors.white, 0.35)!, photo.tint],
        ),
      ),
      child: content,
    );
    if (photo.enhanced) {
      box = ColorFiltered(
        colorFilter: const ColorFilter.matrix(<double>[
          1.08, 0, 0, 0, 10, //
          0, 1.08, 0, 0, 10, //
          0, 0, 1.08, 0, 10, //
          0, 0, 0, 1, 0, //
        ]),
        child: box,
      );
    }
    return box;
  }
}

/// Red round logo with a word on it ("hera · CO. BAKERY").
class _Logo extends StatelessWidget {
  const _Logo({required this.text, required this.size});
  final String text;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: const Color(0xFFB4211F),
          shape: BoxShape.circle,
          border: Border.all(color: const Color(0xFFF2B8A8), width: size * 0.02),
        ),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(text,
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: size * 0.3, height: 1, letterSpacing: -size * 0.01)),
          SizedBox(height: size * 0.04),
          Text('CO. BAKERY',
              style: TextStyle(color: const Color(0xFFF9C98A), fontWeight: FontWeight.w700, fontSize: size * 0.085, height: 1, letterSpacing: size * 0.008)),
        ]),
      );
}

/// Mock content for each target — the "photo" each source pre-selects.
MockPhoto defaultPhotoFor(PhotoTarget target, PhotoSource source) {
  final name = switch (source) {
    PhotoSource.camera => 'Camera',
    PhotoSource.gallery => switch (target) {
        PhotoTarget.product => 'IMG_2041.jpg',
        PhotoTarget.cover => 'IMG_2107.jpg',
        PhotoTarget.logo => 'hera-logo.png',
      },
    PhotoSource.files => switch (target) {
        PhotoTarget.product => 'croissant_cover.jpg',
        PhotoTarget.cover => 'shopfront_wide.jpg',
        PhotoTarget.logo => 'hera_logo.png',
      },
  };
  return switch (target) {
    PhotoTarget.product => MockPhoto(emoji: '🥐', tint: const Color(0xFFF1D9B5), label: name, dims: '3024×3024'),
    PhotoTarget.cover => MockPhoto(emoji: '🥐', tint: const Color(0xFFD9A066), label: name, dims: '4032×1816', repeat: 5),
    PhotoTarget.logo => MockPhoto(emoji: '', tint: const Color(0xFFFDF0DF), label: name, dims: '1024×1024', logoText: 'hera'),
  };
}
