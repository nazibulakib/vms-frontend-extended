import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:vms_frontend/core/theme/app_theme.dart';
import 'package:vms_frontend/features/vehicles/vehicle.dart';
import 'package:vms_frontend/shared/widgets/error_view.dart';
import 'package:vms_frontend/shared/widgets/motion_kit.dart';
import 'package:vms_frontend/shared/widgets/pagination_bar.dart';
import 'package:vms_frontend/shared/widgets/skeleton_loaders.dart';
import 'package:vms_frontend/shared/widgets/status_badge.dart';

class VehicleListScreen extends StatefulWidget {
  const VehicleListScreen({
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
    this.onAssignDriver,
    this.onManageMaintenance,
  });

  final PagedResult<Vehicle>? result;
  final VehicleQuery query;
  final bool isLoading;
  final String? errorMessage;
  final ValueChanged<VehicleQuery> onQueryChanged;
  final Future<void> Function() onRefresh;
  final VoidCallback onCreate;
  final ValueChanged<Vehicle> onView;
  final ValueChanged<Vehicle> onEdit;
  final ValueChanged<Vehicle> onDelete;
  final ValueChanged<Vehicle>? onAssignDriver;
  final ValueChanged<Vehicle>? onManageMaintenance;

  @override
  State<VehicleListScreen> createState() => _VehicleListScreenState();
}

class _VehicleListScreenState extends State<VehicleListScreen> {
  late final TextEditingController _searchController;
  Timer? _debounce;
  bool _isRefreshing = false;

