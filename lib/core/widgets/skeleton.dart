import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Skeleton loading — grey placeholder shapes with one synced shimmer sweep,
/// shown briefly the first time a screen opens (see [LoadingGate]).
/// Light and dark mode; static (no sweep) when the OS asks to reduce motion.

/// Placeholder colour on light surfaces (white cards / grey page).
Color get _bone => AppColors.dark ? const Color(0xFF243247) : const Color(0xFFE2E8F0);

/// Placeholder colour inside the dark navy hero (Home).
const _boneOnDark = Color(0xFF334155);

/// One shimmer sweep for everything below it.
class Shimmer extends StatefulWidget {
  const Shimmer({super.key, required this.child});
  final Widget child;

  @override
  State<Shimmer> createState() => _ShimmerState();
}

class _ShimmerState extends State<Shimmer> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1300))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.of(context).disableAnimations) return widget.child;
    return AnimatedBuilder(
      animation: _c,
      child: widget.child,
      builder: (context, child) {
        return ShaderMask(
          blendMode: BlendMode.srcATop,
          shaderCallback: (r) => LinearGradient(
            colors: const [Color(0x00FFFFFF), Color(0x59FFFFFF), Color(0x00FFFFFF)],
            stops: const [0.35, 0.5, 0.65],
            transform: _Slide(_c.value),
          ).createShader(r),
          child: child,
        );
      },
    );
  }
}

/// Moves the highlight band from off the left edge to off the right edge.
class _Slide extends GradientTransform {
  const _Slide(this.p);
  final double p;

  @override
  Matrix4 transform(Rect bounds, {TextDirection? textDirection}) => Matrix4.translationValues(bounds.width * (p * 2 - 1), 0, 0);
}

class SkeletonBox extends StatelessWidget {
  const SkeletonBox({super.key, this.width, this.height = 16, this.radius = 8, this.onDark = false});
  final double? width;
  final double height, radius;
  final bool onDark;

  @override
  Widget build(BuildContext context) => Container(
        width: width,
        height: height,
        decoration: BoxDecoration(color: onDark ? _boneOnDark : _bone, borderRadius: BorderRadius.circular(radius)),
      );
}

/// A line of text: [factor] of the available width (or a fixed [width]).
class SkeletonLine extends StatelessWidget {
  const SkeletonLine({super.key, this.factor = 1, this.width, this.height = 12, this.onDark = false});
  final double factor;
  final double? width;
  final double height;
  final bool onDark;

  @override
  Widget build(BuildContext context) => width != null
      ? SkeletonBox(width: width, height: height, radius: height / 2, onDark: onDark)
      : FractionallySizedBox(
          alignment: Alignment.centerLeft,
          widthFactor: factor,
          child: SkeletonBox(height: height, radius: height / 2, onDark: onDark),
        );
}

class SkeletonCircle extends StatelessWidget {
  const SkeletonCircle({super.key, this.size = 40, this.onDark = false});
  final double size;
  final bool onDark;

  @override
  Widget build(BuildContext context) => SkeletonBox(width: size, height: size, radius: size / 2, onDark: onDark);
}

/// White card shell with the app's border and radius.
class SkeletonCard extends StatelessWidget {
  const SkeletonCard({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.radius = 18});
  final Widget child;
  final EdgeInsets padding;
  final double radius;

  @override
  Widget build(BuildContext context) => Container(
        padding: padding,
        decoration: BoxDecoration(
          color: AppColors.bgCanvas,
          borderRadius: BorderRadius.circular(radius),
          border: Border.all(color: AppColors.borderDefault),
        ),
        child: child,
      );
}

/// Icon + two lines + trailing value — the row used by most lists.
class SkeletonRow extends StatelessWidget {
  const SkeletonRow({super.key, this.leading = 40, this.trailing = true});
  final double leading;
  final bool trailing;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(children: [
          SkeletonBox(width: leading, height: leading, radius: 12),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SkeletonLine(factor: 0.55, height: 13),
              SizedBox(height: 8),
              SkeletonLine(factor: 0.8, height: 10),
            ]),
          ),
          if (trailing) ...[const SizedBox(width: 12), const SkeletonBox(width: 52, height: 14, radius: 7)],
        ]),
      );
}

/// Shows [skeleton] the first time [id] opens this session, then fades to
/// [child]. Later visits open instantly (data is already "loaded").
class LoadingGate extends StatefulWidget {
  const LoadingGate({super.key, required this.id, required this.skeleton, required this.child, this.delay = const Duration(milliseconds: 900)});
  final String id;
  final Widget skeleton, child;
  final Duration delay;

