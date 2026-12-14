import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Red Ant ant mark, drawn from the brand SVG path (61 × 76.6 artboard).
/// No SVG package needed. Use [RedAntLogoTile] for the white-on-red tile.
class RedAntMark extends StatelessWidget {
  const RedAntMark({super.key, this.height = 24, Color? color}) : _color = color;
  final double height;
  final Color? _color;
  Color get color => _color ?? AppColors.brandLogo;

  static const double _w = 61, _h = 76.6;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: height * _w / _h,
        height: height,
        child: CustomPaint(painter: _MarkPainter(color)),
      );
}

/// Rounded brand-red tile with the white ant mark (Figma logo lock-up).
class RedAntLogoTile extends StatelessWidget {
  const RedAntLogoTile({super.key, this.size = 40});
  final double size;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: AppColors.brandLogo, borderRadius: BorderRadius.circular(size * 0.25)),
        child: RedAntMark(height: size * 0.62, color: Colors.white),
      );
}

class _MarkPainter extends CustomPainter {
  _MarkPainter(this.color);
  final Color color;

  static final Path _path = Path()
    ..fillType = PathFillType.nonZero
    ..moveTo(59.291, 15.364)
    ..cubicTo(55.685, 10.731, 49.541, 8.719, 43.673, 8.528)
    ..cubicTo(43.022, 8.504, 42.365, 8.51, 41.715, 8.528)
    ..cubicTo(35.917, 8.719, 30.228, 10.594, 25.32, 13.662)
    ..lineTo(25.314, 13.668)
    ..cubicTo(24.807, 13.985, 24.311, 14.313, 23.822, 14.654)
    ..cubicTo(18.329, 18.498, 14.031, 23.925, 11.302, 30.033)
    ..cubicTo(11.326, 29.806, 11.35, 29.579, 11.38, 29.352)
    ..cubicTo(11.816, 26.11, 12.926, 22.988, 14.544, 20.152)
    ..cubicTo(16.025, 17.561, 17.929, 15.221, 20.132, 13.209)
    ..cubicTo(22.538, 11.006, 25.308, 9.239, 28.276, 7.895)
    ..cubicTo(31.314, 6.516, 34.556, 5.591, 37.852, 5.077)
    ..cubicTo(39.535, 4.815, 41.237, 4.659, 42.938, 4.612)
    ..cubicTo(43.332, 4.6, 43.756, 4.582, 44.15, 4.51)
    ..cubicTo(44.682, 4.415, 45.165, 4.218, 45.494, 3.8)
    ..cubicTo(46.138, 2.982, 45.75, 1.686, 44.927, 1.053)
    ..cubicTo(44.103, 0.415, 42.998, 0.289, 41.959, 0.283)
    ..cubicTo(38.473, 0.265, 35.07, 1.37, 31.905, 2.844)
    ..cubicTo(28.884, 4.253, 26.013, 6.015, 23.38, 8.056)
    ..cubicTo(20.819, 10.039, 18.443, 12.259, 16.287, 14.677)
    ..cubicTo(14.036, 17.203, 12.019, 19.943, 10.192, 22.785)
    ..cubicTo(8.377, 25.615, 6.759, 28.576, 5.356, 31.633)
    ..cubicTo(4.962, 32.487, 4.586, 33.34, 4.227, 34.206)
    ..cubicTo(3.439, 36.099, 2.663, 38.027, 2.048, 39.985)
    ..cubicTo(2.03, 40.045, 2.012, 40.099, 1.995, 40.158)
    ..cubicTo(-0.967, 49.771, -0.226, 62.672, 9.29, 68.392)
    ..cubicTo(12.514, 70.326, 16.192, 71.687, 19.714, 72.965)
    ..cubicTo(26.95, 75.592, 34.926, 77.108, 42.556, 75.24)
    ..cubicTo(46.264, 74.332, 50.079, 72.272, 52.156, 68.959)
    ..cubicTo(54.383, 65.407, 53.464, 60.66, 52.18, 56.941)
    ..cubicTo(48.544, 46.397, 40.837, 37.317, 31.022, 32.003)
    ..cubicTo(31.285, 32.194, 31.547, 32.385, 31.81, 32.576)
    ..cubicTo(31.416, 32.343, 31.022, 32.111, 30.622, 31.884)
    ..cubicTo(27.834, 30.313, 24.741, 29.567, 21.493, 29.818)
    ..cubicTo(19.135, 29.997, 17.057, 30.916, 15.183, 32.326)
    ..cubicTo(15.022, 32.445, 14.866, 32.57, 14.651, 32.732)
    ..cubicTo(14.562, 32.576, 14.49, 32.415, 14.425, 32.26)
    ..cubicTo(13.666, 29.705, 14.866, 26.797, 16.371, 24.487)
    ..cubicTo(19.177, 20.176, 23.219, 16.57, 27.876, 14.307)
    ..cubicTo(31.428, 12.576, 35.344, 11.627, 39.332, 11.74)
    ..cubicTo(41.822, 11.812, 44.288, 12.277, 46.7, 12.922)
    ..cubicTo(49.673, 13.716, 52.771, 14.922, 54.503, 17.471)
    ..cubicTo(54.67, 17.716, 54.819, 17.967, 54.962, 18.224)
    ..cubicTo(55.321, 18.851, 55.649, 19.495, 56.097, 20.063)
    ..cubicTo(56.73, 20.857, 57.697, 21.501, 58.7, 21.358)
    ..cubicTo(59.906, 21.185, 60.718, 19.889, 60.706, 18.672)
    ..cubicTo(60.688, 17.454, 60.043, 16.325, 59.291, 15.364)
    ..close()
    ..moveTo(32.574, 55.03)
    ..cubicTo(30.252, 54.403, 27.953, 53.669, 25.702, 52.827)
    ..cubicTo(23.368, 51.956, 21.04, 50.947, 19.171, 49.299)
    ..cubicTo(17.607, 47.92, 16.395, 46.021, 16.12, 43.979)
    ..cubicTo(16.066, 43.585, 16.048, 43.185, 16.066, 42.785)
    ..cubicTo(16.114, 41.854, 16.371, 40.923, 16.914, 40.164)
    ..cubicTo(17.792, 38.934, 19.308, 38.308, 20.807, 38.099)
    ..cubicTo(23.732, 37.693, 26.717, 38.69, 29.201, 40.284)
    ..cubicTo(31.69, 41.878, 33.75, 44.039, 35.768, 46.194)
    ..cubicTo(35.911, 46.344, 36.108, 46.553, 36.335, 46.797)
    ..cubicTo(36.335, 46.797, 36.335, 46.797, 36.341, 46.803)
    ..cubicTo(38.419, 49.012, 43.404, 54.612, 39.464, 56.254)
    ..cubicTo(37.744, 56.971, 34.288, 55.49, 32.574, 55.03)
    ..close();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / RedAntMark._w, size.height / RedAntMark._h);
    canvas.drawPath(_path, Paint()..color = color..isAntiAlias = true);
  }

  @override
  bool shouldRepaint(covariant _MarkPainter old) => old.color != color;
}
