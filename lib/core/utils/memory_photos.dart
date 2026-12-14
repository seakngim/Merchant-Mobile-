import 'dart:typed_data';

import 'package:flutter/widgets.dart';

/// Real photos picked this session (camera / file picker), kept in memory —
/// the app has no server to upload to. They travel through the app's
/// existing `asset` fields as `mem:N` keys, so products, the store logo and
/// cover show the real picture everywhere an asset image is shown.
abstract final class MemoryPhotos {
  static final _bytes = <String, Uint8List>{};
  static final _sizes = <String, Size>{};
  static int _next = 1;

  static String add(Uint8List bytes, Size pixels) {
    final key = 'mem:${_next++}';
    _bytes[key] = bytes;
    _sizes[key] = pixels;
    return key;
  }

  static bool isMemory(String? asset) => asset != null && asset.startsWith('mem:');
  static Uint8List? bytes(String? asset) => asset == null ? null : _bytes[asset];
  static Size? size(String? asset) => asset == null ? null : _sizes[asset];
}

/// An `asset` image: a picked real photo ("mem:…") or a bundled asset.
Widget assetOrMemoryImage(String asset, {double? width, double? height, BoxFit fit = BoxFit.cover, ImageErrorWidgetBuilder? errorBuilder}) {
  final b = MemoryPhotos.bytes(asset);
  if (b != null) return Image.memory(b, width: width, height: height, fit: fit, gaplessPlayback: true, errorBuilder: errorBuilder);
  return Image.asset(asset, width: width, height: height, fit: fit, errorBuilder: errorBuilder);
}
