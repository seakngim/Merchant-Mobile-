import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:web/web.dart' as web;

import 'photo_pick.dart';

bool get supported => true;

// ── File picker ───────────────────────────────────────────────────
Future<Uint8List?> pickFile({bool camera = false}) {
  final done = Completer<Uint8List?>();
  final input = web.HTMLInputElement()
    ..type = 'file'
    ..accept = 'image/*';
  if (camera) input.setAttribute('capture', 'user');
  input.style.display = 'none';
  web.document.body?.append(input);

  void finish(Uint8List? bytes) {
    if (done.isCompleted) return;
    done.complete(bytes);
    input.remove();
  }

  void read() {
    final f = input.files?.item(0);
    if (f == null) {
      finish(null);
      return;
    }
    f.arrayBuffer().toDart.then((b) => finish(b.toDart.asUint8List()), onError: (_) => finish(null));
  }

  input.addEventListener('change', ((web.Event _) => read()).toJS);
  // Chrome / Edge / Safari 16.4+ fire "cancel" when the dialog is closed.
  input.addEventListener('cancel', ((web.Event _) => finish(null)).toJS);
  // Older browsers: the page gets focus back with no file chosen.
  late final JSFunction onFocus;
  onFocus = ((web.Event _) {
    web.window.removeEventListener('focus', onFocus);
    Timer(const Duration(milliseconds: 800), () {
      if ((input.files?.length ?? 0) == 0) finish(null);
    });
  }).toJS;
  web.window.addEventListener('focus', onFocus);

  input.click();
  return done.future;
}

// ── Live camera ───────────────────────────────────────────────────
LiveCamera createCamera() => _WebCamera();

class _WebCamera implements LiveCamera {
  web.HTMLVideoElement? _video;
  web.MediaStream? _stream;
  bool _front = true;

  void _attach() {
    final v = _video, s = _stream;
    if (v == null) return;
    v.style.transform = _front ? 'scaleX(-1)' : 'none';
    if (s != null) {
      v.srcObject = s;
      v.play().toDart.catchError((_) => null);
    }
  }

  @override
  Future<CameraStart> start({required bool front}) async {
    stop();
    _front = front;
    try {
      final constraints = web.MediaStreamConstraints(
        video: {
          'facingMode': front ? 'user' : 'environment',
          'width': {'ideal': 1280},
          'height': {'ideal': 1280},
        }.jsify()!,
        audio: false.toJS,
      );
      _stream = await web.window.navigator.mediaDevices.getUserMedia(constraints).toDart;
      _attach();
      return CameraStart.ok;
    } catch (e) {
      final s = e.toString();
      if (s.contains('NotAllowed') || s.contains('Permission') || s.contains('Security')) return CameraStart.denied;
      if (s.contains('NotFound') || s.contains('Overconstrained') || s.contains('NotReadable')) return CameraStart.noCamera;
      return CameraStart.failed;
    }
  }

  @override
  Widget view() => HtmlElementView.fromTagName(
        tagName: 'video',
        onElementCreated: (Object e) {
          final v = e as web.HTMLVideoElement
            ..autoplay = true
            ..muted = true;
          v.setAttribute('playsinline', '');
          v.style
            ..width = '100%'
            ..height = '100%'
            ..objectFit = 'cover'
            ..backgroundColor = '#0B1120';
          _video = v;
          _attach();
        },
      );

  @override
  Future<Uint8List?> capture() async {
    final v = _video;
    if (v == null || v.videoWidth == 0) return null;
    final w = v.videoWidth, h = v.videoHeight;
    final canvas = web.HTMLCanvasElement()
      ..width = w
      ..height = h;
    final ctx = canvas.getContext('2d') as web.CanvasRenderingContext2D;
    if (_front) {
      // Same as the preview: a selfie looks like a mirror.
      ctx
        ..translate(w.toDouble(), 0)
        ..scale(-1, 1);
    }
    ctx.drawImage(v, 0, 0);
    final url = canvas.toDataURL('image/jpeg', 0.9.toJS);
    return base64Decode(url.substring(url.indexOf(',') + 1));
  }

  @override
  void stop() {
    final s = _stream;
    if (s != null) {
      for (final t in s.getTracks().toDart) {
        t.stop();
      }
    }
    _stream = null;
    _video?.srcObject = null;
  }
}
