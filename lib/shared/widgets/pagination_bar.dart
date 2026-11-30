import 'package:flutter/material.dart';
import 'package:vms_frontend/core/theme/design_tokens.dart';

class PaginationBar extends StatelessWidget {
  const PaginationBar({
    super.key,
    required this.page,
    required this.size,
    required this.totalElements,
    required this.totalPages,
    required this.hasPrevious,
    required this.hasNext,
    required this.itemLabel,
    required this.onPageChanged,
    required this.onSizeChanged,
  });

  final int page;
  final int size;
  final int totalElements;
  final int totalPages;
  final bool hasPrevious;
  final bool hasNext;
  final String itemLabel;
  final ValueChanged<int> onPageChanged;
  final ValueChanged<int> onSizeChanged;

  @override
  Widget build(BuildContext context) {
    final p = context.stark;
    final start = totalElements == 0 ? 0 : (page * size) + 1;
    final end = totalElements == 0
        ? 0
        : ((page + 1) * size).clamp(0, totalElements);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      decoration: BoxDecoration(
        color: p.surfaceNested.withValues(alpha: 0.6),
      ),
      child: Wrap(
        spacing: 16,
        runSpacing: 10,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(
            totalElements == 0
                ? 'Showing 0 $itemLabel'
                : 'Showing $start–$end of $totalElements $itemLabel',
            style: TextStyle(
              color: p.mutedInk,
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Rows:',
                    style: TextStyle(color: p.mutedInk, fontSize: 12.5),
                  ),
                  const SizedBox(width: 8),
                  DropdownButton<int>(
                    value: size,
                    isDense: true,
                    underline: const SizedBox.shrink(),
                    style: TextStyle(
                      color: p.ink,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                    items: const [10, 20, 50]
                        .map(
                          (s) => DropdownMenuItem<int>(
                            value: s,
                            child: Text('$s'),
                          ),
                        )
                        .toList(),
                    onChanged: (next) {
                      if (next != null && next != size) {
                        onSizeChanged(next);
                      }
                    },
                  ),
                ],
              ),
              Text(
                totalPages <= 0 ? 'Page 1 of 1' : 'Page ${page + 1} of $totalPages',
                style: TextStyle(
                  color: p.ink,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton.outlined(
                    tooltip: 'Previous page',
                    onPressed: hasPrevious
                        ? () => onPageChanged(page - 1)
                        : null,
                    icon: const Icon(Icons.chevron_left_rounded, size: 18),
                    visualDensity: VisualDensity.compact,
                    style: IconButton.styleFrom(
                      backgroundColor: p.surface,
                      side: BorderSide(color: p.border),
                    ),
                  ),
                  const SizedBox(width: 6),
                  IconButton.outlined(
                    tooltip: 'Next page',
                    onPressed: hasNext ? () => onPageChanged(page + 1) : null,
                    icon: const Icon(Icons.chevron_right_rounded, size: 18),
                    visualDensity: VisualDensity.compact,
                    style: IconButton.styleFrom(
                      backgroundColor: p.surface,
                      side: BorderSide(color: p.border),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}