  static final _shown = <String>{};

  /// Show every skeleton again (e.g. after signing out).
  static void reset() => _shown.clear();

  @override
  State<LoadingGate> createState() => _LoadingGateState();
}

class _LoadingGateState extends State<LoadingGate> {
  late bool _loading = !LoadingGate._shown.contains(widget.id);

  @override
  void initState() {
    super.initState();
    if (_loading) {
      LoadingGate._shown.add(widget.id);
      Future<void>.delayed(widget.delay, () {
        if (mounted) setState(() => _loading = false);
      });
    }
  }

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
        duration: const Duration(milliseconds: 260),
        child: _loading
            ? KeyedSubtree(
                key: const ValueKey('skeleton'),
                child: Semantics(label: 'Loading', child: Shimmer(child: IgnorePointer(child: widget.skeleton))),
              )
            : KeyedSubtree(key: const ValueKey('content'), child: widget.child),
      );
}

// ── Page skeletons ────────────────────────────────────────────────

/// Generic list page: optional segmented control, a summary card, then
/// [rows] list rows in cards (Orders, Inbox, Notifications, payouts…).
class ListSkeleton extends StatelessWidget {
  const ListSkeleton({super.key, this.tabs = 0, this.summary = false, this.rows = 6, this.top = 16});
  final int tabs, rows;
  final bool summary;
  final double top;

  @override
  Widget build(BuildContext context) => ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(16, top, 16, 110),
        children: [
          if (tabs > 0) ...[
            Row(children: [
              for (var i = 0; i < tabs; i++) ...[
                if (i > 0) const SizedBox(width: 8),
                const Expanded(child: SkeletonBox(height: 38, radius: 12)),
              ],
            ]),
            const SizedBox(height: 16),
          ],
          if (summary) ...[
            const SkeletonCard(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                SkeletonLine(width: 120, height: 11),
                SizedBox(height: 12),
                SkeletonLine(width: 160, height: 30),
                SizedBox(height: 16),
                SkeletonBox(height: 8, radius: 4),
                SizedBox(height: 14),
                Row(children: [
                  Expanded(child: SkeletonLine(factor: 0.7)),
                  Expanded(child: SkeletonLine(factor: 0.6)),
                  Expanded(child: SkeletonLine(factor: 0.6)),
                ]),
              ]),
            ),
            const SizedBox(height: 16),
          ],
          SkeletonCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            child: Column(children: [for (var i = 0; i < rows; i++) const SkeletonRow()]),
          ),
        ],
      );
}

/// Settings-style page: small group label + card of rows, repeated
/// (used by every profile sub-page unless it passes its own skeleton).
class SectionsSkeleton extends StatelessWidget {
  const SectionsSkeleton({super.key, this.groups = const [3, 4, 2], this.padded = true});
  final List<int> groups;

  /// false when placed inside another page's padding.
  final bool padded;

  @override
  Widget build(BuildContext context) {
    final body = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      for (final (g, n) in groups.indexed) ...[
        if (g > 0) const SizedBox(height: 20),
        const Padding(padding: EdgeInsets.only(left: 2, bottom: 10), child: SkeletonLine(width: 96, height: 10)),
        SkeletonCard(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          child: Column(children: [
            for (var i = 0; i < n; i++)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 10),
                child: Row(children: [
                  SkeletonBox(width: 36, height: 36, radius: 10),
                  SizedBox(width: 12),
                  Expanded(child: SkeletonLine(factor: 0.55, height: 13)),
                  SkeletonLine(width: 56, height: 11),
                  SizedBox(width: 8),
                  SkeletonBox(width: 10, height: 14, radius: 3),
                ]),
              ),
          ]),
        ),
      ],
    ]);
    if (!padded) return body;
    return ListView(physics: const NeverScrollableScrollPhysics(), padding: const EdgeInsets.fromLTRB(16, 14, 16, 24), children: [body]);
  }
}

/// Article (Terms, Privacy, help article, safety tip): date, summary box,
/// headings with paragraphs.
class ArticleSkeleton extends StatelessWidget {
  const ArticleSkeleton({super.key});

