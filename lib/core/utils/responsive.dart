import 'package:flutter/widgets.dart';

/// Size classes used to adapt layouts. Sizes come from the app frame
/// (main.dart narrows MediaQuery to the centred ≤430 px phone column).
abstract final class Responsive {
  /// Landscape phones, split screen, short browser windows: under ~520 px.
  /// Floating bars get tighter and secondary text is hidden.
  static bool compactHeight(BuildContext context) => MediaQuery.sizeOf(context).height < 520;

  /// Small phones (320–359 px wide).
  static bool narrow(BuildContext context) => MediaQuery.sizeOf(context).width < 360;
}
