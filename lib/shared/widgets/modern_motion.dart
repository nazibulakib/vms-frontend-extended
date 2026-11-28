import 'package:flutter/material.dart';
import 'package:vms_frontend/core/theme/app_theme.dart';

/// Smooth staggered fade-and-slide entrance without pending timers.
class AnimatedEntrance extends StatefulWidget {
  const AnimatedEntrance({
    super.key,
    required this.child,
    this.delayMs = 0,
    this.durationMs = 380,
    this.slideOffset = const Offset(0, 0.025),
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

/// Standardized white surface card with subtle border and elevation.
class StarkSurfaceCard extends StatelessWidget {
  const StarkSurfaceCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.radius = AppTheme.cardRadius,
    this.borderColor = AppTheme.border,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Color borderColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: AppTheme.surfaceDecoration(
        radius: radius,
        borderColor: borderColor,
      ),
      child: child,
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
        widget.hoverBorderColor ?? AppTheme.starkBlue.withValues(alpha: 0.38);

    return MouseRegion(
      cursor: widget.onTap != null
          ? SystemMouseCursors.click
          : MouseCursor.defer,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
        width: widget.width,
        transform: Matrix4.translationValues(0, activeHover ? -2.5 : 0.0, 0),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: radius,
          border: Border.all(color: activeHover ? hoverTint : AppTheme.border),
          boxShadow: activeHover ? AppTheme.hoverShadow : AppTheme.cardShadow,
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: radius,
          child: InkWell(
            onTap: widget.onTap,
            borderRadius: radius,
            hoverColor: AppTheme.starkBlueSoft.withValues(alpha: 0.65),
            splashColor: AppTheme.starkBlueLight.withValues(alpha: 0.35),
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
    this.backgroundColor = AppTheme.borderSubtle,
    this.minHeight = 5.5,
    this.duration = const Duration(milliseconds: 680),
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

/// Smooth animated numeric display using tabular figures to eliminate horizontal jitter.
class AnimatedMetricValue extends StatelessWidget {
  const AnimatedMetricValue({
    super.key,
    required this.target,
    required this.formatter,
    this.style,
    this.duration = const Duration(milliseconds: 580),
  });

  final double target;
  final String Function(double value) formatter;
  final TextStyle? style;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    final effectiveStyle = (style ?? AppTheme.displayStyle(tabularFigures: true))
        .copyWith(fontFeatures: const [FontFeature.tabularFigures()]);
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: target),
      duration: duration,
      curve: Curves.easeOutCubic,
      builder: (context, value, _) {
        return Text(
          formatter(value),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: effectiveStyle,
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
    this.subtitle,
    this.iconColor = AppTheme.starkBlue,
    this.iconBgColor = AppTheme.starkBlueLight,
    this.trailing,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final Color iconColor;
  final Color iconBgColor;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: iconBgColor,
            borderRadius: BorderRadius.circular(9),
            border: Border.all(color: iconColor.withValues(alpha: 0.14)),
          ),
          child: Icon(icon, size: 17, color: iconColor),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: AppTheme.displayStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.2,
                ),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 1),
                Text(
                  subtitle!,
                  style: const TextStyle(
                    color: AppTheme.mutedInk,
                    fontSize: 11.5,
                  ),
                ),
              ],
            ],
          ),
        ),
        ?trailing,
      ],
    );
  }
}

/// Responsive page header using Wrap to prevent horizontal overflow on narrow viewports.
class ResponsivePageHeader extends StatelessWidget {
  const ResponsivePageHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.isMonospaceTitle = false,
    this.badges = const <Widget>[],
    this.actions = const <Widget>[],
    this.onBack,
    this.backTooltip = 'Back',
  });

  final String title;
  final String? subtitle;
  final bool isMonospaceTitle;
  final List<Widget> badges;
  final List<Widget> actions;
  final VoidCallback? onBack;
  final String backTooltip;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 14,
      runSpacing: 12,
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            if (onBack != null) ...[
              IconButton(
                tooltip: backTooltip,
                icon: const Icon(Icons.arrow_back_rounded, size: 20),
                onPressed: onBack,
                style: IconButton.styleFrom(
                  backgroundColor: Colors.white,
                  side: const BorderSide(color: AppTheme.border),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppTheme.controlRadius),
                  ),
                ),
              ),
              const SizedBox(width: 10),
            ],
            Flexible(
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
                        style: isMonospaceTitle
                            ? AppTheme.monoStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.ink,
                                letterSpacing: 0.2,
                              )
                            : AppTheme.displayStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.ink,
                                letterSpacing: -0.5,
                              ),
                      ),
                      ...badges,
                    ],
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 3),
                    Text(
                      subtitle!,
                      style: const TextStyle(
                        color: AppTheme.mutedInk,
                        fontSize: 13,
                        height: 1.4,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
        if (actions.isNotEmpty)
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: actions,
          ),
      ],
    );
  }
}

/// Monospace badge chip for license plates and driver license codes.
class CodePillBadge extends StatelessWidget {
  const CodePillBadge({
    super.key,
    required this.label,
    this.onTap,
    this.fontSize = 12.5,
    this.padding = const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
  });

  final String label;
  final VoidCallback? onTap;
  final double fontSize;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final badge = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: AppTheme.starkBlueSoft,
        borderRadius: BorderRadius.circular(7),
        border: Border.all(
          color: AppTheme.starkBlueLight,
        ),
      ),
      child: Text(
        label,
        style: AppTheme.monoStyle(
          color: AppTheme.starkBlueDark,
          fontWeight: FontWeight.w700,
          fontSize: fontSize,
        ),
      ),
    );

    if (onTap == null) return badge;
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(7),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(7),
        hoverColor: AppTheme.starkBlueLight.withValues(alpha: 0.45),
        child: badge,
      ),
    );
  }
}
