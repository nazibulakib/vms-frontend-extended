import 'package:flutter/material.dart';
import 'package:vms_frontend/core/theme/design_tokens.dart';
import 'package:vms_frontend/shared/widgets/motion_kit.dart';

/// Theme-aware shimmering skeleton block for perceived speed while fetching.
class SkeletonBox extends StatefulWidget {
  const SkeletonBox({
    super.key,
    this.width,
    required this.height,
    this.radius = 8.0,
  });

  final double? width;
  final double height;
  final double radius;

  @override
  State<SkeletonBox> createState() => _SkeletonBoxState();
}

class _SkeletonBoxState extends State<SkeletonBox>
    with SingleTickerProviderStateMixin {
  AnimationController? _controller;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final shouldShimmer =
        MotionConfig.shouldAnimateContinuously &&
        !MotionConfig.animationsDisabled(context);
    if (shouldShimmer && _controller == null) {
      _controller = AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 1350),
      )..repeat();
    } else if (!shouldShimmer && _controller != null) {
      _controller!.dispose();
      _controller = null;
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.stark;
    final ctrl = _controller;

    if (ctrl == null) {
      return Container(
        width: widget.width,
        height: widget.height,
        decoration: BoxDecoration(
          color: p.shimmerBase,
          borderRadius: BorderRadius.circular(widget.radius),
        ),
      );
    }

    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: ctrl,
        builder: (context, _) {
          final slide = -1.2 + (ctrl.value * 2.4);
          return Container(
            width: widget.width,
            height: widget.height,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(widget.radius),
              gradient: LinearGradient(
                begin: Alignment(slide - 0.6, -0.2),
                end: Alignment(slide + 0.6, 0.2),
                colors: [p.shimmerBase, p.shimmerHighlight, p.shimmerBase],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Structured shimmer placeholder matching the 4-column Bento dashboard grid.
class DashboardSkeletonLoader extends StatelessWidget {
  const DashboardSkeletonLoader({super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final cols = width >= 1100 ? 4 : (width >= 640 ? 2 : 1);
        final padding = width < 600 ? 16.0 : 28.0;
        final cardWidth = (width - (padding * 2) - ((cols - 1) * 16)) / cols;
        final twoCols = width >= 920;

        return ListView(
          padding: EdgeInsets.all(padding),
          children: [
            Row(
              children: [
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SkeletonBox(width: 180, height: 28, radius: 8),
                    SizedBox(height: 8),
                    SkeletonBox(width: 280, height: 14, radius: 6),
                  ],
                ),
                const Spacer(),
                if (width >= 600)
                  const Row(
                    children: [
                      SkeletonBox(width: 118, height: 40, radius: 10),
                      SizedBox(width: 10),
                      SkeletonBox(width: 132, height: 40, radius: 10),
                    ],
                  ),
              ],
            ),
            const SizedBox(height: 20),
            Wrap(
              spacing: 16,
              runSpacing: 16,
              children: List.generate(4, (_) {
                return SizedBox(
                  width: cardWidth.clamp(220.0, width),
                  child: const StarkSurfaceCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            SkeletonBox(width: 38, height: 38, radius: 10),
                            SkeletonBox(width: 20, height: 20, radius: 6),
                          ],
                        ),
                        SizedBox(height: 16),
                        SkeletonBox(width: 96, height: 12, radius: 4),
                        SizedBox(height: 8),
                        SkeletonBox(width: 72, height: 28, radius: 8),
                        SizedBox(height: 10),
                        SkeletonBox(width: 140, height: 12, radius: 4),
                        SizedBox(height: 14),
                        SkeletonBox(height: 4, radius: 4),
                      ],
                    ),
                  ),
                );
              }),
            ),
            const SizedBox(height: 20),
            if (twoCols)
              const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 5, child: _PanelSkeleton(height: 260)),
                  SizedBox(width: 16),
                  Expanded(flex: 7, child: _PanelSkeleton(height: 260)),
                ],
              )
            else ...const [
              _PanelSkeleton(height: 230),
              SizedBox(height: 16),
              _PanelSkeleton(height: 230),
            ],
            const SizedBox(height: 20),
            if (twoCols)
              const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: _PanelSkeleton(height: 240)),
                  SizedBox(width: 16),
                  Expanded(child: _PanelSkeleton(height: 240)),
                ],
              )
            else ...const [
              _PanelSkeleton(height: 220),
              SizedBox(height: 16),
              _PanelSkeleton(height: 220),
            ],
          ],
        );
      },
    );
  }
}

