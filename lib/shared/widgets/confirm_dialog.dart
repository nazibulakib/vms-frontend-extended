import 'package:flutter/material.dart';
import 'package:vms_frontend/core/theme/app_theme.dart';

Future<bool> showConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  bool destructive = true,
}) async {
  final iconBg = destructive
      ? AppTheme.statusDisconnectedBg
      : AppTheme.starkBlueLight;
  final iconColor = destructive
      ? AppTheme.statusDisconnectedText
      : AppTheme.starkBlue;

  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(
              destructive
                  ? Icons.warning_amber_rounded
                  : Icons.help_outline_rounded,
              size: 19,
              color: iconColor,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(child: Text(title)),
        ],
      ),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Text(
          message,
          style: const TextStyle(
            color: AppTheme.mutedInk,
            fontSize: 13.5,
            height: 1.5,
          ),
        ),
      ),
      actions: [
        OutlinedButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: destructive
                ? AppTheme.statusDisconnectedText
                : AppTheme.starkBlue,
            foregroundColor: Colors.white,
          ),
          onPressed: () => Navigator.pop(dialogContext, true),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return confirmed == true;
}
