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
import 'package:vms_frontend/shared/widgets/loading_indicator.dart';
import 'package:vms_frontend/shared/widgets/modern_motion.dart';
import 'package:vms_frontend/shared/widgets/stark_shell_scaffold.dart';
import 'package:vms_frontend/shared/widgets/status_badge.dart';

class DriverDetailScreen extends StatefulWidget {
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
  State<DriverDetailScreen> createState() => _DriverDetailScreenState();
}

class _DriverDetailScreenState extends State<DriverDetailScreen> {
  Driver? _driver;
  bool _isLoading = true;
  bool _isMutating = false;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    unawaited(_loadDriver());
  }

  Future<void> _loadDriver() async {
    setState(() {
      _isLoading = true;
      _loadError = null;
    });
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
    final messenger = ScaffoldMessenger.of(context);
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
      await _loadDriver();
      widget.onChanged?.call();
      messenger.showSnackBar(
        const SnackBar(content: Text('Driver assigned to vehicle.')),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() => _isMutating = false);
      messenger.showSnackBar(
        SnackBar(content: Text(error.toString())),
      );
    }
  }

  Future<void> _unassignVehicle() async {
    final assigned = _driver?.assignedVehicle;
    if (assigned == null) return;
    final messenger = ScaffoldMessenger.of(context);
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
      await _loadDriver();
      widget.onChanged?.call();
      messenger.showSnackBar(
        const SnackBar(content: Text('Vehicle unassigned.')),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() => _isMutating = false);
      messenger.showSnackBar(
        SnackBar(content: Text(error.toString())),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final padding = width < 600 ? 16.0 : 28.0;

    Widget content;
    if (_isLoading) {
      content = const LoadingIndicator(message: 'Loading driver profile…');
    } else if (_loadError != null || _driver == null) {
      content = ErrorView(
        title: 'Could not load driver',
        message: _loadError ?? 'Driver not found.',
        onRetry: _loadDriver,
      );
    } else {
      final driver = _driver!;
      final assigned = driver.assignedVehicle;

      content = Stack(
        children: [
          ListView(
            padding: EdgeInsets.all(padding),
            children: [
              AnimatedEntrance(
                delayMs: 0,
                child: Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: 'Back to drivers',
                          icon: const Icon(Icons.arrow_back_rounded, size: 20),
                          onPressed: () => Navigator.of(context).pop(),
                        ),
                        const SizedBox(width: 4),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(
                                  driver.fullName,
                                  style: AppTheme.displayStyle(
                                    fontSize: 24,
                                    fontWeight: FontWeight.w800,
                                    color: AppTheme.ink,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                DriverStatusBadge(status: driver.status),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'License: ${driver.licenseNumber} • ${driver.phone}',
                              style: const TextStyle(
                                color: AppTheme.mutedInk,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    Wrap(
                      spacing: 8,
                      children: [
                        OutlinedButton.icon(
                          onPressed: () async {
                            final updated = await widget.onEditDriver(driver);
                            if (updated != null && mounted) {
                              await _loadDriver();
                            }
                          },
                          icon: const Icon(Icons.edit_outlined, size: 16),
                          label: const Text('Edit'),
                        ),
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppTheme.statusDisconnectedText,
                            side: const BorderSide(
                              color: AppTheme.statusDisconnectedBorder,
                            ),
                          ),
                          onPressed: () async {
                            final navigator = Navigator.of(context);
                            final deleted = await widget.onDeleteDriver(driver);
                            if (deleted && mounted) {
                              navigator.pop();
                            }
                          },
                          icon: const Icon(
                            Icons.delete_outline_rounded,
                            size: 16,
                          ),
                          label: const Text('Delete'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              AnimatedEntrance(
                delayMs: 50,
                child: Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(AppTheme.cardRadius),
                    border: Border.all(color: AppTheme.border),
                    boxShadow: AppTheme.cardShadow,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SectionCardHeader(
                        icon: Icons.badge_outlined,
                        title: 'Driver Details',
                      ),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 28,
                      runSpacing: 14,
                      children: [
                        _DetailItem(label: 'Full Name', value: driver.fullName),
                        _DetailItem(label: 'Phone', value: driver.phone),
                        _DetailItem(
                          label: 'License Number',
                          value: driver.licenseNumber,
                        ),
                        _DetailItem(
                          label: 'License Expiry',
                          value: Formatters.displayDate(
                            driver.licenseExpiryDate,
                          ),
                        ),
                      ],
                    ),
                    if (driver.notes != null && driver.notes!.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      const Divider(),
                      const SizedBox(height: 10),
                      const Text(
                        'Notes',
                        style: TextStyle(
                          color: AppTheme.subtleInk,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        driver.notes!,
                        style: const TextStyle(
                          color: AppTheme.ink,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ],
                ),
                ),
              ),
              const SizedBox(height: 20),
              AnimatedEntrance(
                delayMs: 100,
                child: Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(AppTheme.cardRadius),
                    border: Border.all(color: AppTheme.border),
                    boxShadow: AppTheme.cardShadow,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SectionCardHeader(
                        icon: Icons.directions_car_outlined,
                        title: 'Vehicle Assignment',
                      ),
                    const SizedBox(height: 12),
                    if (assigned == null) ...[
                      const Text(
                        'This driver is currently unassigned.',
                        style: TextStyle(
                          color: AppTheme.mutedInk,
                          fontSize: 13,
                        ),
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
                        const Text(
                          'Set driver status to Active to allow vehicle assignment.',
                          style: TextStyle(
                            color: AppTheme.statusWarningText,
                            fontSize: 12,
                          ),
                        ),
                    ] else ...[
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  assigned.vehicleNumber,
                                  style: AppTheme.monoStyle(
                                    color: AppTheme.ink,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  '${assigned.brand} ${assigned.model}',
                                  style: const TextStyle(
                                    color: AppTheme.mutedInk,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          VehicleStatusBadge(status: assigned.status),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          if (widget.onOpenVehicle != null)
                            OutlinedButton.icon(
                              onPressed: () =>
                                  widget.onOpenVehicle!(assigned.id),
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
    }

    return StarkShellScaffold(
      selectedTabIndex: 2,
      headerTitle: _driver != null
          ? 'Drivers / ${_driver!.fullName}'
          : 'Driver Profile',
      body: content,
      backLabel: 'Back to drivers',
      onBack: () => Navigator.of(context).pop(),
      onTabSelected: (index) {
        Navigator.of(context).pop();
        widget.onNavigateTab?.call(index);
      },
    );
  }
}

class _DetailItem extends StatelessWidget {
  const _DetailItem({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: AppTheme.subtleInk,
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: const TextStyle(
            color: AppTheme.ink,
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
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
    return AlertDialog(
      title: const Text('Select Unassigned Vehicle'),
      content: SizedBox(
        width: 420,
        child: _isLoading
            ? const SizedBox(
                height: 120,
                child: LoadingIndicator(message: 'Loading vehicles…'),
              )
            : _error != null
            ? Text(
                _error!,
                style: const TextStyle(
                  color: AppTheme.statusDisconnectedText,
                  fontSize: 13,
                ),
              )
            : _vehicles == null || _vehicles!.isEmpty
            ? const Text(
                'No unassigned vehicles available.',
                style: TextStyle(color: AppTheme.mutedInk, fontSize: 13),
              )
            : ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 300),
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: _vehicles!.length,
                  itemBuilder: (context, index) {
                    final v = _vehicles![index];
                    final selected = _selectedId == v.id;
                    return ListTile(
                      dense: true,
                      selected: selected,
                      selectedTileColor: AppTheme.starkBlueLight,
                      title: Text(
                        v.vehicleNumber,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                      subtitle: Text(
                        '${v.brand} ${v.model} • ${v.statusEnum.label}',
                        style: const TextStyle(fontSize: 11),
                      ),
                      onTap: () => setState(() => _selectedId = v.id),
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
