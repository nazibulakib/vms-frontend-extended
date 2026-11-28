import 'dart:async';

import 'package:flutter/material.dart';
import 'package:vms_frontend/core/theme/app_theme.dart';
import 'package:vms_frontend/core/utils/formatters.dart';
import 'package:vms_frontend/features/drivers/driver.dart';
import 'package:vms_frontend/features/vehicles/vehicle.dart';
import 'package:vms_frontend/shared/widgets/error_view.dart';
import 'package:vms_frontend/shared/widgets/loading_indicator.dart';
import 'package:vms_frontend/shared/widgets/modern_motion.dart';
import 'package:vms_frontend/shared/widgets/pagination_bar.dart';
import 'package:vms_frontend/shared/widgets/status_badge.dart';

class DriverListScreen extends StatefulWidget {
  const DriverListScreen({
    super.key,
    required this.result,
    required this.query,
    required this.isLoading,
    this.errorMessage,
    required this.onQueryChanged,
    required this.onRefresh,
    required this.onCreate,
    required this.onView,
    required this.onEdit,
    required this.onDelete,
    this.onOpenVehicle,
  });

  final PagedResult<Driver>? result;
  final DriverQuery query;
  final bool isLoading;
  final String? errorMessage;
  final ValueChanged<DriverQuery> onQueryChanged;
  final Future<void> Function() onRefresh;
  final VoidCallback onCreate;
  final ValueChanged<Driver> onView;
  final ValueChanged<Driver> onEdit;
  final ValueChanged<Driver> onDelete;
  final ValueChanged<String>? onOpenVehicle;

  @override
  State<DriverListScreen> createState() => _DriverListScreenState();
}

class _DriverListScreenState extends State<DriverListScreen> {
  late final TextEditingController _searchController;
  Timer? _debounce;
  bool _isRefreshing = false;

