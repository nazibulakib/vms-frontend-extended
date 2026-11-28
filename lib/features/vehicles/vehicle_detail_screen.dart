import 'dart:async';

import 'package:flutter/material.dart';
import 'package:vms_frontend/core/theme/app_theme.dart';
import 'package:vms_frontend/core/utils/formatters.dart';
import 'package:vms_frontend/features/drivers/data/driver_repository.dart';
import 'package:vms_frontend/features/vehicles/data/vehicle_repository.dart';
import 'package:vms_frontend/features/vehicles/maintenance_record.dart';
import 'package:vms_frontend/features/vehicles/vehicle.dart';
import 'package:vms_frontend/features/vehicles/vehicle_document.dart';
import 'package:vms_frontend/features/vehicles/widgets/assign_driver_dialog.dart';
import 'package:vms_frontend/features/vehicles/widgets/vehicle_documents_section.dart';
import 'package:vms_frontend/features/vehicles/widgets/vehicle_maintenance_section.dart';
import 'package:vms_frontend/shared/widgets/confirm_dialog.dart';
import 'package:vms_frontend/shared/widgets/error_view.dart';
import 'package:vms_frontend/shared/widgets/loading_indicator.dart';
import 'package:vms_frontend/shared/widgets/modern_motion.dart';
import 'package:vms_frontend/shared/widgets/stark_shell_scaffold.dart';
import 'package:vms_frontend/shared/widgets/status_badge.dart';

class VehicleDetailScreen extends StatefulWidget {
  const VehicleDetailScreen({
    super.key,
    required this.vehicleId,
    required this.vehicleRepository,
    required this.driverRepository,
    required this.onEditVehicle,
    required this.onDeleteVehicle,
    this.onOpenDriver,
    this.onChanged,
    this.onNavigateTab,
  });

  final String vehicleId;
  final VehicleRepository vehicleRepository;
  final DriverRepository driverRepository;
  final Future<Vehicle?> Function(Vehicle vehicle) onEditVehicle;
  final Future<bool> Function(Vehicle vehicle) onDeleteVehicle;
  final ValueChanged<String>? onOpenDriver;
  final VoidCallback? onChanged;
  final ValueChanged<int>? onNavigateTab;

  @override
  State<VehicleDetailScreen> createState() => _VehicleDetailScreenState();
}

