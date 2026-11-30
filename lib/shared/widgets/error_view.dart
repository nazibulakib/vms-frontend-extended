import 'package:flutter/material.dart';
import 'package:vms_frontend/core/theme/design_tokens.dart';

/// Reusable centralized error state widget with adaptive styling & retry CTA.
class ErrorView extends StatelessWidget {
  final String title;
  final String message;
  final VoidCallback? onRetry;

  const ErrorView({
    super.key,
    this.title = 'An error occurred',
    required this.message,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.stark;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: p.dangerBg,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: p.dangerBorder),
                ),
                child: Icon(
                  Icons.error_outline_rounded,
                  size: 28,
                  color: p.danger,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                title,
                style: StarkTokens.displayStyle(
                  color: p.ink,
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                message,
                style: TextStyle(color: p.mutedInk, fontSize: 13, height: 1.5),
                textAlign: TextAlign.center,
              ),
              if (onRetry != null) ...[
                const SizedBox(height: 20),
                FilledButton.icon(
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh_rounded, size: 17),
                  label: const Text('Retry'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