class _PanelSkeleton extends StatelessWidget {
  const _PanelSkeleton({required this.height});

  final double height;

  @override
  Widget build(BuildContext context) {
    return StarkSurfaceCard(
      child: SizedBox(
        height: height,
        child: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                SkeletonBox(width: 36, height: 36, radius: 10),
                SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SkeletonBox(width: 150, height: 15, radius: 5),
                    SizedBox(height: 6),
                    SkeletonBox(width: 110, height: 11, radius: 4),
                  ],
                ),
              ],
            ),
            SizedBox(height: 22),
            SkeletonBox(height: 42, radius: 10),
            SizedBox(height: 12),
            SkeletonBox(height: 42, radius: 10),
            SizedBox(height: 12),
            SkeletonBox(height: 42, radius: 10),
          ],
        ),
      ),
    );
  }
}

/// Structured shimmer table / card skeleton for Vehicles & Drivers screens.
class TableSkeletonLoader extends StatelessWidget {
  const TableSkeletonLoader({
    super.key,
    this.isDesktop = true,
    this.rowCount = 6,
  });

  final bool isDesktop;
  final int rowCount;

  @override
  Widget build(BuildContext context) {
    final p = context.stark;
    if (!isDesktop) {
      return Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: List.generate(4, (index) {
            return Container(
              margin: EdgeInsets.only(bottom: index == 3 ? 0 : 12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: p.surfaceNested,
                borderRadius: BorderRadius.circular(StarkTokens.radiusNested),
                border: Border.all(color: p.border),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      SkeletonBox(width: 130, height: 26, radius: 8),
                      SkeletonBox(width: 76, height: 24, radius: 999),
                    ],
                  ),
                  SizedBox(height: 12),
                  SkeletonBox(width: 190, height: 13, radius: 5),
                  SizedBox(height: 8),
                  SkeletonBox(width: 140, height: 12, radius: 5),
                ],
              ),
            );
          }),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          color: p.surfaceNested,
          child: const Row(
            children: [
              Expanded(flex: 2, child: SkeletonBox(width: 90, height: 11)),
              SizedBox(width: 16),
              Expanded(flex: 2, child: SkeletonBox(width: 80, height: 11)),
              SizedBox(width: 16),
              Expanded(flex: 2, child: SkeletonBox(width: 70, height: 11)),
              SizedBox(width: 16),
              Expanded(flex: 1, child: SkeletonBox(width: 60, height: 11)),
              SizedBox(width: 16),
              Expanded(flex: 1, child: SkeletonBox(width: 70, height: 11)),
            ],
          ),
        ),
        ...List.generate(rowCount, (i) {
          return Container(
            height: 58,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: p.borderSubtle)),
            ),
            child: const Row(
              children: [
                Expanded(flex: 2, child: SkeletonBox(width: 116, height: 26)),
                SizedBox(width: 16),
                Expanded(flex: 2, child: SkeletonBox(width: 130, height: 14)),
                SizedBox(width: 16),
                Expanded(flex: 2, child: SkeletonBox(width: 100, height: 14)),
                SizedBox(width: 16),
                Expanded(
                  flex: 1,
                  child: SkeletonBox(width: 72, height: 22, radius: 999),
                ),
                SizedBox(width: 16),
                Expanded(flex: 1, child: SkeletonBox(width: 88, height: 24)),
              ],
            ),
          );
        }),
      ],
    );
  }
}

/// Shimmer placeholder for side-over detail inspector drawers and detail pages.
class DetailInspectorSkeleton extends StatelessWidget {
  const DetailInspectorSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(24),
      children: const [
        Row(
          children: [
            SkeletonBox(width: 140, height: 30, radius: 8),
            Spacer(),
            SkeletonBox(width: 82, height: 26, radius: 999),
          ],
        ),
        SizedBox(height: 12),
        SkeletonBox(width: 240, height: 14, radius: 5),
        SizedBox(height: 24),
        _PanelSkeleton(height: 170),
        SizedBox(height: 16),
        _PanelSkeleton(height: 190),
      ],
    );
  }
}
