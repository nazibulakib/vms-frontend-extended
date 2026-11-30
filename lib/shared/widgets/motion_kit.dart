import 'package:flutter/material.dart';
import 'package:vms_frontend/core/theme/design_tokens.dart';

/// Environment-aware motion controls so ambient loops run smoothly on live
/// browsers without stalling deterministic `pumpAndSettle()` widget tests.
abstract final class MotionConfig {
  static bool get shouldAnimateContinuously {
    final bindingName = WidgetsBinding.instance.runtimeType.toString();
    return !bindingName.contains('TestWidgetsFlutterBinding');
  }

  static bool animationsDisabled(BuildContext context) =>
      MediaQuery.disableAnimationsOf(context);
}

/// Smooth staggered entrance animation using a single ticker (zero loose timers).
/// Animates fade `0 -> 1`, subtle `yOffset -> 0`, and slight scale `0.985 -> 1`.
class StaggeredEntrance extends StatefulWidget {
  const StaggeredEntrance({
    super.key,
    required this.child,
    this.delayMs = 0,
    this.durationMs = 400,
    this.yOffset = 14.0,
    this.initialScale = 0.985,
  });

  final Widget child;
  final int delayMs;
  final int durationMs;
  final double yOffset;
  final double initialScale;

  @override
  State<StaggeredEntrance> createState() => _StaggeredEntranceState();
}

class _StaggeredEntranceState extends State<StaggeredEntrance>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late Animation<double> _opacity;
  late Animation<double> _translateY;
  late Animation<double> _scale;
  bool _initializedAnimations = false;

  @override
  void initState() {
    super.initState();
    final totalMs = widget.delayMs + widget.durationMs;
    _controller = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: totalMs.clamp(1, 5000)),
    );

    final startFraction = totalMs == 0 ? 0.0 : widget.delayMs / totalMs;
    final curve = CurvedAnimation(
      parent: _controller,
      curve: Interval(
        startFraction.clamp(0.0, 0.95),
        1.0,
        curve: StarkTokens.easeOut,
      ),
    );

    _opacity = Tween<double>(begin: 0, end: 1).animate(curve);
    _translateY = Tween<double>(begin: widget.yOffset, end: 0).animate(curve);
    _scale = Tween<double>(begin: widget.initialScale, end: 1.0).animate(curve);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initializedAnimations) return;
    _initializedAnimations = true;
    if (MotionConfig.animationsDisabled(context)) {
      _controller.value = 1.0;
    } else {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MotionConfig.animationsDisabled(context)) {
      return widget.child;
    }
    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (context, child) {
        final t = _controller.value;
        if (t >= 1.0) return child!;
        return Opacity(
          opacity: _opacity.value,
          child: Transform.translate(
            offset: Offset(0, _translateY.value),
            child: Transform.scale(scale: _scale.value, child: child),
          ),
        );
      },
    );
  }
}