  @override
  Widget build(BuildContext context) => ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
        children: [
          const SkeletonLine(width: 150, height: 10),
          const SizedBox(height: 14),
          const SkeletonBox(height: 120, radius: 16),
          for (var i = 0; i < 3; i++) ...[
            const SizedBox(height: 22),
            const SkeletonLine(width: 180, height: 16),
            const SizedBox(height: 12),
            const SkeletonLine(height: 11),
            const SizedBox(height: 8),
            const SkeletonLine(height: 11),
            const SizedBox(height: 8),
            const SkeletonLine(factor: 0.7, height: 11),
          ],
        ],
      );
}

/// Form page (Edit profile): photo header, then labelled fields.
class FormSkeleton extends StatelessWidget {
  const FormSkeleton({super.key, this.fields = 5});
  final int fields;

  @override
  Widget build(BuildContext context) => ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: [
          const Center(child: SkeletonCircle(size: 88)),
          const SizedBox(height: 10),
          const Center(child: SkeletonLine(width: 110, height: 12)),
          for (var i = 0; i < fields; i++) ...[
            const SizedBox(height: 18),
            const SkeletonLine(width: 90, height: 11),
            const SizedBox(height: 8),
            const SkeletonBox(height: 50, radius: 12),
          ],
        ],
      );
}


// ── Merchant page skeletons ───────────────────────────────────────

/// Dashboard (M1): dark hero (menu, logo, OPEN pill, bell, avatar, greeting,
/// today's orders card), Today's sales, Revenue this week, quick actions,
/// pending orders.
class DashboardSkeleton extends StatelessWidget {
  const DashboardSkeleton({super.key});

  @override
  Widget build(BuildContext context) => ListView(padding: EdgeInsets.zero, physics: const NeverScrollableScrollPhysics(), children: [
        ClipRRect(
          borderRadius: const BorderRadius.vertical(bottom: Radius.circular(28)),
          child: ColoredBox(
            color: const Color(0xFF0F172A),
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Row(children: [
                    SkeletonBox(width: 40, height: 40, radius: 12, onDark: true),
                    SizedBox(width: 10),
                    SkeletonBox(width: 40, height: 40, radius: 12, onDark: true),
                    Spacer(),
                    SkeletonBox(width: 88, height: 36, radius: 18, onDark: true),
                    SizedBox(width: 10),
                    SkeletonBox(width: 40, height: 40, radius: 12, onDark: true),
                    SizedBox(width: 10),
                    SkeletonCircle(size: 40, onDark: true),
                  ]),
                  const SizedBox(height: 20),
                  const SkeletonLine(width: 250, height: 22, onDark: true),
                  const SizedBox(height: 10),
                  const SkeletonLine(width: 210, height: 11, onDark: true),
                  const SizedBox(height: 18),
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1E293B),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: const Color(0xFF334155)),
                    ),
                    child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        SkeletonLine(width: 110, height: 10, onDark: true),
                        Spacer(),
                        SkeletonBox(width: 66, height: 22, radius: 11, onDark: true),
                      ]),
                      SizedBox(height: 8),
                      SkeletonLine(width: 170, height: 14, onDark: true),
                      SizedBox(height: 18),
                      Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                        SkeletonBox(width: 50, height: 36, radius: 8, onDark: true),
                        SizedBox(width: 10),
                        SkeletonLine(width: 130, height: 11, onDark: true),
                      ]),
                      SizedBox(height: 16),
                      SkeletonBox(height: 6, radius: 3, onDark: true),
                      SizedBox(height: 16),
                      Row(children: [
                        Expanded(child: SkeletonBox(height: 54, radius: 12, onDark: true)),
                        SizedBox(width: 8),
                        Expanded(child: SkeletonBox(height: 54, radius: 12, onDark: true)),
                        SizedBox(width: 8),
                        Expanded(child: SkeletonBox(height: 54, radius: 12, onDark: true)),
                        SizedBox(width: 8),
                        Expanded(child: SkeletonBox(height: 54, radius: 12, onDark: true)),
                      ]),
                      SizedBox(height: 14),
                      Row(children: [
                        Expanded(child: SkeletonBox(height: 44, radius: 14, onDark: true)),
                        SizedBox(width: 10),
                        Expanded(child: SkeletonBox(height: 44, radius: 14, onDark: true)),
                      ]),
                    ]),
                  ),
                ]),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 110),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            SkeletonCard(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Row(children: [SkeletonLine(width: 90, height: 11), Spacer(), SkeletonLine(width: 66, height: 11)]),
                const SizedBox(height: 12),
                const Row(children: [SkeletonLine(width: 150, height: 30), SizedBox(width: 10), SkeletonBox(width: 52, height: 20, radius: 10)]),
                const SizedBox(height: 10),
                const SkeletonLine(width: 190, height: 10),
                const SizedBox(height: 18),
                SizedBox(
                  height: 70,
                  child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                    for (final (i, h) in const [32.0, 42.0, 54.0, 64.0, 48.0, 38.0, 28.0].indexed) ...[
                      if (i > 0) const SizedBox(width: 10),
                      Expanded(child: SkeletonBox(height: h, radius: 6)),
                    ],
                  ]),
                ),
                const SizedBox(height: 18),
                const Row(children: [
                  Expanded(child: _Figure()),
                  Expanded(child: _Figure()),
                  Expanded(child: _Figure()),
                ]),
              ]),
            ),
            const SizedBox(height: 18),
            const SkeletonCard(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [SkeletonLine(width: 140, height: 14), Spacer(), SkeletonLine(width: 60, height: 12)]),
                SizedBox(height: 14),
                Row(children: [SkeletonLine(width: 150, height: 28), SizedBox(width: 10), SkeletonBox(width: 110, height: 20, radius: 10)]),
                SizedBox(height: 12),
                SkeletonLine(factor: 0.85, height: 10),
              ]),
            ),
            const SizedBox(height: 18),
            const SkeletonLine(width: 130, height: 16),
            const SizedBox(height: 12),
            Row(children: [
              for (var i = 0; i < 4; i++) ...[
                if (i > 0) const SizedBox(width: 10),
                const Expanded(
                  child: SkeletonCard(
                    padding: EdgeInsets.all(12),
                    child: Column(children: [SkeletonBox(width: 38, height: 38, radius: 12), SizedBox(height: 10), SkeletonLine(factor: 0.8, height: 10)]),
                  ),
                ),
              ],
            ]),
          ]),
        ),
      ]);
}

