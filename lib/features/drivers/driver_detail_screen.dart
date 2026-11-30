import 'dart:async';

import 'package:flutter/material.dart';
import 'package:vms_frontend/core/theme/app_theme.dart';
import 'package:vms_frontend/core/utils/formatters.dart';
import 'package:vms_frontend/features/drivers/data/driver_repository.dart';
import 'package:vms_frontend/features/drivers/driver.dart';
import 'package:vms_frontend/features/vehicles/data/vehicle_repository.dart';
import 'package:vms_frontend/features/vehicles/vehicle.dart';
import 'package:vms_frontend/shared/widgets/confirm_dialog.dart';
import 'package:vms_frontend/shared/widgets/error_view.dart';
import 'package:vms_frontend/shared/widgets/floating_toast.dart';
import 'package:vms_frontend/shared/widgets/motion_kit.dart';
import 'package:vms_frontend/shared/widgets/skeleton_loaders.dart';
import 'package:vms_frontend/shared/widgets/stark_shell_scaffold.dart';
import 'package:vms_frontend/shared/widgets/status_badge.dart';

/// Slide-over right-side driver inspector drawer sharing driver detail actions.
class DriverDetailInspector extends StatelessWidget {
  const DriverDetailInspector({
    super.key,
    required this.driverId,
    required this.driverRepository,
    required this.vehicleRepository,
    required this.onEditDriver,
    required this.onDeleteDriver,
    this.onOpenVehicle,
    this.onChanged,
  });

  final String driverId;
  final DriverRepository driverRepository;
  final VehicleRepository vehicleRepository;
  final Future<Driver?> Function(Driver driver) onEditDriver;
  final Future<bool> Function(Driver driver) onDeleteDriver;
  final ValueChanged<String>? onOpenVehicle;
  final VoidCallback? onChanged;

  @override
  Widget build(BuildContext context) {
    return _DriverDetailBody(
      driverId: driverId,
      driverRepository: driverRepository,
      vehicleRepository: vehicleRepository,
      onEditDriver: onEditDriver,
      onDeleteDriver: onDeleteDriver,
      onOpenVehicle: onOpenVehicle,
      onChanged: onChanged,
      inDrawer: true,
    );
  }
}

class DriverDetailScreen extends StatelessWidget {
  const DriverDetailScreen({
    super.key,
    required this.driverId,
    required this.driverRepository,
    required this.vehicleRepository,
    required this.onEditDriver,
    required this.onDeleteDriver,
    this.onOpenVehicle,
    this.onChanged,
    this.onNavigateTab,
  });

  final String driverId;
  final DriverRepository driverRepository;
  final VehicleRepository vehicleRepository;
  final Future<Driver?> Function(Driver driver) onEditDriver;
  final Future<bool> Function(Driver driver) onDeleteDriver;
  final ValueChanged<String>? onOpenVehicle;
  final VoidCallback? onChanged;
  final ValueChanged<int>? onNavigateTab;

  @override
  Widget build(BuildContext context) {
    return StarkShellScaffold(
      selectedTabIndex: 2,
      headerTitle: 'Drivers / Profile',
      backLabel: 'Back to drivers',
      onBack: () => Navigator.of(context).pop(),
      onTabSelected: (index) {
        Navigator.of(context).pop();
        onNavigateTab?.call(index);
      },
      body: _DriverDetailBody(
        driverId: driverId,
        driverRepository: driverRepository,
        vehicleRepository: vehicleRepository,
        onEditDriver: onEditDriver,
        onDeleteDriver: onDeleteDriver,
        onOpenVehicle: onOpenVehicle,
        onChanged: onChanged,
        inDrawer: false,
      ),
    );
  }
}

class _DriverDetailBody extends StatefulWidget {
  const _DriverDetailBody({
    required this.driverId,
    required this.driverRepository,
    required this.vehicleRepository,
    required this.onEditDriver,
    required this.onDeleteDriver,
    this.onOpenVehicle,
    this.onChanged,
    required this.inDrawer,
  });