/// Interactive SaaS card/surface with isolated pointer hover (`-2px` lift,
/// accent border tint, expanded ambient shadow) and press scale (`0.985`).
class InteractiveSurface extends StatefulWidget {
  const InteractiveSurface({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(20),
    this.borderRadius = StarkTokens.radiusCard,
    this.backgroundColor,
    this.borderColor,
    this.hoverBorderColor,
    this.enableHover = true,
    this.liftOnHover = true,
    this.elevated = true,
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final Color? backgroundColor;
  final Color? borderColor;
  final Color? hoverBorderColor;
  final bool enableHover;
  final bool liftOnHover;
  final bool elevated;

  @override
  State<InteractiveSurface> createState() => _InteractiveSurfaceState();
}

class _InteractiveSurfaceState extends State<InteractiveSurface> {
  final ValueNotifier<_SurfaceInteractionState> _state = ValueNotifier(
    const _SurfaceInteractionState(),
  );

  @override
  void dispose() {
    _state.dispose();
    super.dispose();
  }

  void _setHovered(bool value) {
    if (!widget.enableHover || widget.onTap == null && !widget.liftOnHover) {
      return;
    }
    final cur = _state.value;
    if (cur.hovered == value) return;
    _state.value = cur.copyWith(hovered: value);
  }

  void _setPressed(bool value) {
    if (widget.onTap == null) return;
    final cur = _state.value;
    if (cur.pressed == value) return;
    _state.value = cur.copyWith(pressed: value);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.stark;
    final reduceMotion = MotionConfig.animationsDisabled(context);
    final isClickable = widget.onTap != null;
    final radius = BorderRadius.circular(widget.borderRadius);
    final baseBg = widget.backgroundColor ?? p.surface;
    final baseBorder = widget.borderColor ?? p.border;
    final accentBorder =
        widget.hoverBorderColor ?? p.primary.withValues(alpha: 0.42);

    return MouseRegion(
      cursor: isClickable ? SystemMouseCursors.click : MouseCursor.defer,
      onEnter: (_) => _setHovered(true),
      onExit: (_) {
        _setHovered(false);
        _setPressed(false);
      },
      child: ValueListenableBuilder<_SurfaceInteractionState>(
        valueListenable: _state,
        builder: (context, state, child) {
          final hovered = state.hovered && widget.enableHover;
          final pressed = state.pressed && isClickable;
          final dy = (!reduceMotion && hovered && widget.liftOnHover)
              ? -2.0
              : 0.0;
          final scale = (!reduceMotion && pressed) ? 0.985 : 1.0;

          final decoration = BoxDecoration(
            color: baseBg,
            borderRadius: radius,
            border: Border.all(
              color: hovered ? accentBorder : baseBorder,
              width: 1,
            ),
            boxShadow: widget.elevated
                ? (hovered ? p.hoverShadows : p.cardShadows)
                : null,
          );

          final inner = AnimatedContainer(
            duration: reduceMotion
                ? Duration.zero
                : StarkTokens.hoverDuration,
            curve: StarkTokens.easeOut,
            transform: Matrix4.identity()..translateByDouble(0.0, dy, 0.0, 1.0),
            decoration: decoration,
            child: Material(
              type: MaterialType.transparency,
              borderRadius: radius,
              clipBehavior: Clip.antiAlias,
              child: isClickable
                  ? InkWell(
                      onTap: widget.onTap,
                      onHighlightChanged: _setPressed,
                      borderRadius: radius,
                      splashColor: p.primary.withValues(alpha: 0.08),
                      highlightColor: p.primary.withValues(alpha: 0.04),
                      hoverColor: Colors.transparent,
                      child: Padding(padding: widget.padding, child: child),
                    )
                  : Padding(padding: widget.padding, child: child),
            ),
          );

          if (reduceMotion) return inner;
          return AnimatedScale(
            scale: scale,
            duration: StarkTokens.microDuration,
            curve: StarkTokens.easeOut,
            child: inner,
          );
        },
        child: widget.child,
      ),
    );
  }
}

@immutable
class _SurfaceInteractionState {
  const _SurfaceInteractionState({this.hovered = false, this.pressed = false});

  final bool hovered;
  final bool pressed;

  _SurfaceInteractionState copyWith({bool? hovered, bool? pressed}) {
    return _SurfaceInteractionState(
      hovered: hovered ?? this.hovered,
      pressed: pressed ?? this.pressed,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is _SurfaceInteractionState &&
      other.hovered == hovered &&
      other.pressed == pressed;

  @override
  int get hashCode => Object.hash(hovered, pressed);
}

/// Smooth numeric count-up interpolation using tabular figures.
class AnimatedMetricCounter extends StatelessWidget {
  const AnimatedMetricCounter({
    super.key,
    required this.value,
    required this.builder,
    this.duration = StarkTokens.metricDuration,
  });

  final double value;
  final Widget Function(BuildContext context, double animatedValue) builder;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    if (MotionConfig.animationsDisabled(context)) {
      return builder(context, value);
    }
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: value),
      duration: duration,
      curve: StarkTokens.easeOut,
      builder: (context, val, _) => builder(context, val),
    );
  }
}

/// Slim rounded progress indicator bar (`4px` height by default) that animates
/// width smoothly from `0` to `progress` (clamped 0..1).
class AnimatedProgressFill extends StatelessWidget {
  const AnimatedProgressFill({
    super.key,
    required this.progress,
    required this.color,
    this.backgroundColor,
    this.minHeight = 4.0,
  });

  final double progress;
  final Color color;
  final Color? backgroundColor;
  final double minHeight;