class _VehicleDetailScreenState extends State<VehicleDetailScreen> {
  Vehicle? _vehicle;
  VehicleDocumentList? _documents;
  MaintenanceHistory? _maintenance;
  bool _isLoading = true;
  bool _isMutating = false;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    unawaited(_loadAll());
  }

  Future<void> _loadAll() async {
    setState(() {
      _isLoading = true;
      _loadError = null;
    });
    try {
      final results = await Future.wait<dynamic>([
        widget.vehicleRepository.getVehicle(widget.vehicleId),
        widget.vehicleRepository.listDocuments(widget.vehicleId),
        widget.vehicleRepository.getMaintenanceHistory(widget.vehicleId),
      ]);
      if (!mounted) return;
      setState(() {
        _vehicle = results[0] as Vehicle;
        _documents = results[1] as VehicleDocumentList;
        _maintenance = results[2] as MaintenanceHistory;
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

  Future<void> _changeStatus(VehicleStatus newStatus) async {
    final vehicle = _vehicle;
    if (vehicle == null || vehicle.statusEnum == newStatus) return;
    setState(() => _isMutating = true);
    try {
      final updated = await widget.vehicleRepository.updateVehicleStatus(
        vehicle.id,
        newStatus,
      );
      if (!mounted) return;
      setState(() {
        _vehicle = updated;
        _isMutating = false;
      });
      widget.onChanged?.call();
      _showSnack('Status updated to ${newStatus.label}.');
    } catch (error) {
      if (!mounted) return;
      setState(() => _isMutating = false);
      _showSnack(error.toString());
    }
  }

  Future<void> _assignDriverDialog() async {
    final vehicle = _vehicle;
    if (vehicle == null) return;
    final result = await showAssignDriverDialog(
      context,
      driverRepository: widget.driverRepository,
      vehicleNumber: vehicle.vehicleNumber,
      currentDriver: vehicle.driver,
    );
    if (result == null || !mounted) return;
    if (result is UnassignDriverResult) {
      await _unassignDriver();
      return;
    }
    final selectedDriverId = (result as AssignDriverSelection).driverId;

    setState(() => _isMutating = true);
    try {
      final updated = await widget.vehicleRepository.assignDriver(
        vehicle.id,
        selectedDriverId,
      );
      if (!mounted) return;
      setState(() {
        _vehicle = updated;
        _isMutating = false;
      });
      widget.onChanged?.call();
      _showSnack('Driver assigned to ${vehicle.vehicleNumber}.');
    } catch (error) {
      if (!mounted) return;
      setState(() => _isMutating = false);
      _showSnack(error.toString());
    }
  }

  Future<void> _unassignDriver() async {
    final vehicle = _vehicle;
    if (vehicle?.driver == null) return;
    final confirmed = await showConfirmDialog(
      context,
      title: 'Unassign driver?',
      message:
          'Remove ${vehicle!.driver!.fullName} from vehicle ${vehicle.vehicleNumber}?',
      confirmLabel: 'Unassign driver',
      destructive: false,
    );
    if (!confirmed || !mounted) return;

    setState(() => _isMutating = true);
    try {
      final updated = await widget.vehicleRepository.unassignDriver(vehicle.id);
      if (!mounted) return;
      setState(() {
        _vehicle = updated;
        _isMutating = false;
      });
      widget.onChanged?.call();
      _showSnack('Driver unassigned.');
    } catch (error) {
      if (!mounted) return;
      setState(() => _isMutating = false);
      _showSnack(error.toString());
    }
  }

  Future<void> _openDocumentDialog([VehicleDocument? existing]) async {
    final vehicle = _vehicle;
    if (vehicle == null) return;
    final saved = await showExistingDocumentDialog(
      context,
      vehicleId: vehicle.id,
      vehicleRepository: widget.vehicleRepository,
      existingDocument: existing,
    );
    if (saved == true && mounted) {
      await _loadAll();
      widget.onChanged?.call();
      _showSnack(existing == null ? 'Document uploaded.' : 'Document updated.');
    }
  }

  Future<void> _viewOrDownloadDocument(
    VehicleDocument doc, {
    required bool forceDownload,
  }) async {
    setState(() => _isMutating = true);
    try {
      await viewOrDownloadVehicleDocument(
        context,
        vehicleRepository: widget.vehicleRepository,
        vehicleId: widget.vehicleId,
        document: doc,
        forceDownload: forceDownload,
      );
      if (!mounted) return;
      setState(() => _isMutating = false);
    } catch (error) {
      if (!mounted) return;
      setState(() => _isMutating = false);
      _showSnack(error.toString());
    }
  }

  Future<void> _deleteDocument(VehicleDocument doc) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete document?',
      message:
          'Permanently delete ${doc.originalFilename} (${doc.documentType.label})?',
      confirmLabel: 'Delete document',
    );
    if (!confirmed || !mounted) return;

    setState(() => _isMutating = true);
    try {
      await widget.vehicleRepository.deleteDocument(widget.vehicleId, doc.id);
      if (!mounted) return;
      await _loadAll();
      widget.onChanged?.call();
      _showSnack('Document deleted.');
    } catch (error) {
      if (!mounted) return;
      setState(() => _isMutating = false);
      _showSnack(error.toString());
    }
  }

  Future<void> _openMaintenanceDialog([MaintenanceRecord? existing]) async {
    final vehicle = _vehicle;
    if (vehicle == null) return;
    final saved = await showMaintenanceRecordDialog(
      context,
      vehicleId: vehicle.id,
      vehicleRepository: widget.vehicleRepository,
      existing: existing,
    );
    if (saved == true && mounted) {
      await _loadAll();
      widget.onChanged?.call();
      _showSnack(
        existing == null
            ? 'Maintenance record logged.'
            : 'Maintenance record updated.',
      );
    }
  }

  Future<void> _deleteMaintenanceRecord(MaintenanceRecord record) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete maintenance record?',
      message:
          'Remove ${record.maintenanceType} (${Formatters.displayDate(record.serviceDate)}) from service history?',
      confirmLabel: 'Delete record',
    );
    if (!confirmed || !mounted) return;

    setState(() => _isMutating = true);
    try {
      await widget.vehicleRepository.deleteMaintenanceRecord(
        widget.vehicleId,
        record.id,
      );
      if (!mounted) return;
      await _loadAll();
      widget.onChanged?.call();
      _showSnack('Maintenance record deleted.');
    } catch (error) {
      if (!mounted) return;
      setState(() => _isMutating = false);
      _showSnack(error.toString());
    }
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final padding = width < 600 ? 16.0 : 28.0;

    Widget content;
    if (_isLoading) {
      content = const LoadingIndicator(message: 'Loading vehicle details…');
    } else if (_loadError != null || _vehicle == null) {
      content = ErrorView(
        title: 'Could not load vehicle details',
        message: _loadError ?? 'Vehicle not found.',
        onRetry: _loadAll,
      );
    } else {
      final vehicle = _vehicle!;
      final docs = _documents!;
      final maint = _maintenance!;

      content = Stack(
        children: [
          ListView(
            padding: EdgeInsets.all(padding),
            children: [
              AnimatedEntrance(delayMs: 0, child: _buildHeader(vehicle)),
              const SizedBox(height: 18),
              AnimatedEntrance(
                delayMs: 50,
                child: width >= 960
                    ? Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(flex: 5, child: _buildOverviewCard(vehicle)),
                          const SizedBox(width: 20),
                          Expanded(flex: 4, child: _buildDriverCard(vehicle)),
                        ],
                      )
                    : Column(
                        children: [
                          _buildOverviewCard(vehicle),
                          const SizedBox(height: 16),
                          _buildDriverCard(vehicle),
                        ],
                      ),
              ),
              const SizedBox(height: 20),
              AnimatedEntrance(
                delayMs: 100,
                child: VehicleDocumentsCard(
                  docList: docs,
                  isBusy: _isMutating,
                  onUpload: () => unawaited(_openDocumentDialog()),
                  onView: (doc) => unawaited(
                    _viewOrDownloadDocument(doc, forceDownload: false),
                  ),
                  onDownload: (doc) => unawaited(
                    _viewOrDownloadDocument(doc, forceDownload: true),
                  ),
                  onEdit: (doc) => unawaited(_openDocumentDialog(doc)),
                  onDelete: (doc) => unawaited(_deleteDocument(doc)),
                ),
              ),
              const SizedBox(height: 20),
              AnimatedEntrance(
                delayMs: 150,
                child: VehicleMaintenanceCard(
                  history: maint,
                  isBusy: _isMutating,
                  onAdd: () => unawaited(_openMaintenanceDialog()),
                  onEdit: (rec) => unawaited(_openMaintenanceDialog(rec)),
                  onDelete: (rec) => unawaited(_deleteMaintenanceRecord(rec)),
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
      selectedTabIndex: 1,
      headerTitle: _vehicle != null
          ? 'Vehicles / ${_vehicle!.vehicleNumber}'
          : 'Vehicle Details',
      body: content,
      backLabel: 'Back to vehicles',
      onBack: () => Navigator.of(context).pop(),
      onTabSelected: (index) {
        Navigator.of(context).pop();
        widget.onNavigateTab?.call(index);
      },
    );
  }

  Widget _buildHeader(Vehicle vehicle) {
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              tooltip: 'Back',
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
                      vehicle.vehicleNumber,
                      style: AppTheme.monoStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.ink,
                      ),
                    ),
                    const SizedBox(width: 10),
                    VehicleStatusBadge(status: vehicle.status),
                    const SizedBox(width: 8),
                    VehicleExpiryBadge(
                      expiryStatus: vehicle.expiryEnum,
                      expiredCount: vehicle.expiredDocumentsCount,
                      expiringSoonCount: vehicle.expiringSoonDocumentsCount,
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  '${vehicle.brand} ${vehicle.model} • ${vehicle.type} • ${vehicle.company}',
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
          runSpacing: 8,
          children: [
            OutlinedButton.icon(
              onPressed: () async {
                await widget.onEditVehicle(vehicle);
                if (mounted) {
                  await _loadAll();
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
                final deleted = await widget.onDeleteVehicle(vehicle);
                if (deleted && mounted) {
                  Navigator.of(context).pop();
                }
              },
              icon: const Icon(Icons.delete_outline_rounded, size: 16),
              label: const Text('Delete'),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildOverviewCard(Vehicle vehicle) {
    return Container(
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
            title: 'Vehicle Overview & Status',
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 24,
            runSpacing: 12,
            children: [
              _InfoTile(label: 'Company', value: vehicle.company),
              _InfoTile(label: 'Type', value: vehicle.type),
              _InfoTile(label: 'Brand', value: vehicle.brand),
              _InfoTile(label: 'Model', value: vehicle.model),
            ],
          ),
          const SizedBox(height: 18),
          const Divider(),
          const SizedBox(height: 14),
          const Text(
            'Operational Status',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppTheme.mutedInk,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: VehicleStatus.values.map((status) {
              final selected = vehicle.statusEnum == status;
              return ChoiceChip(
                label: Text(status.label),
                selected: selected,
                selectedColor: AppTheme.starkBlueLight,
                labelStyle: TextStyle(
                  color: selected ? AppTheme.starkBlueDark : AppTheme.mutedInk,
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                ),
                onSelected: _isMutating ? null : (_) => _changeStatus(status),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildDriverCard(Vehicle vehicle) {
    final driver = vehicle.driver;
    return Container(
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
          SectionCardHeader(
            icon: Icons.badge_outlined,
            title: 'Assigned Driver',
            trailing: driver != null
                ? TextButton(
                    onPressed: _isMutating ? null : _assignDriverDialog,
                    child: const Text('Change'),
                  )
                : null,
          ),
          const SizedBox(height: 12),
          if (driver == null) ...[
            const Text(
              'No driver is currently assigned to this vehicle.',
              style: TextStyle(color: AppTheme.mutedInk, fontSize: 13),
            ),
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: _isMutating ? null : _assignDriverDialog,
              icon: const Icon(Icons.person_add_outlined, size: 16),
              label: const Text('Assign Driver'),
            ),
          ] else ...[
            Row(
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: AppTheme.starkBlueLight,
                  child: Text(
                    driver.fullName.isNotEmpty
                        ? driver.fullName[0].toUpperCase()
                        : 'D',
                    style: const TextStyle(
                      color: AppTheme.starkBlue,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        driver.fullName,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.ink,
                        ),
                      ),
                      Text(
                        '${driver.licenseNumber} • ${driver.phone}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppTheme.mutedInk,
                        ),
                      ),
                    ],
                  ),
                ),
                DriverStatusBadge(status: driver.status),
              ],
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (widget.onOpenDriver != null)
                  OutlinedButton.icon(
                    onPressed: () => widget.onOpenDriver!(driver.id),
                    icon: const Icon(Icons.open_in_new_rounded, size: 15),
                    label: const Text('Driver Profile'),
                  ),
                OutlinedButton.icon(
                  onPressed: _isMutating ? null : _unassignDriver,
                  icon: const Icon(Icons.link_off_rounded, size: 15),
                  label: const Text('Unassign'),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  const _InfoTile({required this.label, required this.value});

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
