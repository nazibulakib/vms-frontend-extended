import 'dart:async';

import 'package:flutter/material.dart';
import 'package:vms_frontend/core/theme/app_theme.dart';
import 'package:vms_frontend/features/vehicles/vehicle.dart';
import 'package:vms_frontend/shared/widgets/error_view.dart';
import 'package:vms_frontend/shared/widgets/loading_indicator.dart';
import 'package:vms_frontend/shared/widgets/modern_motion.dart';
import 'package:vms_frontend/shared/widgets/pagination_bar.dart';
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
    ('brand', 'Brand'),
    ('model', 'Model'),
    ('company', 'Company'),
    ('status', 'Status'),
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

  bool get _hasActiveFilters =>
      widget.query.search.trim().isNotEmpty ||
      widget.query.status != null ||
      widget.query.expiryStatus != null;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final isDesktop = width >= 900;
        final padding = width < 600 ? 16.0 : 28.0;
        final items = widget.result?.items ?? const <Vehicle>[];
        final totalElements = widget.result?.totalElements ?? 0;

        return ListView(
          padding: EdgeInsets.all(padding),
          children: [
            AnimatedEntrance(
              delayMs: 0,
              child: ResponsivePageHeader(
                title: 'Vehicle List',
                subtitle:
                    'Manage vehicles, compliance status, drivers, and service records.',
                actions: [
                  FilledButton.icon(
                    onPressed: widget.onCreate,
                    icon: const Icon(Icons.add, size: 17),
                    label: const Text('New Vehicle'),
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
                            width: width < 600 ? width - 64 : 260,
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
                                hintText:
                                    'Search number, brand, model, driver...',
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
                            width: width < 600 ? (width - 76) / 2 : 165,
                            child: DropdownButtonFormField<VehicleStatus?>(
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
                                const DropdownMenuItem<VehicleStatus?>(
                                  value: null,
                                  child: Text('All Statuses'),
                                ),
                                ...VehicleStatus.values.map(
                                  (s) => DropdownMenuItem<VehicleStatus?>(
                                    value: s,
                                    child: Text(s.label),
                                  ),
                                ),
                              ],
                              onChanged: (val) {
                                widget.onQueryChanged(
                                  widget.query.copyWith(
                                    status: val,
                                    clearStatus: val == null,
                                    page: 0,
                                  ),
                                );
                              },
                            ),
                          ),
                          SizedBox(
                            width: width < 600 ? (width - 76) / 2 : 175,
                            child:
                                DropdownButtonFormField<VehicleExpiryStatus?>(
                              initialValue: widget.query.expiryStatus,
                              isExpanded: true,
                              decoration: const InputDecoration(
                                labelText: 'Documents',
                                contentPadding: EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 10,
                                ),
                              ),
                              items: [
                                const DropdownMenuItem<VehicleExpiryStatus?>(
                                  value: null,
                                  child: Text('All Compliance'),
                                ),
                                ...VehicleExpiryStatus.values.map(
                                  (e) => DropdownMenuItem<VehicleExpiryStatus?>(
                                    value: e,
                                    child: Text(e.label),
                                  ),
                                ),
                              ],
                              onChanged: (val) {
                                widget.onQueryChanged(
                                  widget.query.copyWith(
                                    expiryStatus: val,
                                    clearExpiryStatus: val == null,
                                    page: 0,
                                  ),
                                );
                              },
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
                                ? 'Ascending (click for descending)'
                                : 'Descending (click for ascending)',
                            onPressed: () {
                              final nextDir = widget.query.sortDir == 'asc'
                                  ? 'desc'
                                  : 'asc';
                              widget.onQueryChanged(
                                widget.query.copyWith(
                                  sortDir: nextDir,
                                  page: 0,
                                ),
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
                        child: LoadingIndicator(message: 'Loading vehicles…'),
                      )
                    else if (widget.errorMessage != null &&
                        widget.result == null)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 24),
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
                        _DesktopTableView(
                          vehicles: items,
                          onView: widget.onView,
                          onEdit: widget.onEdit,
                          onDelete: widget.onDelete,
                          onAssignDriver: widget.onAssignDriver,
                          onManageMaintenance: widget.onManageMaintenance,
                        )
                      else
                        Padding(
                          padding: const EdgeInsets.all(12),
                          child: _MobileCardListView(
                            vehicles: items,
                            onView: widget.onView,
                            onEdit: widget.onEdit,
                            onDelete: widget.onDelete,
                            onAssignDriver: widget.onAssignDriver,
                            onManageMaintenance: widget.onManageMaintenance,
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
                        itemLabel: totalElements == 1 ? 'vehicle' : 'vehicles',
                        onPageChanged: (newPage) => widget.onQueryChanged(
                          widget.query.copyWith(page: newPage),
                        ),
                        onSizeChanged: (newSize) => widget.onQueryChanged(
                          widget.query.copyWith(size: newSize, page: 0),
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

class _DesktopTableView extends StatelessWidget {
  const _DesktopTableView({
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
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 880),
        child: DataTable(
          horizontalMargin: 12,
          columnSpacing: 11,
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
            DataColumn(label: Text('Vehicle Number')),
            DataColumn(label: Text('Vehicle')),
            DataColumn(label: Text('Company')),
            DataColumn(label: Text('Driver')),
            DataColumn(label: Text('Compliance')),
            DataColumn(label: Text('Status')),
            DataColumn(label: Text('Actions')),
          ],
          rows: vehicles.map((vehicle) {
            final driverCellContent = vehicle.driver != null
                ? Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            vehicle.driver!.fullName,
                            style: const TextStyle(
                              color: AppTheme.ink,
                              fontWeight: FontWeight.w600,
                              fontSize: 12.5,
                            ),
                          ),
                          Text(
                            vehicle.driver!.licenseNumber,
                            style: AppTheme.monoStyle(
                              color: AppTheme.subtleInk,
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                      if (onAssignDriver != null) ...[
                        const SizedBox(width: 6),
                        const Icon(
                          Icons.swap_horiz_rounded,
                          size: 15,
                          color: AppTheme.starkBlue,
                        ),
                      ],
                    ],
                  )
                : onAssignDriver != null
                ? const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.person_add_outlined,
                        size: 15,
                        color: AppTheme.starkBlue,
                      ),
                      SizedBox(width: 5),
                      Text(
                        'Assign driver',
                        style: TextStyle(
                          color: AppTheme.starkBlue,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  )
                : const Text(
                    'Unassigned',
                    style: TextStyle(
                      color: AppTheme.subtleInk,
                      fontSize: 12,
                      fontStyle: FontStyle.italic,
                    ),
                  );

            return DataRow(
              cells: [
                DataCell(
                  CodePillBadge(
                    label: vehicle.vehicleNumber,
                    onTap: () => onView(vehicle),
                    fontSize: 12,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 3.5,
                    ),
                  ),
                ),
                DataCell(
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        '${vehicle.brand} ${vehicle.model}',
                        style: const TextStyle(
                          color: AppTheme.ink,
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                      Text(
                        vehicle.type,
                        style: const TextStyle(
                          color: AppTheme.mutedInk,
                          fontSize: 11.5,
                        ),
                      ),
                    ],
                  ),
                ),
                DataCell(
                  Text(
                    vehicle.company,
                    style: const TextStyle(
                      color: AppTheme.mutedInk,
                      fontSize: 13,
                    ),
                  ),
                ),
                DataCell(
                  onAssignDriver != null
                      ? Tooltip(
                          message: vehicle.driver != null
                              ? 'Change or unassign driver'
                              : 'Assign driver',
                          child: InkWell(
                            borderRadius: BorderRadius.circular(8),
                            onTap: () => onAssignDriver!(vehicle),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                                vertical: 4,
                              ),
                              child: driverCellContent,
                            ),
                          ),
                        )
                      : driverCellContent,
                ),
                DataCell(
                  VehicleExpiryBadge(
                    expiryStatus: vehicle.expiryEnum,
                    expiredCount: vehicle.expiredDocumentsCount,
                    expiringSoonCount: vehicle.expiringSoonDocumentsCount,
                  ),
                ),
                DataCell(VehicleStatusBadge(status: vehicle.status)),
                DataCell(
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: 'View details',
                        icon: const Icon(
                          Icons.visibility_outlined,
                          size: 17,
                          color: AppTheme.ink,
                        ),
                        onPressed: () => onView(vehicle),
                        visualDensity: VisualDensity.compact,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(
                          minWidth: 28,
                          minHeight: 28,
                        ),
                      ),
                      if (onAssignDriver != null)
                        IconButton(
                          tooltip: vehicle.driver != null
                              ? 'Change driver'
                              : 'Assign driver',
                          icon: const Icon(
                            Icons.person_add_alt_1_outlined,
                            size: 17,
                            color: AppTheme.starkBlue,
                          ),
                          onPressed: () => onAssignDriver!(vehicle),
                          visualDensity: VisualDensity.compact,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(
                            minWidth: 28,
                            minHeight: 28,
                          ),
                        ),
                      if (onManageMaintenance != null)
                        IconButton(
                          tooltip: 'Maintenance log',
                          icon: const Icon(
                            Icons.build_outlined,
                            size: 16,
                            color: AppTheme.statusWarningText,
                          ),
                          onPressed: () => onManageMaintenance!(vehicle),
                          visualDensity: VisualDensity.compact,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(
                            minWidth: 28,
                            minHeight: 28,
                          ),
                        ),
                      IconButton(
                        tooltip: 'Edit vehicle',
                        icon: const Icon(
                          Icons.edit_outlined,
                          size: 17,
                          color: AppTheme.starkBlue,
                        ),
                        onPressed: () => onEdit(vehicle),
                        visualDensity: VisualDensity.compact,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(
                          minWidth: 28,
                          minHeight: 28,
                        ),
                      ),
                      IconButton(
                        tooltip: 'Delete vehicle',
                        icon: const Icon(
                          Icons.delete_outline_rounded,
                          size: 17,
                          color: AppTheme.statusDisconnectedText,
                        ),
                        onPressed: () => onDelete(vehicle),
                        visualDensity: VisualDensity.compact,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(
                          minWidth: 28,
                          minHeight: 28,
                        ),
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

class _MobileCardListView extends StatelessWidget {
  const _MobileCardListView({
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
    return Column(
      children: [
        for (final vehicle in vehicles)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: InteractiveHoverCard(
              padding: const EdgeInsets.all(14),
              borderRadius: 12,
              onTap: () => onView(vehicle),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: CodePillBadge(
                            label: vehicle.vehicleNumber,
                            fontSize: 12.5,
                          ),
                        ),
                      ),
                      VehicleStatusBadge(status: vehicle.status),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    '${vehicle.brand} ${vehicle.model} • ${vehicle.type}',
                    style: AppTheme.displayStyle(
                      color: AppTheme.ink,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${vehicle.company} • Driver: ${vehicle.driver?.fullName ?? 'Unassigned'}',
                    style: const TextStyle(
                      color: AppTheme.mutedInk,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 10),
                  VehicleExpiryBadge(
                    expiryStatus: vehicle.expiryEnum,
                    expiredCount: vehicle.expiredDocumentsCount,
                    expiringSoonCount: vehicle.expiringSoonDocumentsCount,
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
                          onPressed: () => onView(vehicle),
                          icon: const Icon(Icons.visibility_outlined, size: 16),
                          label: const Text('Details'),
                        ),
                        if (onAssignDriver != null)
                          TextButton.icon(
                            onPressed: () => onAssignDriver!(vehicle),
                            icon: const Icon(
                              Icons.person_add_alt_1_outlined,
                              size: 16,
                              color: AppTheme.starkBlue,
                            ),
                            label: Text(
                              vehicle.driver != null ? 'Driver' : 'Assign Driver',
                              style: const TextStyle(color: AppTheme.starkBlue),
                            ),
                          ),
                        if (onManageMaintenance != null)
                          TextButton.icon(
                            onPressed: () => onManageMaintenance!(vehicle),
                            icon: const Icon(
                              Icons.build_outlined,
                              size: 15,
                              color: AppTheme.statusWarningText,
                            ),
                            label: const Text(
                              'Service',
                              style: TextStyle(
                                color: AppTheme.statusWarningText,
                              ),
                            ),
                          ),
                        TextButton.icon(
                          onPressed: () => onEdit(vehicle),
                          icon: const Icon(
                            Icons.edit_outlined,
                            size: 16,
                            color: AppTheme.starkBlue,
                          ),
                          label: const Text(
                            'Edit',
                            style: TextStyle(color: AppTheme.starkBlue),
                          ),
                        ),
                        TextButton.icon(
                          onPressed: () => onDelete(vehicle),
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
              Icons.directions_car_outlined,
              size: 28,
              color: AppTheme.starkBlue,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'No vehicles in register',
            style: AppTheme.displayStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppTheme.ink,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Add your first vehicle to the list.',
            style: TextStyle(color: AppTheme.mutedInk, fontSize: 13),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: onCreate,
            icon: const Icon(Icons.add, size: 16),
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
            'No vehicles found',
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