class _Figure extends StatelessWidget {
  const _Figure();

  @override
  Widget build(BuildContext context) => const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SkeletonLine(factor: 0.65, height: 10),
        SizedBox(height: 8),
        SkeletonLine(factor: 0.7, height: 14),
      ]);
}

/// Orders (M3): date summary bar, 4 status tabs, order cards.
class OrdersSkeleton extends StatelessWidget {
  const OrdersSkeleton({super.key});

  @override
  Widget build(BuildContext context) => ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 110),
        children: [
          const SkeletonCard(
            radius: 14,
            padding: EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(children: [SkeletonBox(width: 16, height: 16, radius: 4), SizedBox(width: 10), SkeletonLine(width: 110, height: 12), Spacer(), SkeletonLine(width: 120, height: 12)]),
          ),
          const SizedBox(height: 14),
          const SkeletonBox(height: 46, radius: 14),
          const SizedBox(height: 14),
          for (var i = 0; i < 3; i++) ...[
            const SkeletonCard(
              radius: 16,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  SkeletonLine(width: 96, height: 14),
                  SizedBox(width: 8),
                  SkeletonBox(width: 64, height: 20, radius: 10),
                  Spacer(),
                  SkeletonLine(width: 56, height: 16),
                ]),
                SizedBox(height: 12),
                Row(children: [
                  SkeletonCircle(size: 36),
                  SizedBox(width: 10),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      SkeletonLine(factor: 0.45, height: 12),
                      SizedBox(height: 7),
                      SkeletonLine(factor: 0.7, height: 10),
                    ]),
                  ),
                ]),
                SizedBox(height: 14),
                Row(children: [
                  Expanded(child: SkeletonBox(height: 42, radius: 12)),
                  SizedBox(width: 10),
                  Expanded(flex: 2, child: SkeletonBox(height: 42, radius: 12)),
                ]),
              ]),
            ),
            const SizedBox(height: 12),
          ],
        ],
      );
}

/// Menu (M5): search box, category chips, stat pills, product rows with
/// photo thumbnails in a card per category.
class MenuSkeleton extends StatelessWidget {
  const MenuSkeleton({super.key});