  @override
  Widget build(BuildContext context) {
    final p = context.stark;
    final clamped = progress.clamp(0.0, 1.0);
    final trackColor =
        backgroundColor ?? p.border.withValues(alpha: context.isDarkMode ? 0.65 : 0.45);
    final reduceMotion = MotionConfig.animationsDisabled(context);

    Widget buildTrack(double fill) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(minHeight),
        child: Stack(
          children: [
            Container(
              height: minHeight,
              width: double.infinity,
              color: trackColor,
            ),
            FractionallySizedBox(
              widthFactor: fill,
              child: Container(
                height: minHeight,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(minHeight),
                ),
              ),
            ),
          ],
        ),
      );
    }

    if (reduceMotion) return buildTrack(clamped);
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: clamped),
      duration: StarkTokens.chartDuration,
      curve: StarkTokens.easeOut,
      builder: (context, value, _) => buildTrack(value),
    );
  }
}

/// Optional `6px` status dot with subtle breathing pulse ring for live operational
/// status indicators and critical/expired alerts.
class PulsingStatusDot extends StatefulWidget {
  const PulsingStatusDot({
    super.key,
    required this.color,
    this.size = 6.0,
    this.pulse = false,
  });

  final Color color;
  final double size;
  final bool pulse;

  @override
  State<PulsingStatusDot> createState() => _PulsingStatusDotState();
}

class _PulsingStatusDotState extends State<PulsingStatusDot>
    with SingleTickerProviderStateMixin {
  AnimationController? _controller;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncController();
  }

  @override
  void didUpdateWidget(covariant PulsingStatusDot oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.pulse != widget.pulse) {
      _syncController();
    }
  }

  void _syncController() {
    final shouldPulse =
        widget.pulse &&
        MotionConfig.shouldAnimateContinuously &&
        !MotionConfig.animationsDisabled(context);

    if (shouldPulse && _controller == null) {
      _controller = AnimationController(
        vsync: this,
        duration: StarkTokens.pulseDuration,
      )..repeat();
    } else if (!shouldPulse && _controller != null) {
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
    final dot = Container(
      width: widget.size,
      height: widget.size,
      decoration: BoxDecoration(color: widget.color, shape: BoxShape.circle),
    );

    final ctrl = _controller;
    if (ctrl == null) return dot;

    return RepaintBoundary(
      child: SizedBox(
        width: widget.size * 2.1,
        height: widget.size * 2.1,
        child: AnimatedBuilder(
          animation: ctrl,
          child: dot,
          builder: (context, child) {
            final t = Curves.easeOut.transform(ctrl.value);
            return Stack(
              alignment: Alignment.center,
              children: [
                Transform.scale(
                  scale: 0.9 + (t * 1.15),
                  child: Container(
                    width: widget.size,
                    height: widget.size,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: widget.color.withValues(alpha: (1 - t) * 0.42),
                    ),
                  ),
                ),
                child!,
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Custom route transition featuring subtle slide + fade.
class SmoothRouteTransition<T> extends PageRouteBuilder<T> {
  SmoothRouteTransition({required WidgetBuilder builder, super.settings})
    : super(
        transitionDuration: const Duration(milliseconds: 260),
        reverseTransitionDuration: const Duration(milliseconds: 210),
        pageBuilder: (context, animation, secondaryAnimation) =>
            builder(context),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          if (MotionConfig.animationsDisabled(context)) return child;
          final curved = CurvedAnimation(
            parent: animation,
            curve: StarkTokens.easeOut,
            reverseCurve: Curves.easeInCubic,
          );
          return FadeTransition(
            opacity: curved,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.016),
                end: Offset.zero,
              ).animate(curved),
              child: child,
            ),
          );
        },
      );
}

/// Elevated executive card container matching `StarkPalette` light/dark surfaces.
class StarkSurfaceCard extends StatelessWidget {
  const StarkSurfaceCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.borderRadius = StarkTokens.radiusCard,
    this.backgroundColor,
    this.borderColor,
    this.elevated = true,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final Color? backgroundColor;
  final Color? borderColor;
  final bool elevated;

  @override
  Widget build(BuildContext context) {
    final p = context.stark;
    return Container(
      decoration: BoxDecoration(
        color: backgroundColor ?? p.surface,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(color: borderColor ?? p.border),
        boxShadow: elevated ? p.cardShadows : null,
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(padding: padding, child: child),
    );
  }
}

/// Card header with icon container, title, optional subtitle, and optional trailing.
class SectionCardHeader extends StatelessWidget {
  const SectionCardHeader({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.iconColor,
    this.iconBgColor,
    this.trailing,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final Color? iconColor;
  final Color? iconBgColor;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final p = context.stark;
    final fg = iconColor ?? p.primary;
    final bg = iconBgColor ?? p.primarySoft;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: fg.withValues(alpha: 0.2)),
          ),
          child: Icon(icon, color: fg, size: 18),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: StarkTokens.displayStyle(
                  color: p.ink,
                  fontSize: 15.5,
                  fontWeight: FontWeight.w600,
                ),
                overflow: TextOverflow.ellipsis,
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 1.5),
                Text(
                  subtitle!,
                  style: TextStyle(
                    color: p.subtleInk,
                    fontSize: 12,
                    fontWeight: FontWeight.w400,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ],
          ),
        ),
        if (trailing != null) ...[const SizedBox(width: 10), trailing!],
      ],
    );
  }
}

