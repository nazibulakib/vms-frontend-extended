import 'dart:async';

import 'package:flutter/material.dart';
import 'package:vms_frontend/core/constants/app_constants.dart';
import 'package:vms_frontend/core/theme/app_theme.dart';
import 'package:vms_frontend/core/utils/formatters.dart';
import 'package:vms_frontend/core/utils/web_file_helper.dart';
import 'package:vms_frontend/features/drivers/data/driver_repository.dart';
import 'package:vms_frontend/features/drivers/driver.dart';
import 'package:vms_frontend/features/vehicles/data/vehicle_repository.dart';
import 'package:vms_frontend/features/vehicles/maintenance_record.dart';
import 'package:vms_frontend/features/vehicles/vehicle.dart';
import 'package:vms_frontend/features/vehicles/vehicle_document.dart';
import 'package:vms_frontend/shared/widgets/confirm_dialog.dart';
import 'package:vms_frontend/shared/widgets/error_view.dart';
import 'package:vms_frontend/shared/widgets/loading_indicator.dart';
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
    final selectedDriverId = await showDialog<String>(
      context: context,
      builder: (_) => _AssignDriverDialog(
        driverRepository: widget.driverRepository,
        currentDriverId: vehicle.driver?.id,
      ),
    );
    if (selectedDriverId == null || !mounted) return;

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

  Future<void> _openUploadDocumentDialog() async {
    final vehicle = _vehicle;
    if (vehicle == null) return;
    final uploaded = await showDialog<bool>(
      context: context,
      builder: (_) => _UploadDocumentDialog(
        vehicleId: vehicle.id,
        vehicleRepository: widget.vehicleRepository,
      ),
    );
    if (uploaded == true && mounted) {
      await _loadAll();
      widget.onChanged?.call();
      _showSnack('Document uploaded.');
    }
  }

  Future<void> _viewOrDownloadDocument(
    VehicleDocument doc, {
    required bool forceDownload,
  }) async {
    setState(() => _isMutating = true);
    try {
      final file = await widget.vehicleRepository.downloadDocumentBytes(
        widget.vehicleId,
        doc.id,
        download: forceDownload,
      );
      if (!mounted) return;
      setState(() => _isMutating = false);
      if (forceDownload) {
        triggerBytesDownload(
          file.bytes,
          doc.originalFilename,
          file.contentType,
        );
      } else if (doc.isImage) {
        await showDialog<void>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: Text(doc.originalFilename),
            content: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720, maxHeight: 560),
              child: InteractiveViewer(
                child: Image.memory(file.bytes, fit: BoxFit.contain),
              ),
            ),
            actions: [
              OutlinedButton.icon(
                onPressed: () => triggerBytesDownload(
                  file.bytes,
                  doc.originalFilename,
                  file.contentType,
                ),
                icon: const Icon(Icons.download_rounded, size: 16),
                label: const Text('Download'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('Close'),
              ),
            ],
          ),
        );
      } else {
        openBytesInNewTab(file.bytes, file.contentType);
      }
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

  Future<void> _openAddMaintenanceDialog() async {
    final vehicle = _vehicle;
    if (vehicle == null) return;
    final added = await showDialog<bool>(
      context: context,
      builder: (_) => _AddMaintenanceDialog(
        vehicleId: vehicle.id,
        vehicleRepository: widget.vehicleRepository,
      ),
    );
    if (added == true && mounted) {
      await _loadAll();
      widget.onChanged?.call();
      _showSnack('Maintenance record logged.');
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
              _buildHeader(vehicle),
              const SizedBox(height: 18),
              if (width >= 960)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 5, child: _buildOverviewCard(vehicle)),
                    const SizedBox(width: 20),
                    Expanded(flex: 4, child: _buildDriverCard(vehicle)),
                  ],
                )
              else ...[
                _buildOverviewCard(vehicle),
                const SizedBox(height: 16),
                _buildDriverCard(vehicle),
              ],
              const SizedBox(height: 20),
              _buildDocumentsCard(docs),
              const SizedBox(height: 20),
              _buildMaintenanceCard(maint),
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
              tooltip: 'Back to vehicles',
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
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.ink,
                        letterSpacing: -0.3,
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
                final updated = await widget.onEditVehicle(vehicle);
                if (updated != null && mounted) {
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
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppTheme.border),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Vehicle Overview & Status',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppTheme.ink,
            ),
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
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppTheme.border),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.badge_outlined,
                size: 18,
                color: AppTheme.starkBlue,
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Assigned Driver',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.ink,
                  ),
                ),
              ),
              if (driver != null)
                TextButton(
                  onPressed: _isMutating ? null : _assignDriverDialog,
                  child: const Text('Change'),
                ),
            ],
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

  Widget _buildDocumentsCard(VehicleDocumentList docList) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppTheme.border),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 10,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.description_outlined,
                    size: 18,
                    color: AppTheme.starkBlue,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Vehicle Documents (${docList.documents.length})',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.ink,
                    ),
                  ),
                ],
              ),
              FilledButton.icon(
                onPressed: _isMutating ? null : _openUploadDocumentDialog,
                icon: const Icon(Icons.upload_file_rounded, size: 16),
                label: const Text('Upload Document'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              StatusPill(
                label: 'Expired: ${docList.expiredCount}',
                backgroundColor: docList.expiredCount > 0
                    ? AppTheme.statusDisconnectedBg
                    : AppTheme.statusDisabledBg,
                textColor: docList.expiredCount > 0
                    ? AppTheme.statusDisconnectedText
                    : AppTheme.statusDisabledText,
              ),
              StatusPill(
                label:
                    'Expiring (≤${docList.expiringSoonDays}d): ${docList.expiringSoonCount}',
                backgroundColor: docList.expiringSoonCount > 0
                    ? AppTheme.statusWarningBg
                    : AppTheme.statusDisabledBg,
                textColor: docList.expiringSoonCount > 0
                    ? AppTheme.statusWarningText
                    : AppTheme.statusDisabledText,
              ),
              StatusPill(
                label: 'Valid: ${docList.validCount}',
                backgroundColor: AppTheme.statusConnectedBg,
                textColor: AppTheme.statusConnectedText,
              ),
              StatusPill(
                label: 'No expiry: ${docList.noExpiryCount}',
                backgroundColor: AppTheme.statusDisabledBg,
                textColor: AppTheme.statusDisabledText,
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Divider(),
          if (docList.documents.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 28),
              child: Center(
                child: Text(
                  'No documents uploaded for this vehicle yet.',
                  style: TextStyle(color: AppTheme.mutedInk, fontSize: 13),
                ),
              ),
            )
          else
            Column(
              children: docList.documents.map((doc) {
                return Container(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: const BoxDecoration(
                    border: Border(
                      bottom: BorderSide(color: AppTheme.border),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: AppTheme.starkBlueLight,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(
                          doc.isPdf
                              ? Icons.picture_as_pdf_outlined
                              : Icons.image_outlined,
                          size: 18,
                          color: AppTheme.starkBlue,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: 8,
                              runSpacing: 4,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  doc.documentType.label,
                                  style: const TextStyle(
                                    color: AppTheme.ink,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13,
                                  ),
                                ),
                                DocumentExpiryBadge(
                                  status: doc.expiryStatus,
                                  daysUntilExpiry: doc.daysUntilExpiry,
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${doc.originalFilename} • ${Formatters.fileSize(doc.fileSize)} • Uploaded ${Formatters.displayDateTime(doc.uploadedAt)}',
                              style: const TextStyle(
                                color: AppTheme.mutedInk,
                                fontSize: 12,
                              ),
                            ),
                            if (doc.expiryDate != null)
                              Text(
                                'Expiry Date: ${Formatters.displayDate(doc.expiryDate)}',
                                style: const TextStyle(
                                  color: AppTheme.ink,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            if (doc.notes != null && doc.notes!.isNotEmpty)
                              Text(
                                doc.notes!,
                                style: const TextStyle(
                                  color: AppTheme.subtleInk,
                                  fontSize: 12,
                                ),
                              ),
                          ],
                        ),
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            tooltip: 'View document',
                            icon: const Icon(
                              Icons.visibility_outlined,
                              size: 18,
                              color: AppTheme.starkBlue,
                            ),
                            onPressed: _isMutating
                                ? null
                                : () => _viewOrDownloadDocument(
                                    doc,
                                    forceDownload: false,
                                  ),
                          ),
                          IconButton(
                            tooltip: 'Download document',
                            icon: const Icon(
                              Icons.download_rounded,
                              size: 18,
                              color: AppTheme.ink,
                            ),
                            onPressed: _isMutating
                                ? null
                                : () => _viewOrDownloadDocument(
                                    doc,
                                    forceDownload: true,
                                  ),
                          ),
                          IconButton(
                            tooltip: 'Delete document',
                            icon: const Icon(
                              Icons.delete_outline_rounded,
                              size: 18,
                              color: AppTheme.statusDisconnectedText,
                            ),
                            onPressed: _isMutating
                                ? null
                                : () => _deleteDocument(doc),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
        ],
      ),
    );
  }

  Widget _buildMaintenanceCard(MaintenanceHistory history) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppTheme.border),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 10,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.build_circle_outlined,
                    size: 18,
                    color: AppTheme.starkBlue,
                  ),
                  SizedBox(width: 8),
                  Text(
                    'Maintenance History',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.ink,
                    ),
                  ),
                ],
              ),
              FilledButton.icon(
                onPressed: _isMutating ? null : _openAddMaintenanceDialog,
                icon: const Icon(Icons.add, size: 16),
                label: const Text('Log Maintenance'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 24,
            runSpacing: 8,
            children: [
              _InfoTile(
                label: 'Total Services',
                value: '${history.totalRecords}',
              ),
              _InfoTile(
                label: 'Total Spend',
                value: Formatters.currency(history.totalCost),
              ),
              _InfoTile(
                label: 'Latest Service',
                value: Formatters.displayDate(history.latestServiceDate),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Divider(),
          if (history.records.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 28),
              child: Center(
                child: Text(
                  'No maintenance records logged yet.',
                  style: TextStyle(color: AppTheme.mutedInk, fontSize: 13),
                ),
              ),
            )
          else
            Column(
              children: history.records.map((rec) {
                return Container(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: const BoxDecoration(
                    border: Border(
                      bottom: BorderSide(color: AppTheme.border),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: AppTheme.statusWarningBg,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(
                          Icons.handyman_outlined,
                          size: 18,
                          color: AppTheme.statusWarningText,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    rec.maintenanceType,
                                    style: const TextStyle(
                                      color: AppTheme.ink,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                                Text(
                                  Formatters.currency(rec.cost),
                                  style: const TextStyle(
                                    color: AppTheme.ink,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '${Formatters.displayDate(rec.serviceDate)} • ${rec.vendor}',
                              style: const TextStyle(
                                color: AppTheme.mutedInk,
                                fontSize: 12,
                              ),
                            ),
                            if (rec.notes != null && rec.notes!.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 3),
                                child: Text(
                                  rec.notes!,
                                  style: const TextStyle(
                                    color: AppTheme.subtleInk,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Delete record',
                        icon: const Icon(
                          Icons.delete_outline_rounded,
                          size: 18,
                          color: AppTheme.statusDisconnectedText,
                        ),
                        onPressed: _isMutating
                            ? null
                            : () => _deleteMaintenanceRecord(rec),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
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

class _AssignDriverDialog extends StatefulWidget {
  const _AssignDriverDialog({
    required this.driverRepository,
    this.currentDriverId,
  });

  final DriverRepository driverRepository;
  final String? currentDriverId;

  @override
  State<_AssignDriverDialog> createState() => _AssignDriverDialogState();
}

class _AssignDriverDialogState extends State<_AssignDriverDialog> {
  List<Driver>? _drivers;
  String? _selectedId;
  String? _error;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    unawaited(_loadDrivers());
  }

  Future<void> _loadDrivers() async {
    try {
      final page = await widget.driverRepository.listDrivers(
        const DriverQuery(size: 100, status: DriverStatus.active),
      );
      if (!mounted) return;
      setState(() {
        _drivers = page.items;
        _selectedId = widget.currentDriverId;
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
      title: const Text('Assign Driver'),
      content: SizedBox(
        width: 440,
        child: _isLoading
            ? const SizedBox(
                height: 140,
                child: LoadingIndicator(message: 'Loading active drivers…'),
              )
            : _error != null
            ? Text(
                _error!,
                style: const TextStyle(
                  color: AppTheme.statusDisconnectedText,
                  fontSize: 13,
                ),
              )
            : _drivers == null || _drivers!.isEmpty
            ? const Text(
                'No active drivers found. Create an active driver first.',
                style: TextStyle(color: AppTheme.mutedInk, fontSize: 13),
              )
            : ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 320),
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: _drivers!.length,
                  itemBuilder: (context, index) {
                    final driver = _drivers![index];
                    final assignedOther =
                        driver.assignedVehicle != null &&
                        driver.id != widget.currentDriverId;
                    final isSelected = _selectedId == driver.id;
                    return ListTile(
                      dense: true,
                      selected: isSelected,
                      selectedTileColor: AppTheme.starkBlueLight,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(6),
                      ),
                      leading: Icon(
                        isSelected
                            ? Icons.radio_button_checked
                            : Icons.radio_button_off,
                        color: isSelected
                            ? AppTheme.starkBlue
                            : AppTheme.mutedInk,
                        size: 18,
                      ),
                      title: Text(
                        driver.fullName,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                      subtitle: Text(
                        assignedOther
                            ? '${driver.licenseNumber} • Assigned to ${driver.assignedVehicle!.vehicleNumber}'
                            : '${driver.licenseNumber} • Available',
                        style: TextStyle(
                          fontSize: 11,
                          color: assignedOther
                              ? AppTheme.statusWarningText
                              : AppTheme.mutedInk,
                        ),
                      ),
                      onTap: () => setState(() => _selectedId = driver.id),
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

class _UploadDocumentDialog extends StatefulWidget {
  const _UploadDocumentDialog({
    required this.vehicleId,
    required this.vehicleRepository,
  });

  final String vehicleId;
  final VehicleRepository vehicleRepository;

  @override
  State<_UploadDocumentDialog> createState() => _UploadDocumentDialogState();
}

class _UploadDocumentDialogState extends State<_UploadDocumentDialog> {
  DocumentType _documentType = DocumentType.registration;
  DateTime? _expiryDate;
  final _notesController = TextEditingController();
  PickedDocumentFile? _pickedFile;
  String? _error;
  bool _isUploading = false;

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    final file = await pickDocumentFile();
    if (file == null || !mounted) return;

    final ext = file.filename.contains('.')
        ? file.filename.split('.').last.toLowerCase()
        : '';
    if (!AppConstants.allowedDocumentExtensions.contains(ext)) {
      setState(() {
        _error =
            'Unsupported file type ".$ext". Allowed: PDF, PNG, JPG, JPEG, WEBP.';
        _pickedFile = null;
      });
      return;
    }
    if (file.bytes.isEmpty) {
      setState(() {
        _error = 'The selected file is empty.';
        _pickedFile = null;
      });
      return;
    }
    if (file.bytes.length > AppConstants.maxDocumentSizeBytes) {
      setState(() {
        _error = 'File exceeds the 10 MB maximum upload size.';
        _pickedFile = null;
      });
      return;
    }
    setState(() {
      _pickedFile = file;
      _error = null;
    });
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _expiryDate ?? now.add(const Duration(days: 365)),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null && mounted) {
      setState(() => _expiryDate = picked);
    }
  }

  Future<void> _submit() async {
    if (_pickedFile == null) {
      setState(() => _error = 'Choose a PDF or image file to upload.');
      return;
    }
    setState(() {
      _isUploading = true;
      _error = null;
    });
    try {
      await widget.vehicleRepository.uploadDocument(
        widget.vehicleId,
        bytes: _pickedFile!.bytes,
        filename: _pickedFile!.filename,
        contentType: _pickedFile!.contentType,
        documentType: _documentType,
        expiryDate: _expiryDate,
        notes: _notesController.text,
      );
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (mounted) {
        setState(() {
          _isUploading = false;
          _error = error.toString();
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Upload Vehicle Document'),
      content: SizedBox(
        width: 440,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DropdownButtonFormField<DocumentType>(
                initialValue: _documentType,
                decoration: const InputDecoration(labelText: 'Document Type'),
                items: DocumentType.values
                    .map(
                      (t) => DropdownMenuItem(value: t, child: Text(t.label)),
                    )
                    .toList(),
                onChanged: (val) {
                  if (val != null) setState(() => _documentType = val);
                },
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _isUploading ? null : _pickDate,
                      icon: const Icon(Icons.event_outlined, size: 16),
                      label: Text(
                        _expiryDate == null
                            ? 'Set Expiry Date (Optional)'
                            : 'Expires: ${Formatters.displayDate(_expiryDate)}',
                      ),
                    ),
                  ),
                  if (_expiryDate != null) ...[
                    const SizedBox(width: 6),
                    IconButton(
                      tooltip: 'Clear expiry date',
                      onPressed: _isUploading
                          ? null
                          : () => setState(() => _expiryDate = null),
                      icon: const Icon(Icons.clear, size: 18),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _notesController,
                maxLines: 2,
                maxLength: 500,
                decoration: const InputDecoration(
                  labelText: 'Notes (Optional)',
                  hintText: 'Policy number, issuing authority, etc.',
                ),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: _isUploading ? null : _pickFile,
                icon: const Icon(Icons.attach_file_rounded, size: 17),
                label: Text(
                  _pickedFile == null
                      ? 'Choose File (PDF, PNG, JPG, WEBP • max 10 MB)'
                      : '${_pickedFile!.filename} (${Formatters.fileSize(_pickedFile!.bytes.length)})',
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(
                  _error!,
                  style: const TextStyle(
                    color: AppTheme.statusDisconnectedText,
                    fontSize: 12,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        OutlinedButton(
          onPressed: _isUploading ? null : () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _isUploading ? null : _submit,
          child: _isUploading
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Text('Upload'),
        ),
      ],
    );
  }
}

class _AddMaintenanceDialog extends StatefulWidget {
  const _AddMaintenanceDialog({
    required this.vehicleId,
    required this.vehicleRepository,
  });

  final String vehicleId;
  final VehicleRepository vehicleRepository;

  @override
  State<_AddMaintenanceDialog> createState() => _AddMaintenanceDialogState();
}

class _AddMaintenanceDialogState extends State<_AddMaintenanceDialog> {
  final _formKey = GlobalKey<FormState>();
  final _typeController = TextEditingController(text: 'Scheduled Service');
  final _costController = TextEditingController();
  final _vendorController = TextEditingController();
  final _notesController = TextEditingController();
  DateTime _serviceDate = DateTime.now();
  bool _isSaving = false;
  String? _error;

  static const _commonTypes = [
    'Scheduled Service',
    'Oil Change',
    'Tire Replacement',
    'Brake Repair',
    'Engine Repair',
    'Inspection',
    'Other',
  ];

  @override
  void dispose() {
    _typeController.dispose();
    _costController.dispose();
    _vendorController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _serviceDate.isAfter(now) ? now : _serviceDate,
      firstDate: DateTime(2000),
      lastDate: now,
    );
    if (picked != null && mounted) {
      setState(() => _serviceDate = picked);
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final cost = double.tryParse(_costController.text.trim());
    if (cost == null || cost < 0) {
      setState(() => _error = 'Enter a valid non-negative cost.');
      return;
    }
    setState(() {
      _isSaving = true;
      _error = null;
    });
    try {
      await widget.vehicleRepository.addMaintenanceRecord(
        widget.vehicleId,
        serviceDate: _serviceDate,
        maintenanceType: _typeController.text,
        cost: cost,
        vendor: _vendorController.text,
        notes: _notesController.text,
      );
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (mounted) {
        setState(() {
          _isSaving = false;
          _error = error.toString();
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Log Maintenance Record'),
      content: SizedBox(
        width: 440,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                OutlinedButton.icon(
                  onPressed: _isSaving ? null : _pickDate,
                  icon: const Icon(Icons.calendar_today_outlined, size: 16),
                  label: Text(
                    'Service Date: ${Formatters.displayDate(_serviceDate)}',
                  ),
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  initialValue: _commonTypes.contains(_typeController.text)
                      ? _typeController.text
                      : 'Other',
                  decoration: const InputDecoration(
                    labelText: 'Maintenance Type',
                  ),
                  items: _commonTypes
                      .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                      .toList(),
                  onChanged: (val) {
                    if (val != null) setState(() => _typeController.text = val);
                  },
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _costController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Cost (BDT)',
                    hintText: 'e.g. 12500.00',
                  ),
                  validator: (val) {
                    if (val == null || val.trim().isEmpty) {
                      return 'Enter the service cost.';
                    }
                    final parsed = double.tryParse(val.trim());
                    if (parsed == null || parsed < 0) {
                      return 'Cost must be zero or greater.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _vendorController,
                  decoration: const InputDecoration(
                    labelText: 'Workshop / Vendor',
                    hintText: 'e.g. Stark Auto Care',
                  ),
                  validator: (val) => (val == null || val.trim().isEmpty)
                      ? 'Enter the workshop or vendor.'
                      : null,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _notesController,
                  maxLines: 3,
                  maxLength: 1000,
                  decoration: const InputDecoration(
                    labelText: 'Notes (Optional)',
                    hintText: 'Parts replaced, odometer reading, etc.',
                  ),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    _error!,
                    style: const TextStyle(
                      color: AppTheme.statusDisconnectedText,
                      fontSize: 12,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
      actions: [
        OutlinedButton(
          onPressed: _isSaving ? null : () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _isSaving ? null : _submit,
          child: _isSaving
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Text('Save Record'),
        ),
      ],
    );
  }
}
