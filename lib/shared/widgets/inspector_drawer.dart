import 'package:flutter/material.dart';
import 'package:vms_frontend/core/theme/design_tokens.dart';
import 'package:vms_frontend/shared/widgets/motion_kit.dart';

/// Opens a smooth right-side slide-over inspector drawer (`420px–520px` on
/// desktop/tablet, adaptive full sheet on narrow mobile viewports) while
/// keeping table/board context visible behind a dimmed backdrop scrim.
Future<T?> showInspectorDrawer<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  double width = 500.0,
  String barrierLabel = 'Close detail inspector',
}) {
  final p = context.stark;
  final reduceMotion = MotionConfig.animationsDisabled(context);

  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: true,
    barrierLabel: barrierLabel,
    barrierColor: p.scrim,
    transitionDuration: reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 280),
    pageBuilder: (dialogContext, animation, secondaryAnimation) {
      final mediaWidth = MediaQuery.sizeOf(dialogContext).width;
      final clampedWidth = mediaWidth < 600
          ? mediaWidth
          : width.clamp(420.0, 520.0);

      return SafeArea(
        child: Align(
          alignment: Alignment.centerRight,
          child: Material(
            color: p.surface,
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            child: Container(
              width: clampedWidth,
              height: double.infinity,
              decoration: BoxDecoration(
                color: p.surface,
                border: Border(left: BorderSide(color: p.border)),
                boxShadow: [
                  BoxShadow(
                    color: p.ambientShadow.withValues(alpha: 0.32),
                    blurRadius: 36,
                    offset: const Offset(-10, 0),
                  ),
                ],
              ),
              child: builder(dialogContext),
            ),
          ),
        ),
      );
    },
    transitionBuilder: (dialogContext, animation, secondaryAnimation, child) {
      if (reduceMotion) return child;
      final curved = CurvedAnimation(
        parent: animation,
        curve: StarkTokens.easeOut,
        reverseCurve: Curves.easeInCubic,
      );
      return SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(1.0, 0.0),
          end: Offset.zero,
        ).animate(curved),
        child: FadeTransition(opacity: curved, child: child),
      );
    },
  );
}
