import 'dart:async';

import 'package:flutter/material.dart';
import 'package:vms_frontend/core/theme/app_theme.dart';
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
import 'package:vms_frontend/shared/widgets/floating_toast.dart';
import 'package:vms_frontend/shared/widgets/motion_kit.dart';
import 'package:vms_frontend/shared/widgets/skeleton_loaders.dart';
import 'package:vms_frontend/shared/widgets/stark_shell_scaffold.dart';
import 'package:vms_frontend/shared/widgets/status_badge.dart';

/// Slide-over right-side inspector wrapper sharing full vehicle detail logic.
class VehicleDetailInspector extends StatelessWidget {
  const VehicleDetailInspector({
    super.key,
    required this.vehicleId,
    required this.vehicleRepository,
    this.driverRepository,
    required this.onEditVehicle,
    required this.onDeleteVehicle,
    this.onOpenDriver,
    this.onChanged,
  });

  final String vehicleId;
  final VehicleRepository vehicleRepository;
  final DriverRepository? driverRepository;
  final Future<Vehicle?> Function(Vehicle vehicle) onEditVehicle;
  final Future<bool> Function(Vehicle vehicle) onDeleteVehicle;
  final ValueChanged<String>? onOpenDriver;
  final VoidCallback? onChanged;

  @override
  Widget build(BuildContext context) {
    return _VehicleDetailBody(
      vehicleId: vehicleId,
      vehicleRepository: vehicleRepository,
      driverRepository: driverRepository,
      onEditVehicle: onEditVehicle,
      onDeleteVehicle: onDeleteVehicle,
      onOpenDriver: onOpenDriver,
      onChanged: onChanged,
      inDrawer: true,
    );
  }
}

class VehicleDetailScreen extends StatelessWidget {
  const VehicleDetailScreen({
    super.key,
    required this.vehicleId,
    required this.vehicleRepository,
    this.driverRepository,
    required this.onEditVehicle,
    required this.onDeleteVehicle,
    this.onOpenDriver,
    this.onChanged,
    this.onNavigateTab,
  });

  final String vehicleId;
  final VehicleRepository vehicleRepository;
  final DriverRepository? driverRepository;
  final Future<Vehicle?> Function(Vehicle vehicle) onEditVehicle;
  final Future<bool> Function(Vehicle vehicle) onDeleteVehicle;
  final ValueChanged<String>? onOpenDriver;
  final VoidCallback? onChanged;
  final ValueChanged<int>? onNavigateTab;

  @override
  Widget build(BuildContext context) {
    return StarkShellScaffold(
      selectedTabIndex: 1,
      headerTitle: 'Vehicles / Detail',
      backLabel: 'Back to vehicles',
      onBack: () => Navigator.of(context).pop(),
      onTabSelected: (index) {
        Navigator.of(context).pop();
        onNavigateTab?.call(index);
      },
      body: _VehicleDetailBody(
        vehicleId: vehicleId,
        vehicleRepository: vehicleRepository,
        driverRepository: driverRepository,
        onEditVehicle: onEditVehicle,
        onDeleteVehicle: onDeleteVehicle,
        onOpenDriver: onOpenDriver,
        onChanged: onChanged,
        inDrawer: false,
      ),
    );
  }
}

class _VehicleDetailBody extends StatefulWidget {
  const _VehicleDetailBody({
    required this.vehicleId,
    required this.vehicleRepository,
    this.driverRepository,
    required this.onEditVehicle,
    required this.onDeleteVehicle,
    this.onOpenDriver,
    this.onChanged,
    required this.inDrawer,
  });

  final String vehicleId;
  final VehicleRepository vehicleRepository;
  final DriverRepository? driverRepository;
  final Future<Vehicle?> Function(Vehicle vehicle) onEditVehicle;
  final Future<bool> Function(Vehicle vehicle) onDeleteVehicle;
  final ValueChanged<String>? onOpenDriver;
  final VoidCallback? onChanged;
  final bool inDrawer;

  @override
  State<_VehicleDetailBody> createState() => _VehicleDetailBodyState();
}

class _VehicleDetailBodyState extends State<_VehicleDetailBody> {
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

