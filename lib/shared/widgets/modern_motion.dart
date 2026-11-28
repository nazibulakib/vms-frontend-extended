import 'package:flutter/material.dart';
import 'package:vms_frontend/core/theme/app_theme.dart';

/// Smooth staggered fade-and-slide entrance without pending timers.
class AnimatedEntrance extends StatefulWidget {
  const AnimatedEntrance({
    super.key,
    required this.child,
    this.delayMs = 0,
    this.durationMs = 380,
    this.slideOffset = const Offset(0, 0.03),
  });

  final Widget child;
  final int delayMs;
  final int durationMs;
  final Offset slideOffset;

  @override
  State<AnimatedEntrance> createState() => _AnimatedEntranceState();
}

class _AnimatedEntranceState extends State<AnimatedEntrance>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _opacity;
  late final Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();
    final totalMs = widget.delayMs + widget.durationMs;
    _controller = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: totalMs <= 0 ? 1 : totalMs),
    );
    final start = totalMs <= 0 ? 0.0 : widget.delayMs / totalMs;
    final curve = CurvedAnimation(
      parent: _controller,
      curve: Interval(start.clamp(0.0, 0.9), 1.0, curve: Curves.easeOutCubic),
    );
    _opacity = curve;
    _slide = Tween<Offset>(
      begin: widget.slideOffset,
      end: Offset.zero,
    ).animate(curve);
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _opacity,
      child: SlideTransition(position: _slide, child: widget.child),
    );
  }
}

/// Interactive card container with smooth hover lift, border accent, and ripple.
class InteractiveHoverCard extends StatefulWidget {
  const InteractiveHoverCard({
    super.key,
    required this.child,
    this.width,
    this.padding = const EdgeInsets.all(20),
    this.borderRadius = AppTheme.cardRadius,
    this.onTap,
    this.hoverBorderColor,
  });

  final Widget child;
  final double? width;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final VoidCallback? onTap;
  final Color? hoverBorderColor;

  @override
  State<InteractiveHoverCard> createState() => _InteractiveHoverCardState();
}

class _InteractiveHoverCardState extends State<InteractiveHoverCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(widget.borderRadius);
    final activeHover = _hovered && widget.onTap != null;
    final hoverTint =
        widget.hoverBorderColor ?? AppTheme.starkBlue.withValues(alpha: 0.35);

    return MouseRegion(
      cursor: widget.onTap != null
          ? SystemMouseCursors.click
          : MouseCursor.defer,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        width: widget.width,
        transform: Matrix4.translationValues(0, activeHover ? -2.0 : 0.0, 0),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: radius,
          border: Border.all(
            color: activeHover ? hoverTint : AppTheme.border,
          ),
          boxShadow: activeHover ? AppTheme.hoverShadow : AppTheme.cardShadow,
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: radius,
          child: InkWell(
            onTap: widget.onTap,
            borderRadius: radius,
            hoverColor: AppTheme.starkBlueLight.withValues(alpha: 0.14),
            splashColor: AppTheme.starkBlueLight.withValues(alpha: 0.3),
            child: Padding(padding: widget.padding, child: widget.child),
          ),
        ),
      ),
    );
  }
}

/// Animated linear progress bar that glides smoothly to target ratios.
class AnimatedProgressFill extends StatelessWidget {
  const AnimatedProgressFill({
    super.key,
    required this.progress,
    required this.color,
    this.backgroundColor = AppTheme.border,
    this.minHeight = 5.0,
    this.duration = const Duration(milliseconds: 650),
  });

  final double progress;
  final Color color;
  final Color backgroundColor;
  final double minHeight;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    final target = progress.clamp(0.0, 1.0);
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: target),
      duration: duration,
      curve: Curves.easeOutCubic,
      builder: (context, value, _) {
        return ClipRRect(
          borderRadius: BorderRadius.circular(minHeight),
          child: LinearProgressIndicator(
            value: value,
            backgroundColor: backgroundColor,
            valueColor: AlwaysStoppedAnimation<Color>(color),
            minHeight: minHeight,
          ),
        );
      },
    );
  }
}

/// Smooth animated numeric display for KPI figures and percentages.
class AnimatedMetricValue extends StatelessWidget {
  const AnimatedMetricValue({
    super.key,
    required this.target,
    required this.formatter,
    this.style,
    this.duration = const Duration(milliseconds: 550),
  });

  final double target;
  final String Function(double value) formatter;
  final TextStyle? style;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: target),
      duration: duration,
      curve: Curves.easeOutCubic,
      builder: (context, value, _) {
        return Text(
          formatter(value),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: style,
        );
      },
    );
  }
}

/// Consistent icon-chip + title header used inside detail & dashboard cards.
class SectionCardHeader extends StatelessWidget {
  const SectionCardHeader({
    super.key,
    required this.icon,
    required this.title,
    this.iconColor = AppTheme.starkBlue,
    this.iconBgColor = AppTheme.starkBlueLight,
    this.trailing,
  });

  final IconData icon;
  final String title;
  final Color iconColor;
  final Color iconBgColor;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            color: iconBgColor,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, size: 17, color: iconColor),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            title,
            style: AppTheme.displayStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.1,
            ),
          ),
        ),
        ?trailing,
      ],
    );
  }
}