/// Adaptive page header bar handling responsive wrapping cleanly down to 360px.
class ResponsivePageHeader extends StatelessWidget {
  const ResponsivePageHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.badges = const [],
    this.actions = const [],
    this.onBack,
    this.backTooltip,
  });

  final String title;
  final String? subtitle;
  final List<Widget> badges;
  final List<Widget> actions;
  final VoidCallback? onBack;
  final String? backTooltip;

  @override
  Widget build(BuildContext context) {
    final p = context.stark;
    return LayoutBuilder(
      builder: (context, constraints) {
        final isCompact = constraints.maxWidth < 720;

        final titleBlock = Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            if (onBack != null) ...[
              IconButton.outlined(
                tooltip: backTooltip ?? 'Back',
                onPressed: onBack,
                icon: const Icon(Icons.arrow_back_rounded, size: 18),
                style: IconButton.styleFrom(
                  backgroundColor: p.surface,
                  side: BorderSide(color: p.border),
                  foregroundColor: p.ink,
                ),
              ),
              const SizedBox(width: 12),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 10,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        title,
                        style: StarkTokens.displayStyle(
                          color: p.ink,
                          fontSize: isCompact ? 22 : 26,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      ...badges,
                    ],
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      subtitle!,
                      style: TextStyle(
                        color: p.mutedInk,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w400,
                        height: 1.4,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        );

        if (actions.isEmpty) return titleBlock;

        final actionWrap = Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: actions,
        );

        if (isCompact) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [titleBlock, const SizedBox(height: 14), actionWrap],
          );
        }

        return Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(child: titleBlock),
            const SizedBox(width: 16),
            actionWrap,
          ],
        );
      },
    );
  }
}

/// Monospace badge pill for vehicle plates, license codes, and identifiers.
class CodePillBadge extends StatelessWidget {
  const CodePillBadge({
    super.key,
    required this.label,
    this.onTap,
    this.backgroundColor,
    this.borderColor,
    this.textColor,
    this.fontSize = 12,
  });

  final String label;
  final VoidCallback? onTap;
  final Color? backgroundColor;
  final Color? borderColor;
  final Color? textColor;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final p = context.stark;
    final fg = textColor ?? (onTap != null ? p.primary : p.ink);
    final bg = backgroundColor ?? (onTap != null ? p.primarySoft : p.surfaceNested);
    final border =
        borderColor ?? (onTap != null ? p.primaryBorder : p.border);

    final pill = Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4.5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: border),
      ),
      child: Text(
        label,
        overflow: TextOverflow.ellipsis,
        style: StarkTokens.monoStyle(
          color: fg,
          fontSize: fontSize,
          fontWeight: FontWeight.w700,
        ),
      ),
    );

    if (onTap == null) return pill;
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: pill,
      ),
    );
  }
}

/// Opens a modal dialog with subtle `0.94 -> 1.0` scale + fade entrance,
/// respecting `MediaQuery.disableAnimations`.
Future<T?> showScaledDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool barrierDismissible = true,
  String barrierLabel = 'Dismiss dialog',
}) {
  final p = context.stark;
  final reduceMotion = MotionConfig.animationsDisabled(context);

  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: barrierDismissible,
    barrierLabel: barrierLabel,
    barrierColor: p.scrim,
    transitionDuration: reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 210),
    pageBuilder: (dialogContext, animation, secondaryAnimation) =>
        builder(dialogContext),
    transitionBuilder: (dialogContext, animation, secondaryAnimation, child) {
      if (reduceMotion) return child;
      final curved = CurvedAnimation(
        parent: animation,
        curve: StarkTokens.easeOut,
        reverseCurve: Curves.easeInCubic,
      );
      return FadeTransition(
        opacity: curved,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.94, end: 1.0).animate(curved),
          child: child,
        ),
      );
    },
  );
}

