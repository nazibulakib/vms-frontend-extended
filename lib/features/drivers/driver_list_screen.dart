import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:vms_frontend/core/theme/app_theme.dart';
import 'package:vms_frontend/core/utils/formatters.dart';
import 'package:vms_frontend/features/drivers/driver.dart';
import 'package:vms_frontend/features/vehicles/vehicle.dart';
import 'package:vms_frontend/shared/widgets/error_view.dart';
import 'package:vms_frontend/shared/widgets/motion_kit.dart';
import 'package:vms_frontend/shared/widgets/pagination_bar.dart';
import 'package:vms_frontend/shared/widgets/skeleton_loaders.dart';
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
    setState(() {});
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

  void _toggleSortColumn(String sortBy) {
    final isSame = widget.query.sortBy == sortBy;
    final nextDir = isSame
        ? (widget.query.sortDir == 'asc' ? 'desc' : 'asc')
        : 'asc';
    widget.onQueryChanged(
      widget.query.copyWith(sortBy: sortBy, sortDir: nextDir, page: 0),
    );
  }

  bool get _hasActiveFilters =>
      widget.query.search.trim().isNotEmpty ||
      widget.query.status != null ||
      widget.query.assigned != null;

  @override
  Widget build(BuildContext context) {
    final p = context.stark;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final isDesktop = width >= 900;
        final isCompact = width < 600;
        final padding = isCompact ? 16.0 : 28.0;
        final items = widget.result?.items ?? const <Driver>[];
        final totalElements = widget.result?.totalElements ?? 0;

        int activeCount = 0;
        int inactiveCount = 0;
        for (final d in items) {
          switch (d.statusEnum) {
            case DriverStatus.active:
              activeCount++;
            case DriverStatus.inactive:
              inactiveCount++;
          }
        }

        return ListView(
          padding: EdgeInsets.all(padding),
          children: [
            StaggeredEntrance(
              delayMs: 0,
              child: ResponsivePageHeader(
                title: 'Drivers',
                subtitle: 'Manage licensed drivers and active vehicle assignments.',
                actions: [
                  FilledButton.icon(
                    onPressed: widget.onCreate,
                    icon: const Icon(Icons.add_rounded, size: 17),
                    label: const Text('New Driver'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            StaggeredEntrance(
              delayMs: 50,
              child: StarkSurfaceCard(
                padding: EdgeInsets.zero,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Wrap(
                            spacing: 12,
                            runSpacing: 10,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              SizedBox(
                                width: isCompact ? width - 64 : 250,
                                child: TextField(
                                  controller: _searchController,
                                  onChanged: _onSearchChanged,
                                  onSubmitted: (val) {
                                    _debounce?.cancel();
                                    widget.onQueryChanged(
                                      widget.query.copyWith(
                                        search: val,
                                        page: 0,
                                      ),
                                    );
                                  },
                                  decoration: InputDecoration(
                                    hintText: 'Search name, license, phone…',
                                    prefixIcon: Icon(
                                      Icons.search_rounded,
                                      size: 18,
                                      color: p.subtleInk,
                                    ),
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 11,
                                    ),
                                    suffixIcon: AnimatedSwitcher(
                                      duration: StarkTokens.microDuration,
                                      child: _searchController.text.isNotEmpty
                                          ? IconButton(
                                              key: const ValueKey('clear'),
                                              tooltip: 'Clear search',
                                              icon: const Icon(
                                                Icons.close_rounded,
                                                size: 16,
                                              ),
                                              onPressed: () {
                                                _debounce?.cancel();
                                                _searchController.clear();
                                                setState(() {});
                                                widget.onQueryChanged(
                                                  widget.query.copyWith(
                                                    search: '',
                                                    page: 0,
                                                  ),
                                                );
                                              },
                                            )
                                          : const SizedBox.shrink(
                                              key: ValueKey('empty'),
                                            ),
                                    ),
                                  ),
                                ),
                              ),
                              SizedBox(
                                width: isCompact ? (width - 76) / 2 : 165,
                                child: DropdownButtonFormField<bool?>(
                                  initialValue: widget.query.assigned,
                                  isExpanded: true,
                                  decoration: const InputDecoration(
                                    labelText: 'Assignment',
                                    contentPadding: EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 11,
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
                                width: isCompact ? (width - 76) / 2 : 170,
                                child: DropdownButtonFormField<String>(
                                  initialValue: widget.query.sortBy,
                                  isExpanded: true,
                                  decoration: const InputDecoration(
                                    labelText: 'Sort by',
                                    contentPadding: EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 11,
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
                                    ? 'Sort Ascending'
                                    : 'Sort Descending',
                                onPressed: () {
                                  final next = widget.query.sortDir == 'asc'
                                      ? 'desc'
                                      : 'asc';
                                  widget.onQueryChanged(
                                    widget.query.copyWith(
                                      sortDir: next,
                                      page: 0,
                                    ),
                                  );
                                },
                                icon: AnimatedRotation(
                                  turns: widget.query.sortDir == 'asc'
                                      ? 0.0
                                      : 0.5,
                                  duration: StarkTokens.microDuration,
                                  curve: StarkTokens.easeOut,
                                  child: Icon(
                                    Icons.arrow_upward_rounded,
                                    size: 18,
                                    color: p.ink,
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
                                    : const Icon(
                                        Icons.refresh_rounded,
                                        size: 18,
                                      ),
                              ),
                              if (_hasActiveFilters)
                                TextButton.icon(
                                  onPressed: _resetFilters,
                                  icon: const Icon(
                                    Icons.filter_alt_off_outlined,
                                    size: 16,
                                  ),
                                  label: const Text('Clear filters'),
                                ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: [
                                _DriverFilterPill(
                                  label: 'All Drivers',
                                  count: widget.query.status == null
                                      ? totalElements
                                      : null,
                                  selected: widget.query.status == null,
                                  onTap: () => widget.onQueryChanged(
                                    widget.query.copyWith(
                                      clearStatus: true,
                                      page: 0,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                _DriverFilterPill(
                                  label: 'Active',
                                  count: widget.query.status == null
                                      ? activeCount
                                      : null,
                                  accentColor: p.success,
                                  selected:
                                      widget.query.status ==
                                      DriverStatus.active,
                                  onTap: () => widget.onQueryChanged(
                                    widget.query.copyWith(
                                      status: DriverStatus.active,
                                      page: 0,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                _DriverFilterPill(
                                  label: 'Inactive',
                                  count: widget.query.status == null
                                      ? inactiveCount
                                      : null,
                                  accentColor: p.neutral,
                                  selected:
                                      widget.query.status ==
                                      DriverStatus.inactive,
                                  onTap: () => widget.onQueryChanged(
                                    widget.query.copyWith(
                                      status: DriverStatus.inactive,
                                      page: 0,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    Divider(color: p.borderSubtle, height: 1),
                    if (widget.isLoading && widget.result == null)
                      TableSkeletonLoader(isDesktop: isDesktop)
                    else if (widget.errorMessage != null &&
                        widget.result == null)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 28),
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
                          minTableWidth: math.max(980, width - (padding * 2)),
                          sortBy: widget.query.sortBy,
                          sortDir: widget.query.sortDir,
                          onSortColumn: _toggleSortColumn,
                          onView: widget.onView,
                          onEdit: widget.onEdit,
                          onDelete: widget.onDelete,
                          onOpenVehicle: widget.onOpenVehicle,
                        )
                      else
                        Padding(
                          padding: const EdgeInsets.all(14),
                          child: _DriverMobileCards(
                            drivers: items,
                            onView: widget.onView,
                            onEdit: widget.onEdit,
                            onDelete: widget.onDelete,
                            onOpenVehicle: widget.onOpenVehicle,
                          ),
                        ),
                      Divider(color: p.borderSubtle, height: 1),
                      PaginationBar(
                        page: widget.result?.page ?? 0,
                        size: widget.result?.size ?? widget.query.size,
                        totalElements: totalElements,
                        totalPages: widget.result?.totalPages ?? 1,
                        hasPrevious: widget.result?.hasPrevious ?? false,
                        hasNext: widget.result?.hasNext ?? false,
                        itemLabel: totalElements == 1 ? 'driver' : 'drivers',
                        onPageChanged: (p) => widget.onQueryChanged(
                          widget.query.copyWith(page: p),
                        ),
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

class _DriverFilterPill extends StatelessWidget {
  const _DriverFilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
    this.count,
    this.accentColor,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final int? count;
  final Color? accentColor;

  @override
  Widget build(BuildContext context) {
    final p = context.stark;
    final fg = selected ? (accentColor ?? p.primary) : p.mutedInk;
    final bg = selected
        ? (accentColor ?? p.primary).withValues(alpha: 0.12)
        : p.surfaceNested;
    final border = selected
        ? (accentColor ?? p.primary).withValues(alpha: 0.35)
        : p.border;

    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(StarkTokens.radiusPill),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6.5),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(StarkTokens.radiusPill),
            border: Border.all(color: border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (accentColor != null) ...[
                Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: accentColor,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
              ],
              Text(
                label,
                style: TextStyle(
                  color: fg,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (count != null) ...[
                const SizedBox(width: 6),
                Text(
                  '$count',
                  style: TextStyle(
                    color: fg.withValues(alpha: 0.78),
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _DriverDesktopTable extends StatelessWidget {
  const _DriverDesktopTable({
    required this.drivers,
    required this.minTableWidth,
    required this.sortBy,
    required this.sortDir,
    required this.onSortColumn,
    required this.onView,
    required this.onEdit,
    required this.onDelete,
    this.onOpenVehicle,
  });

  final List<Driver> drivers;
  final double minTableWidth;
  final String sortBy;
  final String sortDir;
  final ValueChanged<String> onSortColumn;
  final ValueChanged<Driver> onView;
  final ValueChanged<Driver> onEdit;
  final ValueChanged<Driver> onDelete;
  final ValueChanged<String>? onOpenVehicle;

  @override
  Widget build(BuildContext context) {
    final p = context.stark;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: SizedBox(
        width: minTableWidth,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              height: 44,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              decoration: BoxDecoration(
                color: p.surfaceNested,
                border: Border(bottom: BorderSide(color: p.borderSubtle)),
              ),
              child: Row(
                children: [
                  Expanded(
                    flex: 20,
                    child: _DriverSortHeader(
                      label: 'DRIVER NAME',
                      active: sortBy == 'fullName',
                      isAsc: sortDir == 'asc',
                      onTap: () => onSortColumn('fullName'),
                    ),
                  ),
                  Expanded(
                    flex: 20,
                    child: _DriverSortHeader(
                      label: 'LICENSE NUMBER',
                      active: sortBy == 'licenseNumber',
                      isAsc: sortDir == 'asc',
                      onTap: () => onSortColumn('licenseNumber'),
                    ),
                  ),
                  Expanded(
                    flex: 16,
                    child: Text(
                      'PHONE',
                      style: StarkTokens.sectionEyebrowStyle(p.mutedInk),
                    ),
                  ),
                  Expanded(
                    flex: 22,
                    child: Text(
                      'ASSIGNED VEHICLE',
                      style: StarkTokens.sectionEyebrowStyle(p.mutedInk),
                    ),
                  ),
                  Expanded(
                    flex: 12,
                    child: _DriverSortHeader(
                      label: 'STATUS',
                      active: sortBy == 'status',
                      isAsc: sortDir == 'asc',
                      onTap: () => onSortColumn('status'),
                    ),
                  ),
                  Expanded(
                    flex: 14,
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: Text(
                        'ACTIONS',
                        style: StarkTokens.sectionEyebrowStyle(p.mutedInk),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            for (var i = 0; i < drivers.length; i++)
              _DriverTableRow(
                driver: drivers[i],
                showBottomDivider: i < drivers.length - 1,
                onView: () => onView(drivers[i]),
                onEdit: () => onEdit(drivers[i]),
                onDelete: () => onDelete(drivers[i]),
                onOpenVehicle: onOpenVehicle,
              ),
          ],
        ),
      ),
    );
  }
}

class _DriverSortHeader extends StatelessWidget {
  const _DriverSortHeader({
    required this.label,
    required this.active,
    required this.isAsc,
    required this.onTap,
  });

  final String label;
  final bool active;
  final bool isAsc;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.stark;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: StarkTokens.sectionEyebrowStyle(
                active ? p.primary : p.mutedInk,
              ),
            ),
            if (active) ...[
              const SizedBox(width: 4),
              AnimatedRotation(
                turns: isAsc ? 0.0 : 0.5,
                duration: StarkTokens.microDuration,
                child: Icon(
                  Icons.keyboard_arrow_up_rounded,
                  size: 15,
                  color: p.primary,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _DriverTableRow extends StatefulWidget {
  const _DriverTableRow({
    required this.driver,
    required this.showBottomDivider,
    required this.onView,
    required this.onEdit,
    required this.onDelete,
    this.onOpenVehicle,
  });

  final Driver driver;
  final bool showBottomDivider;
  final VoidCallback onView;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final ValueChanged<String>? onOpenVehicle;

  @override
  State<_DriverTableRow> createState() => _DriverTableRowState();
}

class _DriverTableRowState extends State<_DriverTableRow> {
  final ValueNotifier<bool> _hovered = ValueNotifier(false);

  @override
  void dispose() {
    _hovered.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.stark;
    final driver = widget.driver;
    final assigned = driver.assignedVehicle;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => _hovered.value = true,
      onExit: (_) => _hovered.value = false,
      child: ValueListenableBuilder<bool>(
        valueListenable: _hovered,
        builder: (context, hovered, _) {
          return Material(
            color: hovered ? p.hoverSurface : Colors.transparent,
            child: InkWell(
              onTap: widget.onView,
              hoverColor: Colors.transparent,
              child: Container(
                height: 58,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                decoration: BoxDecoration(
                  border: widget.showBottomDivider
                      ? Border(bottom: BorderSide(color: p.borderSubtle))
                      : null,
                ),
                child: Row(
                  children: [
                    Expanded(
                      flex: 20,
                      child: Padding(
                        padding: const EdgeInsets.only(right: 12),
                        child: Text(
                          driver.fullName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: p.primary,
                            fontWeight: FontWeight.w700,
                            fontSize: 13.5,
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      flex: 20,
                      child: Padding(
                        padding: const EdgeInsets.only(right: 12),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              driver.licenseNumber,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: StarkTokens.monoStyle(
                                color: p.ink,
                                fontWeight: FontWeight.w600,
                                fontSize: 12.5,
                              ),
                            ),
                            if (driver.licenseExpiryDate != null)
                              Text(
                                'Exp: ${Formatters.displayDate(driver.licenseExpiryDate)}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: StarkTokens.monoStyle(
                                  color: p.mutedInk,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w400,
                                  letterSpacing: 0,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                    Expanded(
                      flex: 16,
                      child: Padding(
                        padding: const EdgeInsets.only(right: 12),
                        child: Text(
                          driver.phone,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: StarkTokens.monoStyle(
                            color: p.mutedInk,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                            letterSpacing: 0,
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      flex: 22,
                      child: Padding(
                        padding: const EdgeInsets.only(right: 12),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: assigned != null
                              ? CodePillBadge(
                                  label:
                                      '${assigned.vehicleNumber} • ${assigned.brand}',
                                  onTap: widget.onOpenVehicle != null
                                      ? () => widget.onOpenVehicle!(assigned.id)
                                      : null,
                                  fontSize: 11.5,
                                )
                              : Text(
                                  'Unassigned',
                                  style: TextStyle(
                                    color: p.subtleInk,
                                    fontSize: 12,
                                    fontStyle: FontStyle.italic,
                                  ),
                                ),
                        ),
                      ),
                    ),
                    Expanded(
                      flex: 12,
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: DriverStatusBadge(status: driver.status),
                      ),
                    ),
                    Expanded(
                      flex: 14,
                      child: AnimatedOpacity(
                        opacity: hovered ? 1.0 : 0.78,
                        duration: StarkTokens.microDuration,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip: 'View driver',
                              icon: Icon(
                                Icons.visibility_outlined,
                                size: 17,
                                color: p.ink,
                              ),
                              onPressed: widget.onView,
                              visualDensity: VisualDensity.compact,
                            ),
                            IconButton(
                              tooltip: 'Edit driver',
                              icon: Icon(
                                Icons.edit_outlined,
                                size: 17,
                                color: p.primary,
                              ),
                              onPressed: widget.onEdit,
                              visualDensity: VisualDensity.compact,
                            ),
                            IconButton(
                              tooltip: 'Delete driver',
                              icon: Icon(
                                Icons.delete_outline_rounded,
                                size: 17,
                                color: p.danger,
                              ),
                              onPressed: widget.onDelete,
                              visualDensity: VisualDensity.compact,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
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
    final p = context.stark;
    return Column(
      children: drivers.map((driver) {
        final assigned = driver.assignedVehicle;
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: InteractiveSurface(
            padding: const EdgeInsets.all(16),
            borderRadius: StarkTokens.radiusNested,
            backgroundColor: p.surfaceNested,
            elevated: false,
            onTap: () => onView(driver),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        driver.fullName,
                        style: StarkTokens.displayStyle(
                          color: p.primary,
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
                  style: StarkTokens.monoStyle(
                    color: p.ink,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 8),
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
                  Text(
                    'Unassigned',
                    style: TextStyle(
                      color: p.subtleInk,
                      fontSize: 12,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                const SizedBox(height: 10),
                Divider(color: p.borderSubtle, height: 1),
                const SizedBox(height: 6),
                Align(
                  alignment: Alignment.centerRight,
                  child: Wrap(
                    alignment: WrapAlignment.end,
                    spacing: 4,
                    runSpacing: 4,
                    children: [
                      TextButton.icon(
                        onPressed: () => onView(driver),
                        icon: Icon(
                          Icons.visibility_outlined,
                          size: 16,
                          color: p.ink,
                        ),
                        label: Text('Details', style: TextStyle(color: p.ink)),
                      ),
                      TextButton.icon(
                        onPressed: () => onEdit(driver),
                        icon: Icon(
                          Icons.edit_outlined,
                          size: 16,
                          color: p.primary,
                        ),
                        label: Text(
                          'Edit',
                          style: TextStyle(color: p.primary),
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () => onDelete(driver),
                        icon: Icon(
                          Icons.delete_outline_rounded,
                          size: 16,
                          color: p.danger,
                        ),
                        label: Text(
                          'Delete',
                          style: TextStyle(color: p.danger),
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
    final p = context.stark;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 52, horizontal: 20),
      child: Column(
        children: [
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              color: p.primarySoft,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: p.primaryBorder),
            ),
            child: Icon(Icons.badge_outlined, size: 28, color: p.primary),
          ),
          const SizedBox(height: 16),
          Text(
            'No drivers registered',
            style: StarkTokens.displayStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: p.ink,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Add a licensed driver to start assigning vehicles across your fleet.',
            textAlign: TextAlign.center,
            style: TextStyle(color: p.mutedInk, fontSize: 13),
          ),
          const SizedBox(height: 18),
          FilledButton.icon(
            onPressed: onCreate,
            icon: const Icon(Icons.add_rounded, size: 17),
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
    final p = context.stark;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 52, horizontal: 20),
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: p.surfaceNested,
              borderRadius: BorderRadius.circular(15),
              border: Border.all(color: p.border),
            ),
            child: Icon(Icons.search_off_rounded, size: 26, color: p.subtleInk),
          ),
          const SizedBox(height: 14),
          Text(
            'No matching drivers found',
            style: StarkTokens.displayStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: p.ink,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Try clearing active filters or searching a different name or license.',
            textAlign: TextAlign.center,
            style: TextStyle(color: p.mutedInk, fontSize: 13),
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: onReset,
            icon: const Icon(Icons.filter_alt_off_outlined, size: 16),
            label: const Text('Reset filters'),
          ),
        ],
      ),
    );
  }
}
