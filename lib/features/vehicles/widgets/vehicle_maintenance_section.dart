import 'dart:async';

import 'package:flutter/material.dart';
import 'package:vms_frontend/core/theme/app_theme.dart';
import 'package:vms_frontend/core/utils/formatters.dart';
import 'package:vms_frontend/features/vehicles/data/vehicle_repository.dart';
import 'package:vms_frontend/features/vehicles/maintenance_record.dart';
import 'package:vms_frontend/features/vehicles/vehicle.dart';
import 'package:vms_frontend/shared/widgets/confirm_dialog.dart';
import 'package:vms_frontend/shared/widgets/error_view.dart';
import 'package:vms_frontend/shared/widgets/floating_toast.dart';
import 'package:vms_frontend/shared/widgets/motion_kit.dart';
import 'package:vms_frontend/shared/widgets/skeleton_loaders.dart';

Future<bool?> showMaintenanceRecordDialog(
  BuildContext context, {
  required String vehicleId,
  required VehicleRepository vehicleRepository,
  MaintenanceRecord? existing,
}) {
  return showScaledDialog<bool>(
    context: context,
    barrierLabel: 'Close maintenance form dialog',
    builder: (_) => _MaintenanceRecordDialog(
      vehicleId: vehicleId,
      vehicleRepository: vehicleRepository,
      existing: existing,
    ),
  );
}

Future<void> showVehicleMaintenanceModal(
  BuildContext context, {
  required Vehicle vehicle,
  required VehicleRepository vehicleRepository,
  VoidCallback? onChanged,
}) {
  return showScaledDialog<void>(
    context: context,
    barrierLabel: 'Close maintenance modal',
    builder: (_) => _VehicleMaintenanceModal(
      vehicle: vehicle,
      vehicleRepository: vehicleRepository,
      onChanged: onChanged,
    ),
  );
}

class VehicleMaintenanceCard extends StatelessWidget {
  const VehicleMaintenanceCard({
    super.key,
    required this.history,
    required this.isBusy,
    required this.onAdd,
    required this.onEdit,
    required this.onDelete,
  });

  final MaintenanceHistory history;
  final bool isBusy;
  final VoidCallback onAdd;
  final ValueChanged<MaintenanceRecord> onEdit;
  final ValueChanged<MaintenanceRecord> onDelete;

