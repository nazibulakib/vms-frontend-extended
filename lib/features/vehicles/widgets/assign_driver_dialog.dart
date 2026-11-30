import 'dart:async';

import 'package:flutter/material.dart';
import 'package:vms_frontend/core/theme/app_theme.dart';
import 'package:vms_frontend/features/drivers/data/driver_repository.dart';
import 'package:vms_frontend/features/drivers/driver.dart';
import 'package:vms_frontend/features/vehicles/vehicle.dart';
import 'package:vms_frontend/shared/widgets/motion_kit.dart';
import 'package:vms_frontend/shared/widgets/skeleton_loaders.dart';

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
  return showScaledDialog<AssignDriverResult>(
    context: context,
    barrierLabel: 'Close driver assignment dialog',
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
    final p = context.stark;
    final query = _filterController.text.trim().toLowerCase();
    final filteredDrivers = (_drivers ?? const <Driver>[])
        .where((driver) {
          if (query.isEmpty) return true;
          return driver.fullName.toLowerCase().contains(query) ||
              driver.licenseNumber.toLowerCase().contains(query) ||
              driver.phone.toLowerCase().contains(query);
        })
        .toList(growable: false);

    return Dialog(
      backgroundColor: p.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(StarkTokens.radiusDialog),
        side: BorderSide(color: p.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480, maxHeight: 620),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Sticky Modal Header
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
                      color: p.primarySoft,
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Icon(
                      Icons.badge_outlined,
                      size: 18,
                      color: p.primary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Assign Driver',
                          style: StarkTokens.displayStyle(
                            color: p.ink,
                            fontSize: 16.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          widget.vehicleNumber,
                          style: StarkTokens.monoStyle(
                            color: p.primary,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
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

            // Scrollable Body
            Flexible(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
                child: _isLoading
                    ? const Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SkeletonBox(height: 44, radius: 10),
                          SizedBox(height: 10),
                          SkeletonBox(height: 52, radius: 12),
                          SizedBox(height: 8),
                          SkeletonBox(height: 52, radius: 12),
                          SizedBox(height: 8),
                          SkeletonBox(height: 52, radius: 12),
                        ],
                      )
                    : _error != null
                    ? Text(
                        _error!,
                        style: TextStyle(color: p.danger, fontSize: 13),
                      )
                    : _drivers == null || _drivers!.isEmpty
                    ? Text(
                        'No active drivers found. Create an active driver first.',
                        style: TextStyle(color: p.mutedInk, fontSize: 13),
                      )
                    : Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (widget.currentDriver != null) ...[
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 9,
                              ),
                              decoration: BoxDecoration(
                                color: p.primarySoft,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: p.primaryBorder),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.person_outline_rounded,
                                    size: 16,
                                    color: p.primary,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      'Current: ${widget.currentDriver!.fullName}',
                                      style: TextStyle(
                                        color: p.ink,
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
                              prefixIcon: Icon(Icons.search_rounded, size: 18),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Flexible(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxHeight: 280),
                              child: filteredDrivers.isEmpty
                                  ? Padding(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 20,
                                      ),
                                      child: Center(
                                        child: Text(
                                          'No matching active drivers.',
                                          style: TextStyle(
                                            color: p.mutedInk,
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
                                            driver.id !=
                                                widget.currentDriver?.id;
                                        final isSelected =
                                            _selectedId == driver.id;
                                        return Padding(
                                          padding: const EdgeInsets.only(
                                            bottom: 8,
                                          ),
                                          child: ListTile(
                                            dense: true,
                                            selected: isSelected,
                                            selectedTileColor: p.primarySoft,
                                            tileColor: p.surfaceNested,
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(11),
                                              side: BorderSide(
                                                color: isSelected
                                                    ? p.primary
                                                    : p.borderSubtle,
                                              ),
                                            ),
                                            leading: Icon(
                                              isSelected
                                                  ? Icons.check_circle_rounded
                                                  : Icons.radio_button_off,
                                              color: isSelected
                                                  ? p.primary
                                                  : p.subtleInk,
                                              size: 19,
                                            ),
                                            title: Text(
                                              driver.fullName,
                                              style: TextStyle(
                                                color: p.ink,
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
                                                    ? p.warning
                                                    : p.mutedInk,
                                              ),
                                            ),
                                            onTap: () => setState(
                                              () => _selectedId = driver.id,
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                            ),
                          ),
                        ],
                      ),
              ),
            ),

            // Sticky Modal Footer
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
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Cancel'),
                  ),
                  const SizedBox(width: 10),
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
              ),
            ),
          ],
        ),
      ),
    );
  }
}
