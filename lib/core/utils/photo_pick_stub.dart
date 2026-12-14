import 'dart:typed_data';

import 'package:flutter/widgets.dart';

import 'photo_pick.dart';

bool get supported => false;

Future<Uint8List?> pickFile({bool camera = false}) async => null;

LiveCamera createCamera() => _NoCamera();

class _NoCamera implements LiveCamera {
  @override
  Future<CameraStart> start({required bool front}) async => CameraStart.noCamera;
  @override
  Widget view() => const SizedBox.shrink();
  @override
  Future<Uint8List?> capture() async => null;
  @override
  void stop() {}
}
