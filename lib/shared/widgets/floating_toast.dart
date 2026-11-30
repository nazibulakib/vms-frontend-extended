import 'dart:async';

import 'package:flutter/material.dart';
import 'package:vms_frontend/core/theme/design_tokens.dart';
import 'package:vms_frontend/shared/widgets/motion_kit.dart';

enum ToastTone { success, error, warning, info }

/// Sleek floating toast notification overlay (top-right on desktop, top-center
/// on compact viewports) replacing abrupt bottom SnackBars.
class FloatingToast {
  FloatingToast._();

  static OverlayEntry? _activeEntry;

  static void dismissCurrent() {
    _activeEntry?.remove();
    _activeEntry = null;
  }

  static void show(
    BuildContext context, {
    required String message,
    ToastTone tone = ToastTone.info,
    Duration duration = const Duration(seconds: 4),
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) {
      ScaffoldMessenger.maybeOf(
        context,
      )?.showSnackBar(SnackBar(content: Text(message)));
      return;
    }

    dismissCurrent();

    late final OverlayEntry entry;
    void removeEntry() {
      if (_activeEntry == entry) {
        _activeEntry = null;
      }
      if (entry.mounted) {
        entry.remove();
      }
    }

    entry = OverlayEntry(
      builder: (overlayContext) => _FloatingToastOverlay(
        message: message,
        tone: tone,
        duration: duration,
        actionLabel: actionLabel,
        onAction: onAction,
        onDismissed: removeEntry,
      ),
    );

    _activeEntry = entry;
    overlay.insert(entry);
  }

  static void success(BuildContext context, String message) =>
      show(context, message: message, tone: ToastTone.success);

  static void error(BuildContext context, String message) => show(
    context,
    message: message,
    tone: ToastTone.error,
    duration: const Duration(seconds: 5),
  );

  static void warning(BuildContext context, String message) =>
      show(context, message: message, tone: ToastTone.warning);

  static void info(BuildContext context, String message) =>
      show(context, message: message, tone: ToastTone.info);
}

class _FloatingToastOverlay extends StatefulWidget {
  const _FloatingToastOverlay({
    required this.message,
    required this.tone,
    required this.duration,
    required this.onDismissed,
    this.actionLabel,
    this.onAction,
  });

  final String message;
  final ToastTone tone;
  final Duration duration;
  final String? actionLabel;
  final VoidCallback? onAction;
  final VoidCallback onDismissed;

  @override
  State<_FloatingToastOverlay> createState() => _FloatingToastOverlayState();
}

class _FloatingToastOverlayState extends State<_FloatingToastOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _opacity;
  late final Animation<Offset> _slide;
  Timer? _autoDismissTimer;
  bool _dismissing = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 240),
      reverseDuration: const Duration(milliseconds: 180),
    );
    final curve = CurvedAnimation(
      parent: _controller,
      curve: StarkTokens.easeOut,
      reverseCurve: Curves.easeInCubic,
    );
    _opacity = curve;
    _slide = Tween<Offset>(
      begin: const Offset(0.08, -0.15),
      end: Offset.zero,
    ).animate(curve);

    _controller.forward();
    if (MotionConfig.shouldAnimateContinuously) {
      _autoDismissTimer = Timer(widget.duration, _dismiss);
    }
  }

  Future<void> _dismiss() async {
    if (_dismissing || !mounted) return;
    _dismissing = true;
    _autoDismissTimer?.cancel();
    if (!MotionConfig.animationsDisabled(context)) {
      await _controller.reverse();
    }
    if (mounted) widget.onDismissed();
  }

  @override
  void dispose() {
    _autoDismissTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.stark;
    final media = MediaQuery.of(context);
    final isMobile = media.size.width < StarkTokens.mobileBreakpoint;

    final (IconData icon, Color fg, Color bg, Color border) = switch (widget
        .tone) {
      ToastTone.success => (
        Icons.check_circle_rounded,
        p.success,
        p.successBg,
        p.successBorder,
      ),
      ToastTone.error => (
        Icons.error_rounded,
        p.danger,
        p.dangerBg,
        p.dangerBorder,
      ),
      ToastTone.warning => (
        Icons.warning_amber_rounded,
        p.warning,
        p.warningBg,
        p.warningBorder,
      ),
      ToastTone.info => (Icons.info_rounded, p.info, p.infoBg, p.infoBorder),
    };

    final toastCard = Semantics(
      liveRegion: true,
      child: Material(
        type: MaterialType.transparency,
        child: Container(
          constraints: const BoxConstraints(maxWidth: 400),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: p.surfaceElevated,
            borderRadius: BorderRadius.circular(StarkTokens.radiusNested),
            border: Border.all(color: border),
            boxShadow: [
              BoxShadow(
                color: p.ambientShadow.withValues(alpha: 0.22),
                blurRadius: 24,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, size: 17, color: fg),
              ),
              const SizedBox(width: 12),
              Flexible(
                child: Text(
                  widget.message,
                  style: TextStyle(
                    color: p.ink,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    height: 1.35,
                  ),
                ),
              ),
              if (widget.actionLabel != null && widget.onAction != null) ...[
                const SizedBox(width: 8),
                TextButton(
                  onPressed: () {
                    widget.onAction?.call();
                    unawaited(_dismiss());
                  },
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                  child: Text(widget.actionLabel!),
                ),
              ],
              const SizedBox(width: 4),
              IconButton(
                tooltip: 'Dismiss notification',
                onPressed: _dismiss,
                icon: Icon(Icons.close_rounded, size: 16, color: p.subtleInk),
                visualDensity: VisualDensity.compact,
                constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                padding: EdgeInsets.zero,
              ),
            ],
          ),
        ),
      ),
    );

    final animatedToast = MotionConfig.animationsDisabled(context)
        ? toastCard
        : FadeTransition(
            opacity: _opacity,
            child: SlideTransition(position: _slide, child: toastCard),
          );

    return Positioned(
      top: media.padding.top + 16,
      right: isMobile ? 16 : 24,
      left: isMobile ? 16 : null,
      child: Align(
        alignment: isMobile ? Alignment.topCenter : Alignment.topRight,
        child: animatedToast,
      ),
    );
  }
}
