import 'package:flutter/material.dart';
import 'package:vms_frontend/core/theme/design_tokens.dart';
import 'package:vms_frontend/shared/widgets/server_request_progress.dart';

/// Reusable centralized loading state widget.
class LoadingIndicator extends StatelessWidget {
  final String? message;

  const LoadingIndicator({super.key, this.message});

  @override
  Widget build(BuildContext context) {
    final p = context.stark;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const ServerRequestProgress(),
          if (message != null) ...[
            const SizedBox(height: 16),
            Text(
              message!,
              style: TextStyle(
                color: p.mutedInk,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