  static const _sortOptions = <(String, String)>[
    ('fullName', 'Full Name'),
    ('licenseNumber', 'License Number'),
    ('status', 'Status'),
    ('licenseExpiryDate', 'License Expiry'),
  ];

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(text: widget.query.search);
  }

  @override
  void didUpdateWidget(covariant DriverListScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.query.search != oldWidget.query.search &&
        widget.query.search != _searchController.text) {
      _searchController.text = widget.query.search;
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      if (!mounted) return;
      widget.onQueryChanged(widget.query.copyWith(search: value, page: 0));
    });
  }

  void _resetFilters() {
    _debounce?.cancel();
    _searchController.clear();
    widget.onQueryChanged(
      DriverQuery(
        size: widget.query.size,
        sortBy: widget.query.sortBy,
        sortDir: widget.query.sortDir,
      ),
    );
  }

  Future<void> _refresh() async {
    setState(() => _isRefreshing = true);
    try {
      await widget.onRefresh();
    } finally {
      if (mounted) setState(() => _isRefreshing = false);
    }
  }

  bool get _hasActiveFilters =>
      widget.query.search.trim().isNotEmpty ||
      widget.query.status != null ||
      widget.query.assigned != null;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final isDesktop = width >= 900;
        final padding = width < 600 ? 16.0 : 28.0;
        final items = widget.result?.items ?? const <Driver>[];
        final totalElements = widget.result?.totalElements ?? 0;

        return ListView(
          padding: EdgeInsets.all(padding),
          children: [
            AnimatedEntrance(
              delayMs: 0,
              child: ResponsivePageHeader(
                title: 'Drivers',
                subtitle: 'Manage licensed drivers and active vehicle assignments.',
                actions: [
                  FilledButton.icon(
                    onPressed: widget.onCreate,
                    icon: const Icon(Icons.add, size: 17),
                    label: const Text('New Driver'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            AnimatedEntrance(
              delayMs: 60,
              child: StarkSurfaceCard(
                padding: EdgeInsets.zero,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Wrap(
                        spacing: 12,
                        runSpacing: 10,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          SizedBox(
                            width: width < 600 ? width - 64 : 250,
                            child: TextField(
                              controller: _searchController,
                              onChanged: _onSearchChanged,
                              onSubmitted: (val) {
                                _debounce?.cancel();
                                widget.onQueryChanged(
                                  widget.query.copyWith(search: val, page: 0),
                                );
                              },
                              decoration: InputDecoration(
                                hintText: 'Search name, license, phone...',
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 10,
                                ),
                                suffixIcon: _searchController.text.isNotEmpty
                                    ? IconButton(
                                        tooltip: 'Clear search',
                                        icon: const Icon(Icons.close, size: 16),
                                        onPressed: () {
                                          _searchController.clear();
                                          widget.onQueryChanged(
                                            widget.query.copyWith(
                                              search: '',
                                              page: 0,
                                            ),
                                          );
                                        },
                                      )
                                    : const Icon(
                                        Icons.search,
                                        size: 18,
                                        color: AppTheme.mutedInk,
                                      ),
                              ),
                            ),
                          ),
                          SizedBox(
                            width: width < 600 ? (width - 76) / 2 : 155,
                            child: DropdownButtonFormField<DriverStatus?>(
                              initialValue: widget.query.status,
                              isExpanded: true,
                              decoration: const InputDecoration(
                                labelText: 'Status',
                                contentPadding: EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 10,
                                ),
                              ),
                              items: [
                                const DropdownMenuItem<DriverStatus?>(
                                  value: null,
                                  child: Text('All Statuses'),
                                ),
                                ...DriverStatus.values.map(
                                  (s) => DropdownMenuItem<DriverStatus?>(
                                    value: s,
                                    child: Text(s.label),
                                  ),
                                ),
                              ],
                              onChanged: (val) => widget.onQueryChanged(
                                widget.query.copyWith(
                                  status: val,
                                  clearStatus: val == null,
                                  page: 0,
                                ),
                              ),
                            ),
                          ),
                          SizedBox(
                            width: width < 600 ? (width - 76) / 2 : 165,
                            child: DropdownButtonFormField<bool?>(
                              initialValue: widget.query.assigned,
                              isExpanded: true,
                              decoration: const InputDecoration(
                                labelText: 'Assignment',
                                contentPadding: EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 10,
                                ),
                              ),
                              items: const [
                                DropdownMenuItem<bool?>(
                                  value: null,
                                  child: Text('All Drivers'),
                                ),
                                DropdownMenuItem<bool?>(
                                  value: true,
                                  child: Text('Assigned'),
                                ),
                                DropdownMenuItem<bool?>(
                                  value: false,
                                  child: Text('Unassigned'),
                                ),
                              ],
                              onChanged: (val) => widget.onQueryChanged(
                                widget.query.copyWith(
                                  assigned: val,
                                  clearAssigned: val == null,
                                  page: 0,
                                ),
                              ),
                            ),
                          ),
                          SizedBox(
                            width: width < 600 ? (width - 76) / 2 : 165,
                            child: DropdownButtonFormField<String>(
                              initialValue: widget.query.sortBy,
                              isExpanded: true,
                              decoration: const InputDecoration(
                                labelText: 'Sort by',
                                contentPadding: EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 10,
                                ),
                              ),
                              items: _sortOptions
                                  .map(
                                    (opt) => DropdownMenuItem<String>(
                                      value: opt.$1,
                                      child: Text(opt.$2),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (val) {
                                if (val != null) {
                                  widget.onQueryChanged(
                                    widget.query.copyWith(
                                      sortBy: val,
                                      page: 0,
                                    ),
                                  );
                                }
                              },
                            ),
                          ),
                          IconButton.outlined(
                            tooltip: widget.query.sortDir == 'asc'
                                ? 'Ascending'
                                : 'Descending',
                            onPressed: () {
                              final next = widget.query.sortDir == 'asc'
                                  ? 'desc'
                                  : 'asc';
                              widget.onQueryChanged(
                                widget.query.copyWith(sortDir: next, page: 0),
                              );
                            },
                            icon: Icon(
                              widget.query.sortDir == 'asc'
                                  ? Icons.arrow_upward_rounded
                                  : Icons.arrow_downward_rounded,
                              size: 18,
                            ),
                            style: IconButton.styleFrom(
                              side: const BorderSide(color: AppTheme.border),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                          ),
                          IconButton.outlined(
                            tooltip: 'Refresh drivers',
                            onPressed: _isRefreshing ? null : _refresh,
                            icon: _isRefreshing
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.refresh_rounded, size: 18),
                            style: IconButton.styleFrom(
                              side: const BorderSide(color: AppTheme.border),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                          ),
                          if (_hasActiveFilters)
                            TextButton(
                              onPressed: _resetFilters,
                              child: const Text('Clear filters'),
                            ),
                        ],
                      ),
                    ),
                    const Divider(),
                    if (widget.isLoading && widget.result == null)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 48),
                        child: LoadingIndicator(message: 'Loading drivers…'),
                      )
                    else if (widget.errorMessage != null &&
                        widget.result == null)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 24),
                        child: ErrorView(
                          title: 'Could not load drivers',
                          message: widget.errorMessage!,
                          onRetry: widget.onRefresh,
                        ),
                      )
                    else if (items.isEmpty && !_hasActiveFilters)
                      _EmptyDriversView(onCreate: widget.onCreate)
                    else if (items.isEmpty)
                      _NoDriverMatchesView(onReset: _resetFilters)
                    else ...[
                      if (widget.isLoading)
                        const LinearProgressIndicator(minHeight: 2),
                      if (isDesktop)
                        _DriverDesktopTable(
                          drivers: items,
                          onView: widget.onView,
                          onEdit: widget.onEdit,
                          onDelete: widget.onDelete,
                          onOpenVehicle: widget.onOpenVehicle,
                        )
                      else
                        Padding(
                          padding: const EdgeInsets.all(12),
                          child: _DriverMobileCards(
                            drivers: items,
                            onView: widget.onView,
                            onEdit: widget.onEdit,
                            onDelete: widget.onDelete,
                            onOpenVehicle: widget.onOpenVehicle,
                          ),
                        ),
                      const Divider(),
                      PaginationBar(
                        page: widget.result?.page ?? 0,
                        size: widget.result?.size ?? widget.query.size,
                        totalElements: totalElements,
                        totalPages: widget.result?.totalPages ?? 1,
                        hasPrevious: widget.result?.hasPrevious ?? false,
                        hasNext: widget.result?.hasNext ?? false,
                        itemLabel: totalElements == 1 ? 'driver' : 'drivers',
                        onPageChanged: (p) =>
                            widget.onQueryChanged(widget.query.copyWith(page: p)),
                        onSizeChanged: (s) => widget.onQueryChanged(
                          widget.query.copyWith(size: s, page: 0),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _DriverDesktopTable extends StatelessWidget {
  const _DriverDesktopTable({
    required this.drivers,
    required this.onView,
    required this.onEdit,
    required this.onDelete,
    this.onOpenVehicle,
  });

  final List<Driver> drivers;
  final ValueChanged<Driver> onView;
  final ValueChanged<Driver> onEdit;
  final ValueChanged<Driver> onDelete;
  final ValueChanged<String>? onOpenVehicle;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 920),
        child: DataTable(
          horizontalMargin: 16,
          columnSpacing: 24,
          headingRowHeight: 44,
          dataRowMinHeight: 56,
          dataRowMaxHeight: 62,
          headingTextStyle: const TextStyle(
            color: AppTheme.mutedInk,
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.35,
          ),
          columns: const [
            DataColumn(label: Text('Driver Name')),
            DataColumn(label: Text('License Number')),
            DataColumn(label: Text('Phone')),
            DataColumn(label: Text('Assigned Vehicle')),
            DataColumn(label: Text('Status')),
            DataColumn(label: Text('Actions')),
          ],
          rows: drivers.map((driver) {
            final assigned = driver.assignedVehicle;
            return DataRow(
              cells: [
                DataCell(
                  InkWell(
                    borderRadius: BorderRadius.circular(6),
                    onTap: () => onView(driver),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 2,
                        vertical: 4,
                      ),
                      child: Text(
                        driver.fullName,
                        style: const TextStyle(
                          color: AppTheme.starkBlue,
                          fontWeight: FontWeight.w700,
                          fontSize: 13.5,
                        ),
                      ),
                    ),
                  ),
                ),
                DataCell(
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        driver.licenseNumber,
                        style: AppTheme.monoStyle(
                          color: AppTheme.ink,
                          fontWeight: FontWeight.w600,
                          fontSize: 12.5,
                        ),
                      ),
                      if (driver.licenseExpiryDate != null)
                        Text(
                          'Exp: ${Formatters.displayDate(driver.licenseExpiryDate)}',
                          style: const TextStyle(
                            color: AppTheme.mutedInk,
                            fontSize: 11,
                          ),
                        ),
                    ],
                  ),
                ),
                DataCell(
                  Text(
                    driver.phone,
                    style: const TextStyle(
                      color: AppTheme.mutedInk,
                      fontSize: 13,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
                DataCell(
                  assigned != null
                      ? CodePillBadge(
                          label: '${assigned.vehicleNumber} • ${assigned.brand}',
                          onTap: onOpenVehicle != null
                              ? () => onOpenVehicle!(assigned.id)
                              : null,
                          fontSize: 11.5,
                        )
                      : const Text(
                          'Unassigned',
                          style: TextStyle(
                            color: AppTheme.subtleInk,
                            fontSize: 12,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                ),
                DataCell(DriverStatusBadge(status: driver.status)),
                DataCell(
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: 'View driver',
                        icon: const Icon(
                          Icons.visibility_outlined,
                          size: 18,
                          color: AppTheme.ink,
                        ),
                        onPressed: () => onView(driver),
                        visualDensity: VisualDensity.compact,
                      ),
                      IconButton(
                        tooltip: 'Edit driver',
                        icon: const Icon(
                          Icons.edit_outlined,
                          size: 18,
                          color: AppTheme.starkBlue,
                        ),
                        onPressed: () => onEdit(driver),
                        visualDensity: VisualDensity.compact,
                      ),
                      IconButton(
                        tooltip: 'Delete driver',
                        icon: const Icon(
                          Icons.delete_outline_rounded,
                          size: 18,
                          color: AppTheme.statusDisconnectedText,
                        ),
                        onPressed: () => onDelete(driver),
                        visualDensity: VisualDensity.compact,
                      ),
                    ],
                  ),
                ),
              ],
            );
          }).toList(),
        ),
      ),
    );
  }
}