  static const _sortOptions = <(String, String)>[
    ('vehicleNumber', 'Vehicle Number'),
    ('company', 'Company'),
    ('brand', 'Brand'),
    ('status', 'Status'),
    ('updatedAt', 'Recently Updated'),
  ];

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(text: widget.query.search);
  }

  @override
  void didUpdateWidget(covariant VehicleListScreen oldWidget) {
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
    setState(() {}); // Updates clear icon visibility smoothly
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
      VehicleQuery(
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
      widget.query.expiryStatus != null ||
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
        final items = widget.result?.items ?? const <Vehicle>[];
        final totalElements = widget.result?.totalElements ?? 0;

        // Visible status counts for quick pill chips
        int activeCount = 0;
        int maintCount = 0;
        int inactiveCount = 0;
        for (final v in items) {
          switch (v.statusEnum) {
            case VehicleStatus.active:
              activeCount++;
            case VehicleStatus.maintenance:
              maintCount++;
            case VehicleStatus.inactive:
              inactiveCount++;
          }
        }

        return ListView(
          padding: EdgeInsets.all(padding),
          children: [
            StaggeredEntrance(
              delayMs: 0,
              child: ResponsivePageHeader(
                title: 'Vehicle List',
                subtitle:
                    'Search fleet units, track document compliance, and manage service workflows.',
                actions: [
                  FilledButton.icon(
                    onPressed: widget.onCreate,
                    icon: const Icon(Icons.add_rounded, size: 17),
                    label: const Text('New Vehicle'),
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
                    // Unified Command & Filter Bar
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
                                width: isCompact ? width - 64 : 260,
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
                                    hintText:
                                        'Search vehicle number, brand, driver…',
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
                                width: isCompact ? (width - 76) / 2 : 168,
                                child:
                                    DropdownButtonFormField<
                                      VehicleExpiryStatus?
                                    >(
                                      initialValue: widget.query.expiryStatus,
                                      isExpanded: true,
                                      decoration: const InputDecoration(
                                        labelText: 'Compliance',
                                        contentPadding: EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 11,
                                        ),
                                      ),
                                      items: [
                                        const DropdownMenuItem<
                                          VehicleExpiryStatus?
                                        >(value: null, child: Text('All Docs')),
                                        ...VehicleExpiryStatus.values.map(
                                          (e) => DropdownMenuItem<
                                            VehicleExpiryStatus?
                                          >(value: e, child: Text(e.label)),
                                        ),
                                      ],
                                      onChanged: (val) => widget.onQueryChanged(
                                        widget.query.copyWith(
                                          expiryStatus: val,
                                          clearExpiryStatus: val == null,
                                          page: 0,
                                        ),
                                      ),
                                    ),
                              ),
                              SizedBox(
                                width: isCompact ? (width - 76) / 2 : 172,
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
                              _SortDirectionButton(
                                isAsc: widget.query.sortDir == 'asc',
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
                              ),
                              IconButton.outlined(
                                tooltip: 'Refresh vehicles',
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
                          // Status Quick Filter Pill Strip with Counts
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: [
                                _FilterChipPill(
                                  label: 'All Statuses',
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
                                _FilterChipPill(
                                  label: 'Active',
                                  count: widget.query.status == null
                                      ? activeCount
                                      : null,
                                  accentColor: p.success,
                                  selected:
                                      widget.query.status ==
                                      VehicleStatus.active,
                                  onTap: () => widget.onQueryChanged(
                                    widget.query.copyWith(
                                      status: VehicleStatus.active,
                                      page: 0,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                _FilterChipPill(
                                  label: 'Maintenance',
                                  count: widget.query.status == null
                                      ? maintCount
                                      : null,
                                  accentColor: p.warning,
                                  selected:
                                      widget.query.status ==
                                      VehicleStatus.maintenance,
                                  onTap: () => widget.onQueryChanged(
                                    widget.query.copyWith(
                                      status: VehicleStatus.maintenance,
                                      page: 0,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                _FilterChipPill(
                                  label: 'Inactive',
                                  count: widget.query.status == null
                                      ? inactiveCount
                                      : null,
                                  accentColor: p.neutral,
                                  selected:
                                      widget.query.status ==
                                      VehicleStatus.inactive,
                                  onTap: () => widget.onQueryChanged(
                                    widget.query.copyWith(
                                      status: VehicleStatus.inactive,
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
                          title: 'Could not load vehicles',
                          message: widget.errorMessage!,
                          onRetry: widget.onRefresh,
                        ),
                      )
                    else if (items.isEmpty && !_hasActiveFilters)
                      _EmptyView(onCreate: widget.onCreate)
                    else if (items.isEmpty)
                      _NoMatchesView(onReset: _resetFilters)
                    else ...[
                      if (widget.isLoading)
                        const LinearProgressIndicator(minHeight: 2),
                      if (isDesktop)
                        _VehicleDesktopTable(
                          vehicles: items,
                          minTableWidth: math.max(1080, width - (padding * 2)),
                          sortBy: widget.query.sortBy,
                          sortDir: widget.query.sortDir,
                          onSortColumn: _toggleSortColumn,
                          onView: widget.onView,
                          onEdit: widget.onEdit,
                          onDelete: widget.onDelete,
                          onAssignDriver: widget.onAssignDriver,
                          onManageMaintenance: widget.onManageMaintenance,
                        )
                      else
                        Padding(
                          padding: const EdgeInsets.all(14),
                          child: _VehicleMobileCards(
                            vehicles: items,
                            onView: widget.onView,
                            onEdit: widget.onEdit,
                            onDelete: widget.onDelete,
                            onAssignDriver: widget.onAssignDriver,
                            onManageMaintenance: widget.onManageMaintenance,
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
                        itemLabel: totalElements == 1 ? 'vehicle' : 'vehicles',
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

class _FilterChipPill extends StatelessWidget {
  const _FilterChipPill({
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

class _SortDirectionButton extends StatelessWidget {
  const _SortDirectionButton({required this.isAsc, required this.onPressed});

  final bool isAsc;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final p = context.stark;
    return IconButton.outlined(
      tooltip: isAsc ? 'Sort Ascending' : 'Sort Descending',
      onPressed: onPressed,
      icon: AnimatedRotation(
        turns: isAsc ? 0.0 : 0.5,
        duration: StarkTokens.microDuration,
        curve: StarkTokens.easeOut,
        child: Icon(Icons.arrow_upward_rounded, size: 18, color: p.ink),
      ),
    );
  }
}

class _VehicleDesktopTable extends StatelessWidget {
  const _VehicleDesktopTable({
    required this.vehicles,
    required this.minTableWidth,
    required this.sortBy,
    required this.sortDir,
    required this.onSortColumn,
    required this.onView,
    required this.onEdit,
    required this.onDelete,
    this.onAssignDriver,
    this.onManageMaintenance,
  });

  final List<Vehicle> vehicles;
  final double minTableWidth;
  final String sortBy;
  final String sortDir;
  final ValueChanged<String> onSortColumn;
  final ValueChanged<Vehicle> onView;
  final ValueChanged<Vehicle> onEdit;
  final ValueChanged<Vehicle> onDelete;
  final ValueChanged<Vehicle>? onAssignDriver;
  final ValueChanged<Vehicle>? onManageMaintenance;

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
            // Uppercase sticky-style column header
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
                    child: _SortableHeaderCell(
                      label: 'VEHICLE',
                      active: sortBy == 'vehicleNumber',
                      isAsc: sortDir == 'asc',
                      onTap: () => onSortColumn('vehicleNumber'),
                    ),
                  ),
                  Expanded(
                    flex: 18,
                    child: _SortableHeaderCell(
                      label: 'MODEL & TYPE',
                      active: sortBy == 'brand',
                      isAsc: sortDir == 'asc',
                      onTap: () => onSortColumn('brand'),
                    ),
                  ),
                  Expanded(
                    flex: 18,
                    child: Text(
                      'DRIVER',
                      style: StarkTokens.sectionEyebrowStyle(p.mutedInk),
                    ),
                  ),
                  Expanded(
                    flex: 15,
                    child: _SortableHeaderCell(
                      label: 'STATUS',
                      active: sortBy == 'status',
                      isAsc: sortDir == 'asc',
                      onTap: () => onSortColumn('status'),
                    ),
                  ),
                  Expanded(
                    flex: 15,
                    child: Text(
                      'COMPLIANCE',
                      style: StarkTokens.sectionEyebrowStyle(p.mutedInk),
                    ),
                  ),
                  Expanded(
                    flex: 16,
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
            for (var i = 0; i < vehicles.length; i++)
              _VehicleTableRow(
                vehicle: vehicles[i],
                showBottomDivider: i < vehicles.length - 1,
                onView: () => onView(vehicles[i]),
                onEdit: () => onEdit(vehicles[i]),
                onDelete: () => onDelete(vehicles[i]),
                onAssignDriver: onAssignDriver != null
                    ? () => onAssignDriver!(vehicles[i])
                    : null,
                onManageMaintenance: onManageMaintenance != null
                    ? () => onManageMaintenance!(vehicles[i])
                    : null,
              ),
          ],
        ),
      ),
    );
  }
}

class _SortableHeaderCell extends StatelessWidget {
  const _SortableHeaderCell({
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

class _VehicleTableRow extends StatefulWidget {
  const _VehicleTableRow({
    required this.vehicle,
    required this.showBottomDivider,
    required this.onView,
    required this.onEdit,
    required this.onDelete,
    this.onAssignDriver,
    this.onManageMaintenance,
  });

  final Vehicle vehicle;
  final bool showBottomDivider;
  final VoidCallback onView;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback? onAssignDriver;
  final VoidCallback? onManageMaintenance;

  @override
  State<_VehicleTableRow> createState() => _VehicleTableRowState();
}

class _VehicleTableRowState extends State<_VehicleTableRow> {
  final ValueNotifier<bool> _hovered = ValueNotifier(false);

  @override
  void dispose() {
    _hovered.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.stark;
    final vehicle = widget.vehicle;
    final driver = vehicle.driver;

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
                height: 60,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                decoration: BoxDecoration(
                  border: widget.showBottomDivider
                      ? Border(bottom: BorderSide(color: p.borderSubtle))
                      : null,
                ),
                child: Row(
                  children: [
                    // Vehicle Number + Company
                    Expanded(
                      flex: 20,
                      child: Padding(
                        padding: const EdgeInsets.only(right: 12),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            CodePillBadge(
                              label: vehicle.vehicleNumber,
                              onTap: widget.onView,
                              fontSize: 12,
                            ),
                            const SizedBox(height: 3),
                            Text(
                              vehicle.company,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(color: p.mutedInk, fontSize: 11.5),
                            ),
                          ],
                        ),
                      ),
                    ),
                    // Model & Type
                    Expanded(
                      flex: 18,
                      child: Padding(
                        padding: const EdgeInsets.only(right: 12),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${vehicle.brand} ${vehicle.model}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: p.ink,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              vehicle.type,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(color: p.subtleInk, fontSize: 11.5),
                            ),
                          ],
                        ),
                      ),
                    ),
                    // Assigned Driver
                    Expanded(
                      flex: 18,
                      child: Padding(
                        padding: const EdgeInsets.only(right: 12),
                        child: driver != null
                            ? InkWell(
                                onTap: widget.onAssignDriver ?? widget.onView,
                                borderRadius: BorderRadius.circular(8),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 4,
                                  ),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        driver.fullName,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: p.ink,
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        driver.licenseNumber,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: StarkTokens.monoStyle(
                                          color: p.subtleInk,
                                          fontSize: 11,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              )
                            : widget.onAssignDriver != null
                            ? Align(
                                alignment: Alignment.centerLeft,
                                child: TextButton.icon(
                                  onPressed: widget.onAssignDriver,
                                  icon: Icon(
                                    Icons.person_add_alt_1_outlined,
                                    size: 14,
                                    color: p.primary,
                                  ),
                                  label: const Text('Assign driver'),
                                  style: TextButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    visualDensity: VisualDensity.compact,
                                  ),
                                ),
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
                    // Status
                    Expanded(
                      flex: 15,
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: VehicleStatusBadge(status: vehicle.status),
                      ),
                    ),
                    // Compliance
                    Expanded(
                      flex: 15,
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: VehicleExpiryBadge(
                          expiryStatus: vehicle.expiryStatus,
                          expiredCount: vehicle.expiredDocumentsCount,
                          expiringSoonCount: vehicle.expiringSoonDocumentsCount,
                        ),
                      ),
                    ),
                    // Actions with subtle hover emphasis
                    Expanded(
                      flex: 16,
                      child: AnimatedOpacity(
                        opacity: hovered ? 1.0 : 0.78,
                        duration: StarkTokens.microDuration,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (widget.onManageMaintenance != null)
                              IconButton(
                                tooltip: 'Maintenance log',
                                icon: Icon(
                                  Icons.build_outlined,
                                  size: 17,
                                  color: p.warning,
                                ),
                                onPressed: widget.onManageMaintenance,
                                visualDensity: VisualDensity.compact,
                              ),
                            IconButton(
                              tooltip: 'View vehicle',
                              icon: Icon(
                                Icons.visibility_outlined,
                                size: 17,
                                color: p.ink,
                              ),
                              onPressed: widget.onView,
                              visualDensity: VisualDensity.compact,
                            ),
                            IconButton(
                              tooltip: 'Edit vehicle',
                              icon: Icon(
                                Icons.edit_outlined,
                                size: 17,
                                color: p.primary,
                              ),
                              onPressed: widget.onEdit,
                              visualDensity: VisualDensity.compact,
                            ),
                            IconButton(
                              tooltip: 'Delete vehicle',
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

class _VehicleMobileCards extends StatelessWidget {
  const _VehicleMobileCards({
    required this.vehicles,
    required this.onView,
    required this.onEdit,
    required this.onDelete,
    this.onAssignDriver,
    this.onManageMaintenance,
  });

  final List<Vehicle> vehicles;
  final ValueChanged<Vehicle> onView;
  final ValueChanged<Vehicle> onEdit;
  final ValueChanged<Vehicle> onDelete;
  final ValueChanged<Vehicle>? onAssignDriver;
  final ValueChanged<Vehicle>? onManageMaintenance;

  @override
  Widget build(BuildContext context) {
    final p = context.stark;
    return Column(
      children: [
        for (final vehicle in vehicles)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: InteractiveSurface(
              padding: const EdgeInsets.all(16),
              borderRadius: StarkTokens.radiusNested,
              backgroundColor: p.surfaceNested,
              elevated: false,
              onTap: () => onView(vehicle),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            CodePillBadge(
                              label: vehicle.vehicleNumber,
                              fontSize: 13,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              '${vehicle.company} • ${vehicle.brand} ${vehicle.model}',
                              style: TextStyle(
                                color: p.mutedInk,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      VehicleStatusBadge(status: vehicle.status),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      VehicleExpiryBadge(
                        expiryStatus: vehicle.expiryStatus,
                        expiredCount: vehicle.expiredDocumentsCount,
                        expiringSoonCount: vehicle.expiringSoonDocumentsCount,
                      ),
                      if (vehicle.driver != null)
                        StatusPill(
                          label: vehicle.driver!.fullName,
                          backgroundColor: p.primarySoft,
                          textColor: p.primary,
                          borderColor: p.primaryBorder,
                          icon: Icons.badge_outlined,
                        )
                      else if (onAssignDriver != null)
                        TextButton.icon(
                          onPressed: () => onAssignDriver!(vehicle),
                          icon: Icon(
                            Icons.person_add_alt_1_outlined,
                            size: 14,
                            color: p.primary,
                          ),
                          label: const Text('Assign driver'),
                          style: TextButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                          ),
                        ),
                    ],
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
                          onPressed: () => onView(vehicle),
                          icon: Icon(
                            Icons.visibility_outlined,
                            size: 16,
                            color: p.ink,
                          ),
                          label: Text('View', style: TextStyle(color: p.ink)),
                        ),
                        if (onManageMaintenance != null)
                          TextButton.icon(
                            onPressed: () => onManageMaintenance!(vehicle),
                            icon: Icon(
                              Icons.build_outlined,
                              size: 15,
                              color: p.warning,
                            ),
                            label: Text(
                              'Service',
                              style: TextStyle(color: p.warning),
                            ),
                          ),
                        TextButton.icon(
                          onPressed: () => onEdit(vehicle),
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
                          onPressed: () => onDelete(vehicle),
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
          ),
      ],
    );
  }
}

class _EmptyView extends StatelessWidget {
  const _EmptyView({required this.onCreate});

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
            child: Icon(
              Icons.directions_car_outlined,
              size: 28,
              color: p.primary,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'No vehicles in register',
            style: StarkTokens.displayStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: p.ink,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Register your first vehicle to begin tracking documents and maintenance.',
            textAlign: TextAlign.center,
            style: TextStyle(color: p.mutedInk, fontSize: 13),
          ),
          const SizedBox(height: 18),
          FilledButton.icon(
            onPressed: onCreate,
            icon: const Icon(Icons.add_rounded, size: 17),
            label: const Text('New Vehicle'),
          ),
        ],
      ),
    );
  }
}

class _NoMatchesView extends StatelessWidget {
  const _NoMatchesView({required this.onReset});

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
            'No matching vehicles found',
            style: StarkTokens.displayStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: p.ink,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Try clearing active filters or broadening your search term.',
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