  Future<void> _loadAll({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _isLoading = true;
        _loadError = null;
      });
    }
    try {
      final results = await Future.wait([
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

  void _notifyParent() {
    widget.onChanged?.call();
  }

  Future<void> _assignDriver() async {
    final vehicle = _vehicle;
    final driverRepo = widget.driverRepository;
    if (vehicle == null || driverRepo == null) return;
    final result = await showAssignDriverDialog(
      context,
      driverRepository: driverRepo,
      vehicleNumber: vehicle.vehicleNumber,
      currentDriver: vehicle.driver,
    );
    if (result == null || !mounted) return;

    setState(() => _isMutating = true);
    try {
      if (result is UnassignDriverResult) {
        await widget.vehicleRepository.unassignDriver(vehicle.id);
        await _loadAll(silent: true);
        _notifyParent();
        if (mounted) FloatingToast.info(context, 'Driver unassigned.');
      } else if (result is AssignDriverSelection) {
        await widget.vehicleRepository.assignDriver(vehicle.id, result.driverId);
        await _loadAll(silent: true);
        _notifyParent();
        if (mounted) {
          FloatingToast.success(context, 'Driver assigned to vehicle.');
        }
      }
    } catch (error) {
      if (!mounted) return;
      setState(() => _isMutating = false);
      FloatingToast.error(context, error.toString());
    }
  }

  Future<void> _uploadDocument() async {
    final saved = await showExistingDocumentDialog(
      context,
      vehicleId: widget.vehicleId,
      vehicleRepository: widget.vehicleRepository,
    );
    if (saved != true || !mounted) return;
    await _loadAll(silent: true);
    _notifyParent();
    if (mounted) FloatingToast.success(context, 'Document uploaded.');
  }

  Future<void> _editDocument(VehicleDocument doc) async {
    final saved = await showExistingDocumentDialog(
      context,
      vehicleId: widget.vehicleId,
      vehicleRepository: widget.vehicleRepository,
      existingDocument: doc,
    );
    if (saved != true || !mounted) return;
    await _loadAll(silent: true);
    _notifyParent();
    if (mounted) FloatingToast.success(context, 'Document updated.');
  }

  Future<void> _deleteDocument(VehicleDocument doc) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete document?',
      message:
          'Permanently delete ${doc.originalFilename} (${doc.documentType.label})?',
      confirmLabel: 'Delete',
    );
    if (!confirmed || !mounted) return;

    setState(() => _isMutating = true);
    try {
      await widget.vehicleRepository.deleteDocument(widget.vehicleId, doc.id);
      await _loadAll(silent: true);
      _notifyParent();
      if (mounted) FloatingToast.info(context, 'Document deleted.');
    } catch (error) {
      if (!mounted) return;
      setState(() => _isMutating = false);
      FloatingToast.error(context, error.toString());
    }
  }

  Future<void> _addMaintenance() async {
    final saved = await showMaintenanceRecordDialog(
      context,
      vehicleId: widget.vehicleId,
      vehicleRepository: widget.vehicleRepository,
    );
    if (saved != true || !mounted) return;
    await _loadAll(silent: true);
    _notifyParent();
    if (mounted) {
      FloatingToast.success(context, 'Maintenance record created.');
    }
  }

  Future<void> _editMaintenance(MaintenanceRecord existing) async {
    final saved = await showMaintenanceRecordDialog(
      context,
      vehicleId: widget.vehicleId,
      vehicleRepository: widget.vehicleRepository,
      existing: existing,
    );
    if (saved != true || !mounted) return;
    await _loadAll(silent: true);
    _notifyParent();
    if (mounted) {
      FloatingToast.success(context, 'Maintenance record updated.');
    }
  }

  Future<void> _deleteMaintenance(MaintenanceRecord record) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete maintenance record?',
      message:
          'Remove the ${record.maintenanceType} record from ${record.vendor}?',
      confirmLabel: 'Delete',
    );
    if (!confirmed || !mounted) return;

    setState(() => _isMutating = true);
    try {
      await widget.vehicleRepository.deleteMaintenanceRecord(
        widget.vehicleId,
        record.id,
      );
      await _loadAll(silent: true);
      _notifyParent();
      if (mounted) FloatingToast.info(context, 'Maintenance record deleted.');
    } catch (error) {
      if (!mounted) return;
      setState(() => _isMutating = false);
      FloatingToast.error(context, error.toString());
    }
  }

  Future<void> _openDocument(
    VehicleDocument doc, {
    required bool download,
  }) async {
    try {
      await viewOrDownloadVehicleDocument(
        context,
        vehicleRepository: widget.vehicleRepository,
        vehicleId: widget.vehicleId,
        document: doc,
        forceDownload: download,
      );
    } catch (error) {
      if (!mounted) return;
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

    if (_loadError != null || _vehicle == null) {
      return Column(
        children: [
          if (widget.inDrawer) _buildDrawerCloseBar(context, title: 'Vehicle'),
          Expanded(
            child: ErrorView(
              title: 'Could not load vehicle details',
              message: _loadError ?? 'Vehicle not found.',
              onRetry: _loadAll,
            ),
          ),
        ],
      );
    }

    final vehicle = _vehicle!;
    final docs =
        _documents ??
        VehicleDocumentList(
          vehicleId: vehicle.id,
          expiringSoonDays: 30,
          expiredCount: vehicle.expiredDocumentsCount,
          expiringSoonCount: vehicle.expiringSoonDocumentsCount,
          validCount: 0,
          noExpiryCount: 0,
          documents: const [],
        );
    final history =
        _maintenance ??
        MaintenanceHistory(
          vehicleId: vehicle.id,
          totalRecords: 0,
          totalCost: 0,
          records: const [],
        );

    final bodyContent = Stack(
      children: [
        ListView(
          padding: EdgeInsets.all(padding),
          children: [
            if (!widget.inDrawer) ...[
              StaggeredEntrance(
                delayMs: 0,
                child: ResponsivePageHeader(
                  title: vehicle.vehicleNumber,
                  subtitle:
                      '${vehicle.company} • ${vehicle.brand} ${vehicle.model}',
                  onBack: () => Navigator.of(context).pop(),
                  backTooltip: 'Back to vehicles',
                  badges: [
                    VehicleStatusBadge(status: vehicle.status),
                    VehicleExpiryBadge(
                      expiryStatus: vehicle.expiryStatus,
                      expiredCount: docs.expiredCount,
                      expiringSoonCount: docs.expiringSoonCount,
                    ),
                  ],
                  actions: _buildActionButtons(context, vehicle),
                ),
              ),
              const SizedBox(height: 20),
            ],
            StaggeredEntrance(
              delayMs: 40,
              child: _VehicleSummaryCard(
                vehicle: vehicle,
                onAssignDriver: _isMutating || widget.driverRepository == null
                    ? null
                    : _assignDriver,
                onOpenDriver:
                    widget.onOpenDriver != null && vehicle.driver != null
                    ? () {
                        if (widget.inDrawer) {
                          Navigator.of(context).pop();
                        }
                        widget.onOpenDriver!(vehicle.driver!.id);
                      }
                    : null,
              ),
            ),
            const SizedBox(height: 18),
            StaggeredEntrance(
              delayMs: 90,
              child: VehicleDocumentsCard(
                docList: docs,
                isBusy: _isMutating,
                onUpload: _uploadDocument,
                onView: (d) => _openDocument(d, download: false),
                onDownload: (d) => _openDocument(d, download: true),
                onEdit: _editDocument,
                onDelete: _deleteDocument,
              ),
            ),
            const SizedBox(height: 18),
            StaggeredEntrance(
              delayMs: 140,
              child: VehicleMaintenanceCard(
                history: history,
                isBusy: _isMutating,
                onAdd: _addMaintenance,
                onEdit: _editMaintenance,
                onDelete: _deleteMaintenance,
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
        _DrawerInspectorHeader(
          eyebrow: 'VEHICLE INSPECTOR',
          title: vehicle.vehicleNumber,
          subtitle: '${vehicle.company} • ${vehicle.brand} ${vehicle.model}',
          badges: [
            VehicleStatusBadge(status: vehicle.status),
            VehicleExpiryBadge(
              expiryStatus: vehicle.expiryStatus,
              expiredCount: docs.expiredCount,
              expiringSoonCount: docs.expiringSoonCount,
            ),
          ],
          actions: _buildActionButtons(context, vehicle),
          onClose: () => Navigator.of(context).pop(),
        ),
        Divider(color: p.border, height: 1),
        Expanded(child: bodyContent),
      ],
    );
  }

  Widget _buildDrawerCloseBar(BuildContext context, {required String title}) {
    final p = context.stark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      decoration: BoxDecoration(
        color: p.surfaceNested,
        border: Border(bottom: BorderSide(color: p.border)),
      ),
      child: Row(
        children: [
          Text(
            title,
            style: StarkTokens.displayStyle(color: p.ink, fontSize: 16),
          ),
          const Spacer(),
          IconButton(
            tooltip: 'Close inspector',
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.close_rounded, size: 19),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildActionButtons(BuildContext context, Vehicle vehicle) {
    final p = context.stark;
    return [
      OutlinedButton.icon(
        onPressed: () async {
          final updated = await widget.onEditVehicle(vehicle);
          if (updated != null && mounted) {
            await _loadAll(silent: true);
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
          final deleted = await widget.onDeleteVehicle(vehicle);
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

class _DrawerInspectorHeader extends StatelessWidget {
  const _DrawerInspectorHeader({
    required this.eyebrow,
    required this.title,
    required this.subtitle,
    required this.badges,
    required this.actions,
    required this.onClose,
  });

  final String eyebrow;
  final String title;
  final String subtitle;
  final List<Widget> badges;
  final List<Widget> actions;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final p = context.stark;
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 16, 16),
      color: p.surfaceNested,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                eyebrow,
                style: StarkTokens.sectionEyebrowStyle(p.subtleInk),
              ),
              const Spacer(),
              IconButton(
                tooltip: 'Close inspector',
                onPressed: onClose,
                icon: Icon(Icons.close_rounded, size: 18, color: p.mutedInk),
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: StarkTokens.displayStyle(
                        color: p.ink,
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: TextStyle(color: p.mutedInk, fontSize: 12.5),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: badges,
          ),
          const SizedBox(height: 12),
          Wrap(spacing: 8, runSpacing: 8, children: actions),
        ],
      ),
    );
  }
}

class _VehicleSummaryCard extends StatelessWidget {
  const _VehicleSummaryCard({
    required this.vehicle,
    this.onAssignDriver,
    this.onOpenDriver,
  });

  final Vehicle vehicle;
  final VoidCallback? onAssignDriver;
  final VoidCallback? onOpenDriver;

  @override
  Widget build(BuildContext context) {
    final p = context.stark;
    final driver = vehicle.driver;
    return StarkSurfaceCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionCardHeader(
            icon: Icons.directions_car_outlined,
            title: 'Vehicle Specifications',
            subtitle: 'Asset registration and operator allocation',
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _SpecTile(
                label: 'PLATE NUMBER',
                value: vehicle.vehicleNumber,
                monospace: true,
              ),
              _SpecTile(label: 'COMPANY', value: vehicle.company),
              _SpecTile(label: 'TYPE', value: vehicle.type),
              _SpecTile(label: 'BRAND', value: vehicle.brand),
              _SpecTile(label: 'MODEL', value: vehicle.model),
            ],
          ),
          const SizedBox(height: 16),
          Divider(color: p.borderSubtle, height: 1),
          const SizedBox(height: 14),
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: driver != null ? p.primarySoft : p.surfaceNested,
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(
                  Icons.badge_outlined,
                  color: driver != null ? p.primary : p.subtleInk,
                  size: 17,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: InkWell(
                  onTap: onOpenDriver,
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'ASSIGNED DRIVER',
                          style: StarkTokens.sectionEyebrowStyle(p.subtleInk),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          driver == null
                              ? 'No driver assigned'
                              : '${driver.fullName} • ${driver.phone} (${driver.licenseNumber})',
                          style: TextStyle(
                            color: driver == null
                                ? p.mutedInk
                                : (onOpenDriver != null ? p.primary : p.ink),
                            fontSize: 13,
                            fontWeight: driver == null
                                ? FontWeight.w500
                                : FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              if (onAssignDriver != null)
                OutlinedButton(
                  onPressed: onAssignDriver,
                  child: Text(driver == null ? 'Assign Driver' : 'Change'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SpecTile extends StatelessWidget {
  const _SpecTile({
    required this.label,
    required this.value,
    this.monospace = false,
  });

  final String label;
  final String value;
  final bool monospace;

  @override
  Widget build(BuildContext context) {
    final p = context.stark;
    return Container(
      constraints: const BoxConstraints(minWidth: 136),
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
            style: monospace
                ? StarkTokens.monoStyle(
                    color: p.ink,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  )
                : StarkTokens.displayStyle(
                    color: p.ink,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
          ),
        ],
      ),
    );
  }
}
