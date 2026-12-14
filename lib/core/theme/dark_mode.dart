import 'package:flutter/widgets.dart';

/// Dark mode is token-based: `AppColors.dark` switches every colour token to
/// its Figma "Dark" variable value (see app_colors.dart). Nothing is
/// colour-filtered any more.

/// Tells widgets below whether dark mode is on.
class DarkScope extends InheritedWidget {
  const DarkScope({super.key, required this.dark, required super.child});
  final bool dark;

  static bool of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<DarkScope>()?.dark ?? false;

  @override
  bool updateShouldNotify(DarkScope old) => old.dark != dark;
}

/// Formerly kept photos / maps out of the "smart invert" filter. Dark mode no
/// longer inverts anything, so this is a plain pass-through kept for the
/// existing call sites (photos, maps, QR codes keep their real colours).
class DarkExempt extends StatelessWidget {
  const DarkExempt({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => child;
}