  final String driverId;
  final DriverRepository driverRepository;
  final VehicleRepository vehicleRepository;
  final Future<Driver?> Function(Driver driver) onEditDriver;
  final Future<bool> Function(Driver driver) onDeleteDriver;
  final ValueChanged<String>? onOpenVehicle;
  final VoidCallback? onChanged;
  final bool inDrawer;

  @override
  State<_DriverDetailBody> createState() => _DriverDetailBodyState();
}

class _DriverDetailBodyState extends State<_DriverDetailBody> {
  Driver? _driver;
  bool _isLoading = true;
  bool _isMutating = false;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    unawaited(_loadDriver());
  }

  Future<void> _loadDriver({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _isLoading = true;
        _loadError = null;
      });
    }
    try {
      final driver = await widget.driverRepository.getDriver(widget.driverId);
      if (!mounted) return;
      setState(() {
        _driver = driver;
        _isLoading = false;
        _isMutating = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loadError = error.toString();
        _isLoading = false;
        _isMutating = false;
      });
    }
  }

  Future<void> _assignToVehicle() async {
    final driver = _driver;
    if (driver == null) return;
    final vehicleId = await showDialog<String>(
      context: context,
      builder: (_) =>
          _SelectVehicleDialog(vehicleRepository: widget.vehicleRepository),
    );
    if (vehicleId == null || !mounted) return;

    setState(() => _isMutating = true);
    try {
      await widget.vehicleRepository.assignDriver(vehicleId, driver.id);
      if (!mounted) return;
      await _loadDriver(silent: true);
      widget.onChanged?.call();
      if (mounted) FloatingToast.success(context, 'Driver assigned to vehicle.');
    } catch (error) {
      if (!mounted) return;
      setState(() => _isMutating = false);
      FloatingToast.error(context, error.toString());
    }
  }

  Future<void> _unassignVehicle() async {
    final assigned = _driver?.assignedVehicle;
    if (assigned == null) return;
    final confirmed = await showConfirmDialog(
      context,
      title: 'Unassign vehicle?',
      message:
          'Remove ${_driver!.fullName} from vehicle ${assigned.vehicleNumber}?',
      confirmLabel: 'Unassign',
      destructive: false,
    );
    if (!confirmed || !mounted) return;

    setState(() => _isMutating = true);
    try {
      await widget.vehicleRepository.unassignDriver(assigned.id);
      if (!mounted) return;
      await _loadDriver(silent: true);
      widget.onChanged?.call();
      if (mounted) FloatingToast.info(context, 'Vehicle unassigned.');
    } catch (error) {
      if (!mounted) return;
      setState(() => _isMutating = false);
      FloatingToast.error(context, error.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.stark;
    final width = MediaQuery.sizeOf(context).width;
    final padding = widget.inDrawer ? 20.0 : (width < 600 ? 16.0 : 28.0);

    if (_isLoading) {
      return const DetailInspectorSkeleton();
    }

    if (_loadError != null || _driver == null) {
      return ErrorView(
        title: 'Could not load driver',
        message: _loadError ?? 'Driver not found.',
        onRetry: _loadDriver,
      );
    }

    final driver = _driver!;
    final assigned = driver.assignedVehicle;

    final bodyContent = Stack(
      children: [
        ListView(
          padding: EdgeInsets.all(padding),
          children: [
            if (!widget.inDrawer) ...[
              StaggeredEntrance(
                delayMs: 0,
                child: ResponsivePageHeader(
                  title: driver.fullName,
                  subtitle: 'License: ${driver.licenseNumber} • ${driver.phone}',
                  onBack: () => Navigator.of(context).pop(),
                  backTooltip: 'Back to drivers',
                  badges: [DriverStatusBadge(status: driver.status)],
                  actions: _buildActions(context, driver),
                ),
              ),
              const SizedBox(height: 20),
            ],
            StaggeredEntrance(
              delayMs: 50,
              child: StarkSurfaceCard(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SectionCardHeader(
                      icon: Icons.badge_outlined,
                      title: 'Driver Details',
                      subtitle: 'Identity, contact, and licensing records',
                    ),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        _DetailItem(
                          label: 'FULL NAME',
                          value: driver.fullName,
                        ),
                        _DetailItem(
                          label: 'PHONE',
                          value: driver.phone,
                          tabular: true,
                        ),
                        _DetailItem(
                          label: 'LICENSE NUMBER',
                          value: driver.licenseNumber,
                          monospace: true,
                        ),
                        _DetailItem(
                          label: 'LICENSE EXPIRY',
                          value: Formatters.displayDate(
                            driver.licenseExpiryDate,
                          ),
                          tabular: true,
                        ),
                      ],
                    ),
                    if (driver.notes != null && driver.notes!.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      Divider(color: p.borderSubtle, height: 1),
                      const SizedBox(height: 12),
                      Text(
                        'NOTES',
                        style: StarkTokens.sectionEyebrowStyle(p.subtleInk),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        driver.notes!,
                        style: TextStyle(
                          color: p.ink,
                          fontSize: 13,
                          height: 1.45,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            StaggeredEntrance(
              delayMs: 100,
              child: StarkSurfaceCard(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SectionCardHeader(
                      icon: Icons.directions_car_outlined,
                      title: 'Vehicle Assignment',
                      subtitle: 'Active assigned fleet asset',
                    ),
                    const SizedBox(height: 14),
                    if (assigned == null) ...[
                      Text(
                        'This driver is currently unassigned.',
                        style: TextStyle(color: p.mutedInk, fontSize: 13),
                      ),
                      const SizedBox(height: 14),
                      if (driver.statusEnum == DriverStatus.active)
                        FilledButton.icon(
                          onPressed: _isMutating ? null : _assignToVehicle,
                          icon: const Icon(
                            Icons.directions_car_outlined,
                            size: 16,
                          ),
                          label: const Text('Assign to Vehicle'),
                        )
                      else
                        Text(
                          'Set driver status to Active to allow vehicle assignment.',
                          style: TextStyle(color: p.warning, fontSize: 12),
                        ),
                    ] else ...[
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: p.surfaceNested,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: p.borderSubtle),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  CodePillBadge(
                                    label: assigned.vehicleNumber,
                                    fontSize: 13,
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    '${assigned.brand} ${assigned.model}',
                                    style: TextStyle(
                                      color: p.mutedInk,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            VehicleStatusBadge(status: assigned.status),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          if (widget.onOpenVehicle != null)
                            OutlinedButton.icon(
                              onPressed: () {
                                if (widget.inDrawer) {
                                  Navigator.of(context).pop();
                                }
                                widget.onOpenVehicle!(assigned.id);
                              },
                              icon: const Icon(
                                Icons.open_in_new_rounded,
                                size: 15,
                              ),
                              label: const Text('View Vehicle'),
                            ),
                          OutlinedButton.icon(
                            onPressed: _isMutating ? null : _unassignVehicle,
                            icon: const Icon(Icons.link_off_rounded, size: 15),
                            label: const Text('Unassign'),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
        if (_isMutating)
          const Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: LinearProgressIndicator(minHeight: 3),
          ),
      ],
    );

    if (!widget.inDrawer) return bodyContent;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(20, 16, 16, 16),
          color: p.surfaceNested,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    'DRIVER INSPECTOR',
                    style: StarkTokens.sectionEyebrowStyle(p.subtleInk),
                  ),
                  const Spacer(),
                  IconButton(
                    tooltip: 'Close inspector',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: Icon(Icons.close_rounded, size: 18, color: p.mutedInk),
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                driver.fullName,
                style: StarkTokens.displayStyle(
                  color: p.ink,
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                '${driver.licenseNumber} • ${driver.phone}',
                style: TextStyle(
                  color: p.mutedInk,
                  fontSize: 12.5,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  DriverStatusBadge(status: driver.status),
                  ..._buildActions(context, driver),
                ],
              ),
            ],
          ),
        ),
        Divider(color: p.border, height: 1),
        Expanded(child: bodyContent),
      ],
    );
  }

  List<Widget> _buildActions(BuildContext context, Driver driver) {
    final p = context.stark;
    return [
      OutlinedButton.icon(
        onPressed: () async {
          final updated = await widget.onEditDriver(driver);
          if (updated != null && mounted) {
            await _loadDriver(silent: true);
          }
        },
        icon: const Icon(Icons.edit_outlined, size: 16),
        label: const Text('Edit'),
      ),
      OutlinedButton.icon(
        style: OutlinedButton.styleFrom(
          foregroundColor: p.danger,
          side: BorderSide(color: p.dangerBorder),
        ),
        onPressed: () async {
          final navigator = Navigator.of(context);
          final deleted = await widget.onDeleteDriver(driver);
          if (deleted && mounted) {
            navigator.pop();
          }
        },
        icon: const Icon(Icons.delete_outline_rounded, size: 16),
        label: const Text('Delete'),
      ),
    ];
  }
}

class _DetailItem extends StatelessWidget {
  const _DetailItem({
    required this.label,
    required this.value,
    this.monospace = false,
    this.tabular = false,
  });

  final String label;
  final String value;
  final bool monospace;
  final bool tabular;

  @override
  Widget build(BuildContext context) {
    final p = context.stark;
    return Container(
      constraints: const BoxConstraints(minWidth: 140),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: p.surfaceNested,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: p.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: StarkTokens.sectionEyebrowStyle(p.subtleInk)),
          const SizedBox(height: 4),
          Text(
            value,
            style: monospace || tabular
                ? StarkTokens.monoStyle(
                    color: p.ink,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    letterSpacing: monospace ? 0.2 : 0,
                  )
                : StarkTokens.displayStyle(
                    color: p.ink,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                  ),
          ),
        ],
      ),
    );
  }
}

class _SelectVehicleDialog extends StatefulWidget {
  const _SelectVehicleDialog({required this.vehicleRepository});

  final VehicleRepository vehicleRepository;

  @override
  State<_SelectVehicleDialog> createState() => _SelectVehicleDialogState();
}

class _SelectVehicleDialogState extends State<_SelectVehicleDialog> {
  List<Vehicle>? _vehicles;
  String? _selectedId;
  String? _error;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    try {
      final page = await widget.vehicleRepository.listVehicles(
        const VehicleQuery(size: 100, assigned: false),
      );
      if (!mounted) return;
      setState(() {
        _vehicles = page.items;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.stark;
    return AlertDialog(
      title: const Text('Select Unassigned Vehicle'),
      content: SizedBox(
        width: 420,
        child: _isLoading
            ? const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SkeletonBox(height: 44, radius: 10),
                    SizedBox(height: 10),
                    SkeletonBox(height: 44, radius: 10),
                    SizedBox(height: 10),
                    SkeletonBox(height: 44, radius: 10),
                  ],
                ),
              )
            : _error != null
            ? Text(_error!, style: TextStyle(color: p.danger, fontSize: 13))
            : _vehicles == null || _vehicles!.isEmpty
            ? Text(
                'No unassigned vehicles available.',
                style: TextStyle(color: p.mutedInk, fontSize: 13),
              )
            : ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 300),
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: _vehicles!.length,
                  itemBuilder: (context, index) {
                    final v = _vehicles![index];
                    final selected = _selectedId == v.id;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: ListTile(
                        dense: true,
                        selected: selected,
                        selectedTileColor: p.primarySoft,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                          side: BorderSide(
                            color: selected ? p.primary : p.borderSubtle,
                          ),
                        ),
                        title: Text(
                          v.vehicleNumber,
                          style: StarkTokens.monoStyle(
                            color: selected ? p.primary : p.ink,
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                        subtitle: Text(
                          '${v.brand} ${v.model} • ${v.statusEnum.label}',
                          style: TextStyle(color: p.mutedInk, fontSize: 11.5),
                        ),
                        onTap: () => setState(() => _selectedId = v.id),
                      ),
                    );
                  },
                ),
              ),
      ),
      actions: [
        OutlinedButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _selectedId == null
              ? null
              : () => Navigator.pop(context, _selectedId),
          child: const Text('Assign'),
        ),
      ],
    );
  }
}
