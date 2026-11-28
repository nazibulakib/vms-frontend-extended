import 'dart:async';

import 'package:flutter/material.dart';
import 'package:vms_frontend/core/theme/app_theme.dart';
import 'package:vms_frontend/features/drivers/data/driver_repository.dart';
import 'package:vms_frontend/features/drivers/driver.dart';
import 'package:vms_frontend/features/vehicles/vehicle.dart';
import 'package:vms_frontend/shared/widgets/loading_indicator.dart';

sealed class AssignDriverResult {
  const AssignDriverResult();
}

class AssignDriverSelection extends AssignDriverResult {
  const AssignDriverSelection(this.driverId);

  final String driverId;
}

class UnassignDriverResult extends AssignDriverResult {
  const UnassignDriverResult();
}

Future<AssignDriverResult?> showAssignDriverDialog(
  BuildContext context, {
  required DriverRepository driverRepository,
  required String vehicleNumber,
  AssignedDriverSummary? currentDriver,
}) {
  return showDialog<AssignDriverResult>(
    context: context,
    builder: (_) => _AssignDriverDialog(
      driverRepository: driverRepository,
      vehicleNumber: vehicleNumber,
      currentDriver: currentDriver,
    ),
  );
}

class _AssignDriverDialog extends StatefulWidget {
  const _AssignDriverDialog({
    required this.driverRepository,
    required this.vehicleNumber,
    this.currentDriver,
  });

  final DriverRepository driverRepository;
  final String vehicleNumber;
  final AssignedDriverSummary? currentDriver;

  @override
  State<_AssignDriverDialog> createState() => _AssignDriverDialogState();
}

class _AssignDriverDialogState extends State<_AssignDriverDialog> {
  final _filterController = TextEditingController();
  List<Driver>? _drivers;
  String? _selectedId;
  String? _error;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _selectedId = widget.currentDriver?.id;
    unawaited(_loadDrivers());
  }

  @override
  void dispose() {
    _filterController.dispose();
    super.dispose();
  }

  Future<void> _loadDrivers() async {
    try {
      final page = await widget.driverRepository.listDrivers(
        const DriverQuery(size: 100, status: DriverStatus.active),
      );
      if (!mounted) return;
      setState(() {
        _drivers = page.items;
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
    final query = _filterController.text.trim().toLowerCase();
    final filteredDrivers = (_drivers ?? const <Driver>[])
        .where((driver) {
          if (query.isEmpty) return true;
          return driver.fullName.toLowerCase().contains(query) ||
              driver.licenseNumber.toLowerCase().contains(query) ||
              driver.phone.toLowerCase().contains(query);
        })
        .toList(growable: false);

    return AlertDialog(
      title: Text('Assign Driver • ${widget.vehicleNumber}'),
      content: SizedBox(
        width: 460,
        child: _isLoading
            ? const SizedBox(
                height: 150,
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
            : Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (widget.currentDriver != null) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.starkBlueSoft,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppTheme.starkBlueLight),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.person_outline_rounded,
                            size: 16,
                            color: AppTheme.starkBlue,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Current: ${widget.currentDriver!.fullName}',
                              style: const TextStyle(
                                color: AppTheme.ink,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: () => Navigator.pop(
                              context,
                              const UnassignDriverResult(),
                            ),
                            child: const Text('Unassign'),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  TextField(
                    controller: _filterController,
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                      hintText: 'Filter drivers by name, license, phone…',
                      prefixIcon: Icon(Icons.search, size: 18),
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 280),
                    child: filteredDrivers.isEmpty
                        ? const Padding(
                            padding: EdgeInsets.symmetric(vertical: 20),
                            child: Center(
                              child: Text(
                                'No matching active drivers.',
                                style: TextStyle(
                                  color: AppTheme.mutedInk,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          )
                        : ListView.builder(
                            shrinkWrap: true,
                            itemCount: filteredDrivers.length,
                            itemBuilder: (context, index) {
                              final driver = filteredDrivers[index];
                              final assignedOther =
                                  driver.assignedVehicle != null &&
                                  driver.id != widget.currentDriver?.id;
                              final isSelected = _selectedId == driver.id;
                              return ListTile(
                                dense: true,
                                selected: isSelected,
                                selectedTileColor: AppTheme.starkBlueLight,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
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
                                    fontSize: 11.5,
                                    color: assignedOther
                                        ? AppTheme.statusWarningText
                                        : AppTheme.mutedInk,
                                  ),
                                ),
                                onTap: () =>
                                    setState(() => _selectedId = driver.id),
                              );
                            },
                          ),
                  ),
                ],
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
              : () => Navigator.pop(
                  context,
                  AssignDriverSelection(_selectedId!),
                ),
          child: const Text('Assign'),
        ),
      ],
    );
  }
}
