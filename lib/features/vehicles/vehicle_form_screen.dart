import 'package:flutter/material.dart';
import 'package:vms_frontend/core/theme/app_theme.dart';
import 'package:vms_frontend/features/vehicles/data/vehicle_api_exception.dart';
import 'package:vms_frontend/features/vehicles/vehicle.dart';
import 'package:vms_frontend/shared/widgets/server_request_progress.dart';
import 'package:vms_frontend/shared/widgets/stark_shell_scaffold.dart';

class VehicleFormScreen extends StatefulWidget {
  const VehicleFormScreen({
    super.key,
    this.vehicle,
    required this.onSave,
    this.onNavigateToDashboard,
    this.onNavigateToVehicles,
    this.onNavigateToDrivers,
  });

  final Vehicle? vehicle;
  final Future<Vehicle> Function(Vehicle vehicle) onSave;
  final VoidCallback? onNavigateToDashboard;
  final VoidCallback? onNavigateToVehicles;
  final VoidCallback? onNavigateToDrivers;

  @override
  State<VehicleFormScreen> createState() => _VehicleFormScreenState();
}

class _VehicleFormScreenState extends State<VehicleFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _numberController;
  late final TextEditingController _brandController;
  late final TextEditingController _modelController;
  late final TextEditingController _companyController;
  late final TextEditingController _typeController;
  late VehicleStatus _status;
  bool _isSaving = false;
  String? _saveError;
  bool _saveTimedOut = false;

  bool get _isEditing => widget.vehicle != null;

  @override
  void initState() {
    super.initState();
    final vehicle = widget.vehicle;
    _numberController = TextEditingController(
      text: vehicle?.vehicleNumber ?? '',
    );
    _companyController = TextEditingController(text: vehicle?.company ?? '');
    _typeController = TextEditingController(text: vehicle?.type ?? '');
    _brandController = TextEditingController(text: vehicle?.brand ?? '');
    _modelController = TextEditingController(text: vehicle?.model ?? '');
    _status = vehicle != null
        ? VehicleStatusInfo.fromApi(vehicle.status)
        : VehicleStatus.active;
  }

  @override
  void dispose() {
    _numberController.dispose();
    _companyController.dispose();
    _typeController.dispose();
    _brandController.dispose();
    _modelController.dispose();
    super.dispose();
  }

  String? _required(String? value, String label) {
    if (value == null || value.trim().isEmpty) return 'Enter the $label.';
    return null;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final original = widget.vehicle;
    final draft = Vehicle(
      id: original?.id ?? '',
      vehicleNumber: _numberController.text.trim().toUpperCase(),
      company: _companyController.text.trim(),
      type: _typeController.text.trim(),
      brand: _brandController.text.trim(),
      model: _modelController.text.trim(),
      status: _status.apiValue,
    );
    setState(() {
      _isSaving = true;
      _saveError = null;
      _saveTimedOut = false;
    });
    try {
      final saved = await widget.onSave(draft);
      if (mounted) Navigator.of(context).pop(saved);
    } catch (error) {
      if (mounted) {
        setState(() {
          _isSaving = false;
          _saveError = error.toString();
          _saveTimedOut = error is VehicleApiException && error.timedOut;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final twoColumns = width >= 640;
    final vehicleTypes = <String>{
      'Truck',
      'Van',
      'Sedan',
      'SUV',
      'Bus',
      'Motorcycle',
      'Pickup',
      _typeController.text,
    }.where((type) => type.isNotEmpty).toList();

    final formContent = ListView(
      padding: EdgeInsets.all(width < 600 ? 16 : 28),
      children: [
        Row(
          children: [
            IconButton(
              tooltip: 'Back to vehicle list',
              icon: const Icon(Icons.arrow_back_rounded, size: 20),
              onPressed: () => Navigator.of(context).pop(),
            ),
            const SizedBox(width: 4),
            Text(
              _isEditing ? 'Edit Vehicle' : 'Register Vehicle',
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: AppTheme.ink,
                letterSpacing: -0.3,
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        Container(
          padding: EdgeInsets.all(width < 600 ? 18 : 28),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppTheme.border),
            boxShadow: AppTheme.cardShadow,
          ),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _FieldLabel(
                  label: 'Vehicle Number',
                  child: TextFormField(
                    controller: _numberController,
                    textCapitalization: TextCapitalization.characters,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      hintText: 'e.g. DHAKA-METRO-GA-11-4821',
                    ),
                    validator: (val) => _required(val, 'vehicle number'),
                  ),
                ),
                const SizedBox(height: 18),
                if (twoColumns)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: _buildTypeField(vehicleTypes)),
                      const SizedBox(width: 16),
                      Expanded(child: _buildBrandField()),
                    ],
                  )
                else ...[
                  _buildTypeField(vehicleTypes),
                  const SizedBox(height: 18),
                  _buildBrandField(),
                ],
                const SizedBox(height: 18),
                if (twoColumns)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: _buildModelField()),
                      const SizedBox(width: 16),
                      Expanded(child: _buildCompanyField()),
                    ],
                  )
                else ...[
                  _buildModelField(),
                  const SizedBox(height: 18),
                  _buildCompanyField(),
                ],
                const SizedBox(height: 18),
                _FieldLabel(
                  label: 'Status',
                  child: DropdownButtonFormField<VehicleStatus>(
                    initialValue: _status,
                    isExpanded: true,
                    items: VehicleStatus.values
                        .map(
                          (status) => DropdownMenuItem(
                            value: status,
                            child: Text(status.label),
                          ),
                        )
                        .toList(),
                    onChanged: (val) {
                      if (val != null) setState(() => _status = val);
                    },
                  ),
                ),
                const SizedBox(height: 24),
                if (_saveError != null) ...[
                  Container(
                    margin: const EdgeInsets.only(bottom: 16),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppTheme.statusDisconnectedBg,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: AppTheme.statusDisconnectedBorder,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _saveError!,
                          style: const TextStyle(
                            color: AppTheme.statusDisconnectedText,
                            fontSize: 12,
                          ),
                        ),
                        if (_saveTimedOut) ...[
                          const SizedBox(height: 6),
                          TextButton(
                            onPressed: _isSaving ? null : _save,
                            child: const Text('Try again'),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
                if (_isSaving) ...[
                  const ServerRequestProgress(),
                  const SizedBox(height: 16),
                ],
                SizedBox(
                  height: 44,
                  child: FilledButton(
                    onPressed: _isSaving ? null : _save,
                    child: _isSaving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text(
                            'Save',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );

    return StarkShellScaffold(
      selectedTabIndex: 1,
      headerTitle: _isEditing ? 'Vehicles / Edit' : 'Vehicles / Register',
      body: formContent,
      backLabel: 'Back to fleet',
      onBack: () => Navigator.of(context).pop(),
      onTabSelected: (index) {
        if (index == 0) {
          Navigator.of(context).pop('nav_dashboard');
          widget.onNavigateToDashboard?.call();
        } else if (index == 1) {
          Navigator.of(context).pop('nav_vehicles');
          widget.onNavigateToVehicles?.call();
        } else if (index == 2) {
          Navigator.of(context).pop('nav_drivers');
          widget.onNavigateToDrivers?.call();
        }
      },
    );
  }

  Widget _buildTypeField(List<String> vehicleTypes) {
    return _FieldLabel(
      label: 'Type',
      child: DropdownButtonFormField<String>(
        initialValue: _typeController.text.isNotEmpty
            ? _typeController.text
            : null,
        isExpanded: true,
        hint: const Text('Select type'),
        items: vehicleTypes
            .map((type) => DropdownMenuItem(value: type, child: Text(type)))
            .toList(),
        onChanged: (val) {
          if (val != null) setState(() => _typeController.text = val);
        },
        validator: (_) => _required(_typeController.text, 'vehicle type'),
      ),
    );
  }

  Widget _buildBrandField() {
    return _FieldLabel(
      label: 'Brand',
      child: TextFormField(
        controller: _brandController,
        textInputAction: TextInputAction.next,
        decoration: const InputDecoration(hintText: 'e.g. Toyota, Scania, Ford'),
        validator: (val) => _required(val, 'brand'),
      ),
    );
  }

  Widget _buildModelField() {
    return _FieldLabel(
      label: 'Model',
      child: TextFormField(
        controller: _modelController,
        textInputAction: TextInputAction.next,
        decoration: const InputDecoration(
          hintText: 'e.g. Hiace, Sprinter, Actros',
        ),
        validator: (val) => _required(val, 'model'),
      ),
    );
  }

  Widget _buildCompanyField() {
    return _FieldLabel(
      label: 'Company',
      child: TextFormField(
        controller: _companyController,
        textInputAction: TextInputAction.done,
        decoration: const InputDecoration(
          hintText: 'e.g. Stark Logistics Ltd.',
        ),
        validator: (val) => _required(val, 'company'),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: AppTheme.ink,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 6),
        child,
      ],
    );
  }
}
