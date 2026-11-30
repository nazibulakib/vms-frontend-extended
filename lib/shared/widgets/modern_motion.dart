import 'package:flutter/material.dart';
import 'package:vms_frontend/shared/widgets/motion_kit.dart';

export 'motion_kit.dart';

/// Backward-compatible wrapper delegating to [StaggeredEntrance].
class AnimatedEntrance extends StatelessWidget {
  const AnimatedEntrance({
    super.key,
    required this.child,
    this.delayMs = 0,
    this.durationMs = 400,
    this.yOffset = 14.0,
  });

  final Widget child;
  final int delayMs;
  final int durationMs;
  final double yOffset;

  @override
  Widget build(BuildContext context) {
    return StaggeredEntrance(
      delayMs: delayMs,
      durationMs: durationMs,
      yOffset: yOffset,
      child: child,
    );
  }
}

/// Backward-compatible alias delegating to [InteractiveSurface].
class InteractiveHoverCard extends StatelessWidget {
  const InteractiveHoverCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(20),
    this.borderRadius = 16.0,
    this.backgroundColor,
    this.borderColor,
    this.hoverBorderColor,
    this.enableHover = true,
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final Color? backgroundColor;
  final Color? borderColor;
  final Color? hoverBorderColor;
  final bool enableHover;

  @override
  Widget build(BuildContext context) {
    return InteractiveSurface(
      onTap: onTap,
      padding: padding,
      borderRadius: borderRadius,
      backgroundColor: backgroundColor,
      borderColor: borderColor,
      hoverBorderColor: hoverBorderColor,
      enableHover: enableHover,
      child: child,
    );
  }
}

/// Backward-compatible wrapper delegating to [AnimatedMetricCounter].
class AnimatedMetricValue extends StatelessWidget {
  const AnimatedMetricValue({
    super.key,
    required this.value,
    required this.builder,
    this.duration = const Duration(milliseconds: 560),
  });

  final double value;
  final Widget Function(BuildContext context, double animatedValue) builder;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    return AnimatedMetricCounter(
      value: value,
      duration: duration,
      builder: builder,
    );
  }
}
