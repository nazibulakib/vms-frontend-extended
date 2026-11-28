import 'package:flutter/material.dart';
import 'package:vms_frontend/core/theme/app_theme.dart';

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
    final start = totalElements == 0 ? 0 : (page * size) + 1;
    final end = totalElements == 0
        ? 0
        : ((page + 1) * size).clamp(0, totalElements);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      child: Wrap(
        spacing: 12,
        runSpacing: 10,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(
            'Showing $start–$end of $totalElements $itemLabel',
            style: const TextStyle(
              color: AppTheme.mutedInk,
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
              fontFeatures: [FontFeature.tabularFigures()],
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
                  const Text(
                    'Rows:',
                    style: TextStyle(
                      color: AppTheme.mutedInk,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    decoration: BoxDecoration(
                      color: AppTheme.surfaceAlt,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppTheme.border),
                    ),
                    child: DropdownButton<int>(
                      value: size,
                      isDense: true,
                      underline: const SizedBox.shrink(),
                      borderRadius: BorderRadius.circular(10),
                      style: const TextStyle(
                        fontFamily: AppTheme.bodyFont,
                        color: AppTheme.ink,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                      items: const [10, 20, 50]
                          .map(
                            (s) => DropdownMenuItem<int>(
                              value: s,
                              child: Text('$s'),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        if (value != null && value != size) {
                          onSizeChanged(value);
                        }
                      },
                    ),
                  ),
                ],
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Page ${totalPages == 0 ? 0 : page + 1} of $totalPages',
                    style: const TextStyle(
                      color: AppTheme.ink,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.outlined(
                    tooltip: 'Previous page',
                    onPressed: hasPrevious
                        ? () => onPageChanged(page - 1)
                        : null,
                    icon: const Icon(Icons.chevron_left_rounded, size: 18),
                    visualDensity: VisualDensity.compact,
                    style: IconButton.styleFrom(
                      side: const BorderSide(color: AppTheme.border),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  IconButton.outlined(
                    tooltip: 'Next page',
                    onPressed: hasNext ? () => onPageChanged(page + 1) : null,
                    icon: const Icon(Icons.chevron_right_rounded, size: 18),
                    visualDensity: VisualDensity.compact,
                    style: IconButton.styleFrom(
                      side: const BorderSide(color: AppTheme.border),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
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
