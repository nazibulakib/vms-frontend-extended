import 'package:flutter/material.dart';
import 'package:vms_frontend/core/theme/design_tokens.dart';
import 'package:vms_frontend/shared/widgets/motion_kit.dart';

Future<bool> showConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  String confirmLabel = 'Confirm',
  bool destructive = true,
}) async {
  final confirmed = await showScaledDialog<bool>(
    context: context,
    barrierLabel: 'Dismiss confirmation dialog',
    builder: (dialogContext) {
      final p = dialogContext.stark;
      final toneColor = destructive ? p.danger : p.primary;
      final toneBg = destructive ? p.dangerBg : p.primarySoft;
      final toneBorder = destructive ? p.dangerBorder : p.primaryBorder;

      return Dialog(
        backgroundColor: p.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(StarkTokens.radiusDialog),
          side: BorderSide(color: p.border),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: toneBg,
                        borderRadius: BorderRadius.circular(11),
                        border: Border.all(color: toneBorder),
                      ),
                      child: Icon(
                        destructive
                            ? Icons.warning_amber_rounded
                            : Icons.help_outline_rounded,
                        color: toneColor,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        title,
                        style: StarkTokens.displayStyle(
                          color: p.ink,
                          fontSize: 17.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Close',
                      onPressed: () => Navigator.of(dialogContext).pop(false),
                      icon: Icon(
                        Icons.close_rounded,
                        size: 18,
                        color: p.subtleInk,
                      ),
                      visualDensity: VisualDensity.compact,
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  message,
                  style: TextStyle(
                    color: p.mutedInk,
                    fontSize: 13.5,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 22),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    OutlinedButton(
                      onPressed: () => Navigator.of(dialogContext).pop(false),
                      child: const Text('Cancel'),
                    ),
                    const SizedBox(width: 10),
                    FilledButton(
                      style: destructive
                          ? FilledButton.styleFrom(
                              backgroundColor: p.danger,
                              foregroundColor: Colors.white,
                            )
                          : null,
                      onPressed: () => Navigator.of(dialogContext).pop(true),
                      child: Text(confirmLabel),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
  return confirmed ?? false;
}
