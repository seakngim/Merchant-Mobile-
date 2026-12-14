import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import 'photo_pick_stub.dart' if (dart.library.js_interop) 'photo_pick_web.dart' as impl;

/// Real photo sources in the browser — the system file picker and the
/// device camera (getUserMedia). Elsewhere [supported] is false and the app
/// keeps its mock camera / gallery / files screens.
abstract final class PhotoPicker {
  static bool get supported => impl.supported;

  /// Opens the system file picker for one image. Null when cancelled.
  static Future<Uint8List?> pickFile({bool camera = false}) => impl.pickFile(camera: camera);

  /// Live camera for the Take photo screen.
  static LiveCamera createCamera() => impl.createCamera();

  /// Reads the image size. Returns (size, null) when usable, else
  /// (null, English message) — not an image, over [maxMb], or under [min].
  static Future<(Size?, String?)> inspect(Uint8List bytes, {required int maxMb, required Size min}) async {
    if (bytes.lengthInBytes > maxMb * 1024 * 1024) return (null, 'Photo is too large · max $maxMb MB');
    try {
      final codec = await ui.instantiateImageCodec(bytes);
      final frame = await codec.getNextFrame();
      final s = Size(frame.image.width.toDouble(), frame.image.height.toDouble());
      frame.image.dispose();
      if (s.width < min.width || s.height < min.height) {
        return (null, 'Photo is too small · use one at least ${min.width.round()} × ${min.height.round()} px');
      }
      return (s, null);
    } catch (_) {
      return (null, 'That file isn’t a photo we can read · use JPG or PNG');
    }
  }
}

enum CameraStart { ok, denied, noCamera, failed }

/// A live camera preview (web: a <video> element inside the Flutter page).
abstract class LiveCamera {
  Future<CameraStart> start({required bool front});
  Widget view();
  Future<Uint8List?> capture();
  void stop();
}
