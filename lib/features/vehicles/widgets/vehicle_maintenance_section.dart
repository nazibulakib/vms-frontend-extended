import 'dart:async';

import 'package:flutter/material.dart';
import 'package:vms_frontend/core/theme/app_theme.dart';
import 'package:vms_frontend/core/utils/formatters.dart';
import 'package:vms_frontend/features/vehicles/data/vehicle_repository.dart';
import 'package:vms_frontend/features/vehicles/maintenance_record.dart';
import 'package:vms_frontend/features/vehicles/vehicle.dart';
import 'package:vms_frontend/shared/widgets/confirm_dialog.dart';
import 'package:vms_frontend/shared/widgets/error_view.dart';
import 'package:vms_frontend/shared/widgets/loading_indicator.dart';

Future<bool?> showMaintenanceRecordDialog(
  BuildContext context, {
  required String vehicleId,
  required VehicleRepository vehicleRepository,
  MaintenanceRecord? existing,
}) {
  return showDialog<bool>(
    context: context,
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
  return showDialog<void>(
    context: context,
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
                onPressed: isBusy ? null : onAdd,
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
              _MaintenanceStatTile(
                label: 'Total Services',
                value: '${history.totalRecords}',
              ),
              _MaintenanceStatTile(
                label: 'Total Spend',
                value: Formatters.currency(history.totalCost),
              ),
              _MaintenanceStatTile(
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
                        tooltip: 'Edit record',
                        icon: const Icon(
                          Icons.edit_outlined,
                          size: 18,
                          color: AppTheme.starkBlue,
                        ),
                        onPressed: isBusy ? null : () => onEdit(rec),
                      ),
                      IconButton(
                        tooltip: 'Delete record',
                        icon: const Icon(
                          Icons.delete_outline_rounded,
                          size: 18,
                          color: AppTheme.statusDisconnectedText,
                        ),
                        onPressed: isBusy ? null : () => onDelete(rec),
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

class _MaintenanceStatTile extends StatelessWidget {
  const _MaintenanceStatTile({required this.label, required this.value});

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
    final messenger = ScaffoldMessenger.of(context);
    final saved = await showMaintenanceRecordDialog(
      context,
      vehicleId: widget.vehicle.id,
      vehicleRepository: widget.vehicleRepository,
      existing: existing,
    );
    if (saved == true && mounted) {
      await _load();
      widget.onChanged?.call();
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            existing == null
                ? 'Maintenance record logged.'
                : 'Maintenance record updated.',
          ),
        ),
      );
    }
  }

  Future<void> _deleteRecord(MaintenanceRecord record) async {
    final messenger = ScaffoldMessenger.of(context);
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
      messenger.showSnackBar(
        const SnackBar(content: Text('Maintenance record deleted.')),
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
    return AlertDialog(
      title: Text(
        'Maintenance • ${widget.vehicle.vehicleNumber}',
      ),
      content: SizedBox(
        width: 640,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 540),
          child: _isLoading && _history == null
              ? const SizedBox(
                  height: 180,
                  child: LoadingIndicator(
                    message: 'Loading maintenance history…',
                  ),
                )
              : _error != null && _history == null
              ? ErrorView(
                  title: 'Could not load maintenance history',
                  message: _error!,
                  onRetry: _load,
                )
              : SingleChildScrollView(
                  child: VehicleMaintenanceCard(
                    history: _history!,
                    isBusy: _isMutating,
                    onAdd: () => unawaited(_openForm()),
                    onEdit: (rec) => unawaited(_openForm(rec)),
                    onDelete: (rec) => unawaited(_deleteRecord(rec)),
                  ),
                ),
        ),
      ),
      actions: [
        FilledButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Close'),
        ),
      ],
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
    return AlertDialog(
      title: Text(
        _isEditing ? 'Edit Maintenance Record' : 'Log Maintenance Record',
      ),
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
                  initialValue: _selectedType,
                  decoration: const InputDecoration(
                    labelText: 'Maintenance Type',
                  ),
                  items: _commonTypes
                      .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                      .toList(),
                  onChanged: _isSaving
                      ? null
                      : (val) {
                          if (val != null) setState(() => _selectedType = val);
                        },
                ),
                if (_selectedType == 'Other') ...[
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _customTypeController,
                    decoration: const InputDecoration(
                      labelText: 'Custom Maintenance Type',
                      hintText: 'e.g. Battery Replacement',
                    ),
                    validator: (val) => (val == null || val.trim().isEmpty)
                        ? 'Specify the maintenance type.'
                        : null,
                  ),
                ],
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
              : Text(_isEditing ? 'Save Changes' : 'Save Record'),
        ),
      ],
    );
  }
}