class _DriverMobileCards extends StatelessWidget {
  const _DriverMobileCards({
    required this.drivers,
    required this.onView,
    required this.onEdit,
    required this.onDelete,
    this.onOpenVehicle,
  });

  final List<Driver> drivers;
  final ValueChanged<Driver> onView;
  final ValueChanged<Driver> onEdit;
  final ValueChanged<Driver> onDelete;
  final ValueChanged<String>? onOpenVehicle;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: drivers.map((driver) {
        final assigned = driver.assignedVehicle;
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: InteractiveHoverCard(
            padding: const EdgeInsets.all(14),
            borderRadius: 12,
            onTap: () => onView(driver),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        driver.fullName,
                        style: AppTheme.displayStyle(
                          color: AppTheme.starkBlue,
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                    ),
                    DriverStatusBadge(status: driver.status),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  '${driver.licenseNumber} • ${driver.phone}',
                  style: AppTheme.monoStyle(
                    color: AppTheme.ink,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 6),
                if (assigned != null)
                  CodePillBadge(
                    label:
                        'Assigned: ${assigned.vehicleNumber} (${assigned.brand} ${assigned.model})',
                    onTap: onOpenVehicle != null
                        ? () => onOpenVehicle!(assigned.id)
                        : null,
                    fontSize: 11.5,
                  )
                else
                  const Text(
                    'Unassigned',
                    style: TextStyle(
                      color: AppTheme.subtleInk,
                      fontSize: 12,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                const SizedBox(height: 10),
                const Divider(),
                const SizedBox(height: 4),
                Align(
                  alignment: Alignment.centerRight,
                  child: Wrap(
                    alignment: WrapAlignment.end,
                    spacing: 4,
                    runSpacing: 4,
                    children: [
                      TextButton.icon(
                        onPressed: () => onView(driver),
                        icon: const Icon(Icons.visibility_outlined, size: 16),
                        label: const Text('Details'),
                      ),
                      TextButton.icon(
                        onPressed: () => onEdit(driver),
                        icon: const Icon(Icons.edit_outlined, size: 16),
                        label: const Text('Edit'),
                      ),
                      TextButton.icon(
                        onPressed: () => onDelete(driver),
                        icon: const Icon(
                          Icons.delete_outline_rounded,
                          size: 16,
                          color: AppTheme.statusDisconnectedText,
                        ),
                        label: const Text(
                          'Delete',
                          style: TextStyle(
                            color: AppTheme.statusDisconnectedText,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _EmptyDriversView extends StatelessWidget {
  const _EmptyDriversView({required this.onCreate});

  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 44, horizontal: 20),
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: AppTheme.starkBlueSoft,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppTheme.starkBlueLight),
            ),
            child: const Icon(
              Icons.badge_outlined,
              size: 28,
              color: AppTheme.starkBlue,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'No drivers registered',
            style: AppTheme.displayStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppTheme.ink,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Add a driver to start assigning vehicles.',
            style: TextStyle(color: AppTheme.mutedInk, fontSize: 13),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: onCreate,
            icon: const Icon(Icons.add, size: 16),
            label: const Text('New Driver'),
          ),
        ],
      ),
    );
  }
}

class _NoDriverMatchesView extends StatelessWidget {
  const _NoDriverMatchesView({required this.onReset});

  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 44, horizontal: 20),
      child: Column(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: AppTheme.surfaceAlt,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppTheme.border),
            ),
            child: const Icon(
              Icons.search_off_rounded,
              size: 26,
              color: AppTheme.subtleInk,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'No drivers found',
            style: AppTheme.displayStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppTheme.ink,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Try adjusting your search or filter criteria.',
            style: TextStyle(color: AppTheme.mutedInk, fontSize: 12.5),
          ),
          const SizedBox(height: 14),
          OutlinedButton(onPressed: onReset, child: const Text('Reset filters')),
        ],
      ),
    );
  }
}