  @override
  Widget build(BuildContext context) => ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 180),
        children: [
          const SkeletonBox(height: 46, radius: 14),
          const SizedBox(height: 12),
          const Row(children: [
            SkeletonBox(width: 64, height: 34, radius: 17),
            SizedBox(width: 8),
            SkeletonBox(width: 90, height: 34, radius: 17),
            SizedBox(width: 8),
            SkeletonBox(width: 80, height: 34, radius: 17),
            SizedBox(width: 8),
            SkeletonBox(width: 70, height: 34, radius: 17),
          ]),
          const SizedBox(height: 12),
          const Row(children: [
            SkeletonBox(width: 76, height: 26, radius: 13),
            SizedBox(width: 8),
            SkeletonBox(width: 84, height: 26, radius: 13),
          ]),
          for (var g = 0; g < 2; g++) ...[
            const SizedBox(height: 18),
            const Row(children: [SkeletonLine(width: 110, height: 13), Spacer(), SkeletonLine(width: 40, height: 11)]),
            const SizedBox(height: 10),
            SkeletonCard(
              radius: 16,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              child: Column(children: [
                for (var i = 0; i < 3; i++)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: Row(children: [
                      SkeletonBox(width: 56, height: 56, radius: 12),
                      SizedBox(width: 12),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          SkeletonLine(factor: 0.6, height: 13),
                          SizedBox(height: 8),
                          SkeletonLine(factor: 0.35, height: 12),
                        ]),
                      ),
                      SkeletonBox(width: 44, height: 26, radius: 13),
                    ]),
                  ),
              ]),
            ),
          ],
        ],
      );
}

/// Reports (M7): period tabs, date line, 2×2 KPI tiles, sales chart, links.
class ReportsSkeleton extends StatelessWidget {
  const ReportsSkeleton({super.key});

  @override
  Widget build(BuildContext context) => ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 110),
        children: [
          const SkeletonBox(height: 44, radius: 14),
          const SizedBox(height: 14),
          const SkeletonLine(width: 150, height: 11),
          const SizedBox(height: 14),
          for (var r = 0; r < 2; r++) ...[
            if (r > 0) const SizedBox(height: 10),
            const Row(children: [Expanded(child: _Kpi()), SizedBox(width: 10), Expanded(child: _Kpi())]),
          ],
          const SizedBox(height: 14),
          SkeletonCard(
            radius: 16,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Row(children: [SkeletonLine(width: 110, height: 14), Spacer(), SkeletonBox(width: 100, height: 20, radius: 8)]),
              const SizedBox(height: 16),
              SizedBox(
                height: 104,
                child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  for (final (i, h) in const [46.0, 60.0, 74.0, 96.0, 70.0, 56.0, 40.0].indexed) ...[
                    if (i > 0) const SizedBox(width: 8),
                    Expanded(child: SkeletonBox(height: h, radius: 6)),
                  ],
                ]),
              ),
            ]),
          ),
          const SizedBox(height: 14),
          SkeletonCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            child: Column(children: [for (var i = 0; i < 3; i++) const SkeletonRow(leading: 36)]),
          ),
        ],
      );
}

class _Kpi extends StatelessWidget {
  const _Kpi();

  @override
  Widget build(BuildContext context) => const SkeletonCard(
        radius: 16,
        padding: EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [SkeletonBox(width: 28, height: 28, radius: 8), SizedBox(width: 8), Expanded(child: SkeletonLine(factor: 0.7, height: 10))]),
          SizedBox(height: 12),
          SkeletonLine(factor: 0.6, height: 20),
          SizedBox(height: 8),
          SkeletonLine(factor: 0.4, height: 10),
        ]),
      );
}

/// Profile (M9): store card, 3 stats, Store / Money / Account groups.
class ProfileSkeleton extends StatelessWidget {
  const ProfileSkeleton({super.key});

  @override
  Widget build(BuildContext context) => ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 110),
        children: [
          const SkeletonCard(
            child: Column(children: [
              Row(children: [
                SkeletonBox(width: 64, height: 64, radius: 16),
                SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    SkeletonLine(factor: 0.55, height: 16),
                    SizedBox(height: 8),
                    SkeletonLine(factor: 0.8, height: 11),
                  ]),
                ),
              ]),
            ]),
          ),
          const SizedBox(height: 12),
          Row(children: [
            for (var i = 0; i < 3; i++) ...[
              if (i > 0) const SizedBox(width: 8),
              const Expanded(
                child: SkeletonCard(
                  radius: 14,
                  padding: EdgeInsets.all(12),
                  child: Column(children: [SkeletonLine(factor: 0.5, height: 16), SizedBox(height: 8), SkeletonLine(factor: 0.8, height: 10)]),
                ),
              ),
            ],
          ]),
          const SizedBox(height: 14),
          const SectionsSkeleton(groups: [5, 3, 3], padded: false),
        ],
      );
}
