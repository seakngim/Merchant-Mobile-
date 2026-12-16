import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Window size classes (Material 3 window classes), measured from the
/// available width — never from orientation or device type:
/// * compact  < 600 px  — phones; bottom tab bar, single column
/// * medium   600–1024  — tablets, half-screen browser; navigation rail
/// * wide     > 1024    — desktop / wide web; extended rail, multi-column
enum WindowSize { compact, medium, wide }

abstract final class Responsive {
  static const compactMax = 600.0;
  static const mediumMax = 1024.0;

  /// Auth & form screens (Sign in, Add branch…) never get wider than this.
  static const formMaxWidth = 520.0;

  /// Pushed pages (order detail, settings, forms) on medium / wide windows.
  static const pageMaxWidth = 760.0;

  /// Tab content inside the shell on wide windows.
  static const contentMaxWidth = 1280.0;

  /// Content wide enough for two-column card rows (Dashboard sales + revenue):
  /// tablets (≥ 600) and up; phones stack.
  static const twoColumnMinWidth = 600.0;

  /// Horizontal page gutter: 16 on compact, 24 on medium / wide.
  static double gutter(BuildContext context) => isCompact(context) ? 16 : 24;

  /// Bottom sheets / card sheets on medium / wide windows.
  static const sheetMaxWidth = 560.0;

  static WindowSize ofWidth(double width) => width < compactMax
      ? WindowSize.compact
      : width <= mediumMax
          ? WindowSize.medium
          : WindowSize.wide;

  /// Size class of the space this context really has (pages framed by
  /// [FramedPageTransitionsBuilder] report their framed width).
  static WindowSize of(BuildContext context) => ofWidth(MediaQuery.sizeOf(context).width);

  static bool isCompact(BuildContext context) => of(context) == WindowSize.compact;

  /// Landscape phones, split screen, short browser windows: under ~520 px.
  /// Floating bars get tighter and secondary text is hidden.
  static bool compactHeight(BuildContext context) => MediaQuery.sizeOf(context).height < 520;

  /// Small phones (320–359 px wide).
  static bool narrow(BuildContext context) => MediaQuery.sizeOf(context).width < 360;
}

/// Centres [child] and caps its width (forms, detail columns).
class MaxWidthBox extends StatelessWidget {
  const MaxWidthBox({super.key, required this.maxWidth, required this.child, this.alignment = Alignment.topCenter});
  final double maxWidth;
  final Widget child;
  final AlignmentGeometry alignment;

  @override
  Widget build(BuildContext context) => Align(
        alignment: alignment,
        child: ConstrainedBox(constraints: BoxConstraints(maxWidth: maxWidth), child: child),
      );
}

/// Cards of different heights (orders, promotions) in as many columns as fit:
/// one column under 2 × [minItemWidth], then 2, 3… Uses the width the parent
/// actually gives (LayoutBuilder), so it works inside framed pages and panes.
/// For equal-height tiles prefer `GridView` with
/// `SliverGridDelegateWithMaxCrossAxisExtent`.
class ResponsiveCardGrid extends StatelessWidget {
  const ResponsiveCardGrid({super.key, required this.children, this.minItemWidth = 340, this.spacing = 12});
  final List<Widget> children;
  final double minItemWidth, spacing;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        final w = box.maxWidth;
        final cols = w.isFinite ? math.max(1, ((w + spacing) / (minItemWidth + spacing)).floor()) : 1;
        if (cols == 1 || children.length < 2) {
          return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            for (var i = 0; i < children.length; i++) ...[if (i > 0) SizedBox(height: spacing), children[i]],
          ]);
        }
        final itemW = (w - spacing * (cols - 1)) / cols;
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [for (final c in children) SizedBox(width: itemW, child: c)],
        );
      });
}

/// Wraps every pushed page (MaterialPageRoute) in a centred column on medium
/// and wide windows, so lists, forms and detail screens keep a readable line
/// length instead of stretching across a 1900 px browser. Routes named in
/// [fullWidthRoutes] (the shell and Sign in lay themselves out) are left
/// alone. Inside the frame, MediaQuery reports the framed width, so screens
/// pick the right size class.
class FramedPageTransitionsBuilder extends PageTransitionsBuilder {
  const FramedPageTransitionsBuilder(this.inner);
  final PageTransitionsBuilder inner;

  static const fullWidthRoutes = {'/', 'shell', 'signin'};

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final framed = fullWidthRoutes.contains(route.settings.name) ? child : _PageFrame(child: child);
    return inner.buildTransitions(route, context, animation, secondaryAnimation, framed);
  }
}

class _PageFrame extends StatelessWidget {
  const _PageFrame({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        if (box.maxWidth < Responsive.compactMax) return child;
        final w = math.min(box.maxWidth, Responsive.pageMaxWidth);
        final mq = MediaQuery.of(context);
        return ColoredBox(
          color: AppColors.dark ? const Color(0xFF05080F) : const Color(0xFFE9EAEE),
          child: Align(
            alignment: Alignment.topCenter,
            child: SizedBox(
              width: w,
              height: box.maxHeight,
              child: DecoratedBox(
                // Hairline edges so the page reads as one column on wide screens.
                position: DecorationPosition.foreground,
                decoration: BoxDecoration(
                  border: Border.symmetric(vertical: BorderSide(color: AppColors.borderDefault)),
                ),
                child: ClipRect(
                  child: MediaQuery(data: mq.copyWith(size: Size(w, box.maxHeight)), child: child),
                ),
              ),
            ),
          ),
        );
      });
}

/// Route that the page frame leaves full width (shell, Sign in).
MaterialPageRoute<T> fullWidthRoute<T>(String name, WidgetBuilder builder) =>
    MaterialPageRoute<T>(settings: RouteSettings(name: name), builder: builder);
