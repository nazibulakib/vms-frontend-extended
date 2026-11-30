import 'dart:async';

import 'package:flutter/material.dart';
import 'package:vms_frontend/core/theme/design_tokens.dart';

/// Accessible progress state for requests that may be delayed by a cold start.
class ServerRequestProgress extends StatefulWidget {
  const ServerRequestProgress({super.key});

  @override
  State<ServerRequestProgress> createState() => _ServerRequestProgressState();
}

class _ServerRequestProgressState extends State<ServerRequestProgress> {
  static const _waitMessage =
      'The server may be waking from inactivity. Startup can take up to 3 minutes. Please keep this page open without clicking again.';

  Timer? _waitTimer;
  bool _showWaitMessage = false;

  @override
  void initState() {
    super.initState();
    _waitTimer = Timer(const Duration(seconds: 4), () {
      if (mounted) setState(() => _showWaitMessage = true);
    });
  }

  @override
  void dispose() {
    _waitTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.stark;
    return Semantics(
      liveRegion: true,
      label: _showWaitMessage
          ? 'Request in progress. $_waitMessage'
          : 'Request in progress. Please wait.',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 30,
            height: 30,
            child: CircularProgressIndicator(
              strokeWidth: 2.8,
              color: p.primary,
              semanticsLabel: 'Request in progress',
            ),
          ),
          AnimatedSize(
            duration: StarkTokens.standardDuration,
            curve: StarkTokens.easeOut,
            child: _showWaitMessage
                ? Padding(
                    padding: const EdgeInsets.only(top: 16),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 400),
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: p.warningBg,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: p.warningBorder),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.schedule_rounded,
                              color: p.warning,
                              size: 18,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                _waitMessage,
                                textAlign: TextAlign.left,
                                style: TextStyle(
                                  color: p.warning,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w500,
                                  height: 1.45,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }
}