  @override
  Widget build(BuildContext context) {
    final p = context.stark;
    return StarkSurfaceCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionCardHeader(
            icon: Icons.build_circle_outlined,
            iconColor: p.warning,
            iconBgColor: p.warningBg,
            title: 'Maintenance History',
            subtitle: 'Workshop visits, servicing, and total cost',
            trailing: FilledButton.icon(
              onPressed: isBusy ? null : onAdd,
              icon: const Icon(Icons.add_rounded, size: 16),
              label: const Text('Log Maintenance'),
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            children: [
              _MaintenanceStatTile(
                label: 'TOTAL SERVICES',
                value: '${history.totalRecords}',
              ),
              _MaintenanceStatTile(
                label: 'TOTAL SPEND',
                value: Formatters.currency(history.totalCost),
              ),
              _MaintenanceStatTile(
                label: 'LATEST SERVICE',
                value: Formatters.displayDate(history.latestServiceDate),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Divider(color: p.borderSubtle, height: 1),
          if (history.records.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 30),
              child: Center(
                child: Column(
                  children: [
                    Icon(
                      Icons.handyman_outlined,
                      size: 26,
                      color: p.subtleInk,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'No maintenance records logged yet.',
                      style: TextStyle(color: p.mutedInk, fontSize: 13),
                    ),
                  ],
                ),
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Column(
                children: history.records.map((rec) {
                  return Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(13),
                    decoration: BoxDecoration(
                      color: p.surfaceNested,
                      borderRadius: BorderRadius.circular(
                        StarkTokens.radiusNested,
                      ),
                      border: Border.all(color: p.borderSubtle),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: p.warningBg,
                            borderRadius: BorderRadius.circular(9),
                            border: Border.all(color: p.warningBorder),
                          ),
                          child: Icon(
                            Icons.handyman_outlined,
                            size: 18,
                            color: p.warning,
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
                                      style: StarkTokens.displayStyle(
                                        color: p.ink,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 13.5,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    Formatters.currency(rec.cost),
                                    style: StarkTokens.displayStyle(
                                      color: p.ink,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13.5,
                                      tabularFigures: true,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 3),
                              Text(
                                '${Formatters.displayDate(rec.serviceDate)} • ${rec.vendor}',
                                style: TextStyle(
                                  color: p.mutedInk,
                                  fontSize: 12,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                              if (rec.notes != null && rec.notes!.isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(top: 4),
                                  child: Text(
                                    rec.notes!,
                                    style: TextStyle(
                                      color: p.subtleInk,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 4),
                        IconButton(
                          tooltip: 'Edit record',
                          icon: Icon(
                            Icons.edit_outlined,
                            size: 17,
                            color: p.primary,
                          ),
                          onPressed: isBusy ? null : () => onEdit(rec),
                          visualDensity: VisualDensity.compact,
                        ),
                        IconButton(
                          tooltip: 'Delete record',
                          icon: Icon(
                            Icons.delete_outline_rounded,
                            size: 17,
                            color: p.danger,
                          ),
                          onPressed: isBusy ? null : () => onDelete(rec),
                          visualDensity: VisualDensity.compact,
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ),
        ],
      ),
    );
  }
}

class _MaintenanceStatTile extends StatelessWidget {
  const _MaintenanceStatTile({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final p = context.stark;
    return Container(
      constraints: const BoxConstraints(minWidth: 120),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: p.surfaceNested,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: p.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: StarkTokens.sectionEyebrowStyle(p.subtleInk)),
          const SizedBox(height: 3),
          Text(
            value,
            style: StarkTokens.displayStyle(
              color: p.ink,
              fontSize: 14,
              fontWeight: FontWeight.w700,
              tabularFigures: true,
            ),
          ),
        ],
      ),
    );
  }
}

class _VehicleMaintenanceModal extends StatefulWidget {
  const _VehicleMaintenanceModal({
    required this.vehicle,
    required this.vehicleRepository,
    this.onChanged,
  });

  final Vehicle vehicle;
  final VehicleRepository vehicleRepository;
  final VoidCallback? onChanged;

  @override
  State<_VehicleMaintenanceModal> createState() =>
      _VehicleMaintenanceModalState();
}

class _VehicleMaintenanceModalState extends State<_VehicleMaintenanceModal> {
  MaintenanceHistory? _history;
  bool _isLoading = true;
  bool _isMutating = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final history = await widget.vehicleRepository.getMaintenanceHistory(
        widget.vehicle.id,
      );
      if (!mounted) return;
      setState(() {
        _history = history;
        _isLoading = false;
        _isMutating = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
        _isLoading = false;
        _isMutating = false;
      });
    }
  }

  Future<void> _openForm([MaintenanceRecord? existing]) async {
    final saved = await showMaintenanceRecordDialog(
      context,
      vehicleId: widget.vehicle.id,
      vehicleRepository: widget.vehicleRepository,
      existing: existing,
    );
    if (saved == true && mounted) {
      await _load();
      widget.onChanged?.call();
      if (mounted) {
        FloatingToast.success(
          context,
          existing == null
              ? 'Maintenance record logged.'
              : 'Maintenance record updated.',
        );
      }
    }
  }

  Future<void> _deleteRecord(MaintenanceRecord record) async {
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
        widget.vehicle.id,
        record.id,
      );
      if (!mounted) return;
      await _load();
      widget.onChanged?.call();
      if (mounted) {
        FloatingToast.info(context, 'Maintenance record deleted.');
      }
    } catch (error) {
      if (!mounted) return;
      setState(() => _isMutating = false);
      FloatingToast.error(context, error.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.stark;
    return Dialog(
      backgroundColor: p.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(StarkTokens.radiusDialog),
        side: BorderSide(color: p.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 680, maxHeight: 680),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Sticky Header
            Container(
              padding: const EdgeInsets.fromLTRB(20, 16, 14, 16),
              decoration: BoxDecoration(
                color: p.surfaceNested,
                border: Border(bottom: BorderSide(color: p.borderSubtle)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: p.warningBg,
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Icon(
                      Icons.build_circle_outlined,
                      size: 18,
                      color: p.warning,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Maintenance Log',
                          style: StarkTokens.displayStyle(
                            color: p.ink,
                            fontSize: 16.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          '${widget.vehicle.vehicleNumber} • ${widget.vehicle.brand} ${widget.vehicle.model}',
                          style: StarkTokens.monoStyle(
                            color: p.mutedInk,
                            fontSize: 11.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close',
                    onPressed: () => Navigator.pop(context),
                    icon: Icon(Icons.close_rounded, size: 18, color: p.mutedInk),
                  ),
                ],
              ),
            ),

            // Body
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: _isLoading && _history == null
                    ? const Column(
                        children: [
                          SkeletonBox(height: 70, radius: 12),
                          SizedBox(height: 12),
                          SkeletonBox(height: 82, radius: 12),
                          SizedBox(height: 10),
                          SkeletonBox(height: 82, radius: 12),
                        ],
                      )
                    : _error != null && _history == null
                    ? ErrorView(
                        title: 'Could not load maintenance history',
                        message: _error!,
                        onRetry: _load,
                      )
                    : VehicleMaintenanceCard(
                        history: _history!,
                        isBusy: _isMutating,
                        onAdd: () => unawaited(_openForm()),
                        onEdit: (rec) => unawaited(_openForm(rec)),
                        onDelete: (rec) => unawaited(_deleteRecord(rec)),
                      ),
              ),
            ),

            // Sticky Footer
            Container(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
              decoration: BoxDecoration(
                color: p.surfaceNested,
                border: Border(top: BorderSide(color: p.borderSubtle)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  FilledButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Close'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MaintenanceRecordDialog extends StatefulWidget {
  const _MaintenanceRecordDialog({
    required this.vehicleId,
    required this.vehicleRepository,
    this.existing,
  });

  final String vehicleId;
  final VehicleRepository vehicleRepository;
  final MaintenanceRecord? existing;

  @override
  State<_MaintenanceRecordDialog> createState() =>
      _MaintenanceRecordDialogState();
}

class _MaintenanceRecordDialogState extends State<_MaintenanceRecordDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _customTypeController;
  late final TextEditingController _costController;
  late final TextEditingController _vendorController;
  late final TextEditingController _notesController;
  late String _selectedType;
  late DateTime _serviceDate;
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

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    if (existing != null) {
      _serviceDate = existing.serviceDate;
      if (_commonTypes.contains(existing.maintenanceType)) {
        _selectedType = existing.maintenanceType;
        _customTypeController = TextEditingController();
      } else {
        _selectedType = 'Other';
        _customTypeController = TextEditingController(
          text: existing.maintenanceType,
        );
      }
      _costController = TextEditingController(
        text: existing.cost.toStringAsFixed(2),
      );
      _vendorController = TextEditingController(text: existing.vendor);
      _notesController = TextEditingController(text: existing.notes ?? '');
    } else {
      _serviceDate = DateTime.now();
      _selectedType = 'Scheduled Service';
      _customTypeController = TextEditingController();
      _costController = TextEditingController();
      _vendorController = TextEditingController();
      _notesController = TextEditingController();
    }
  }

  @override
  void dispose() {
    _customTypeController.dispose();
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
    final resolvedType =
        _selectedType == 'Other' && _customTypeController.text.trim().isNotEmpty
        ? _customTypeController.text.trim()
        : _selectedType;

    setState(() {
      _isSaving = true;
      _error = null;
    });
    try {
      await widget.vehicleRepository.addMaintenanceRecord(
        widget.vehicleId,
        serviceDate: _serviceDate,
        maintenanceType: resolvedType,
        cost: cost,
        vendor: _vendorController.text,
        notes: _notesController.text,
      );
      if (widget.existing != null) {
        await widget.vehicleRepository.deleteMaintenanceRecord(
          widget.vehicleId,
          widget.existing!.id,
        );
      }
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
    final p = context.stark;
    return Dialog(
      backgroundColor: p.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(StarkTokens.radiusDialog),
        side: BorderSide(color: p.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 468, maxHeight: 680),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Sticky Header
              Container(
                padding: const EdgeInsets.fromLTRB(20, 16, 14, 16),
                decoration: BoxDecoration(
                  color: p.surfaceNested,
                  border: Border(bottom: BorderSide(color: p.borderSubtle)),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: p.warningBg,
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: Icon(
                        Icons.build_outlined,
                        size: 18,
                        color: p.warning,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        _isEditing
                            ? 'Edit Maintenance Record'
                            : 'Log Maintenance Record',
                        style: StarkTokens.displayStyle(
                          color: p.ink,
                          fontSize: 16.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Close',
                      onPressed: _isSaving
                          ? null
                          : () => Navigator.pop(context, false),
                      icon: Icon(
                        Icons.close_rounded,
                        size: 18,
                        color: p.mutedInk,
                      ),
                    ),
                  ],
                ),
              ),

              // Body
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      OutlinedButton.icon(
                        onPressed: _isSaving ? null : _pickDate,
                        icon: const Icon(
                          Icons.calendar_today_outlined,
                          size: 16,
                        ),
                        label: Text(
                          'Service Date: ${Formatters.displayDate(_serviceDate)}',
                        ),
                      ),
                      const SizedBox(height: 16),
                      DropdownButtonFormField<String>(
                        initialValue: _selectedType,
                        decoration: const InputDecoration(
                          labelText: 'Maintenance Type',
                        ),
                        items: _commonTypes
                            .map(
                              (t) => DropdownMenuItem(value: t, child: Text(t)),
                            )
                            .toList(),
                        onChanged: _isSaving
                            ? null
                            : (val) {
                                if (val != null) {
                                  setState(() => _selectedType = val);
                                }
                              },
                      ),
                      if (_selectedType == 'Other') ...[
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _customTypeController,
                          decoration: const InputDecoration(
                            labelText: 'Custom Maintenance Type',
                            hintText: 'e.g. Battery Replacement',
                          ),
                          validator: (val) =>
                              (val == null || val.trim().isEmpty)
                              ? 'Specify the maintenance type.'
                              : null,
                        ),
                      ],
                      const SizedBox(height: 16),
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
                      const SizedBox(height: 16),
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
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _notesController,
                        maxLines: 3,
                        maxLength: 1000,
                        decoration: const InputDecoration(
                          labelText: 'Notes (Optional)',
                          hintText: 'Parts replaced, odometer reading, etc.',
                        ),
                      ),
                      AnimatedSize(
                        duration: StarkTokens.standardDuration,
                        curve: StarkTokens.easeOut,
                        child: _error != null
                            ? Container(
                                margin: const EdgeInsets.only(top: 10),
                                padding: const EdgeInsets.all(11),
                                decoration: BoxDecoration(
                                  color: p.dangerBg,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(color: p.dangerBorder),
                                ),
                                child: Text(
                                  _error!,
                                  style: TextStyle(color: p.danger, fontSize: 12),
                                ),
                              )
                            : const SizedBox.shrink(),
                      ),
                    ],
                  ),
                ),
              ),

              // Sticky Footer
              Container(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
                decoration: BoxDecoration(
                  color: p.surfaceNested,
                  border: Border(top: BorderSide(color: p.borderSubtle)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    OutlinedButton(
                      onPressed: _isSaving
                          ? null
                          : () => Navigator.pop(context, false),
                      child: const Text('Cancel'),
                    ),
                    const SizedBox(width: 10),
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
                          : Text(_isEditing ? 'Save Changes' : 'Save Record'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
