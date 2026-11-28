import 'package:flutter/material.dart';
import 'package:vms_frontend/core/theme/app_theme.dart';
import 'package:vms_frontend/core/utils/formatters.dart';
import 'package:vms_frontend/features/drivers/driver.dart';
import 'package:vms_frontend/shared/widgets/modern_motion.dart';
import 'package:vms_frontend/shared/widgets/stark_shell_scaffold.dart';

class DriverFormScreen extends StatefulWidget {
  const DriverFormScreen({
    super.key,
    this.driver,
    required this.onSave,
    this.onNavigateTab,
  });

  final Driver? driver;
  final Future<Driver> Function(Driver driver) onSave;
  final ValueChanged<int>? onNavigateTab;

  @override
  State<DriverFormScreen> createState() => _DriverFormScreenState();
}

class _DriverFormScreenState extends State<DriverFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _licenseController;
  late final TextEditingController _notesController;
  DateTime? _licenseExpiryDate;
  late DriverStatus _status;
  bool _isSaving = false;
  String? _saveError;

  bool get _isEditing => widget.driver != null;

  @override
  void initState() {
    super.initState();
    final d = widget.driver;
    _nameController = TextEditingController(text: d?.fullName ?? '');
    _phoneController = TextEditingController(text: d?.phone ?? '');
    _licenseController = TextEditingController(text: d?.licenseNumber ?? '');
    _notesController = TextEditingController(text: d?.notes ?? '');
    _licenseExpiryDate = d?.licenseExpiryDate;
    _status = d != null ? d.statusEnum : DriverStatus.active;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _licenseController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickExpiryDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _licenseExpiryDate ?? now.add(const Duration(days: 365)),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null && mounted) {
      setState(() => _licenseExpiryDate = picked);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final draft = Driver(
      id: widget.driver?.id ?? '',
      fullName: _nameController.text.trim(),
      phone: _phoneController.text.trim(),
      licenseNumber: _licenseController.text.trim().toUpperCase(),
      licenseExpiryDate: _licenseExpiryDate,
      status: _status.apiValue,
      notes: _notesController.text.trim().isEmpty
          ? null
          : _notesController.text.trim(),
    );
    setState(() {
      _isSaving = true;
      _saveError = null;
    });
    try {
      final saved = await widget.onSave(draft);
      if (mounted) Navigator.of(context).pop(saved);
    } catch (error) {
      if (mounted) {
        setState(() {
          _isSaving = false;
          _saveError = error.toString();
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final twoColumns = width >= 640;

    final content = ListView(
      padding: EdgeInsets.all(width < 600 ? 16 : 28),
      children: [
        AnimatedEntrance(
          delayMs: 0,
          child: ResponsivePageHeader(
            title: _isEditing ? 'Edit Driver' : 'Register Driver',
            subtitle: _isEditing
                ? 'Update driver profile details and licensing status.'
                : 'Add a licensed driver to your fleet roster.',
            onBack: () => Navigator.of(context).pop(),
            backTooltip: 'Back to drivers',
          ),
        ),
        const SizedBox(height: 18),
        AnimatedEntrance(
          delayMs: 50,
          child: StarkSurfaceCard(
            padding: EdgeInsets.all(width < 600 ? 18 : 26),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SectionCardHeader(
                    icon: Icons.badge_outlined,
                    title: 'Driver Profile',
                    subtitle: 'Personal identity, contact, and license validity',
                  ),
                  const SizedBox(height: 20),
                  if (twoColumns)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: _buildNameField()),
                        const SizedBox(width: 16),
                        Expanded(child: _buildPhoneField()),
                      ],
                    )
                  else ...[
                    _buildNameField(),
                    const SizedBox(height: 18),
                    _buildPhoneField(),
                  ],
                  const SizedBox(height: 18),
                  if (twoColumns)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: _buildLicenseField()),
                        const SizedBox(width: 16),
                        Expanded(child: _buildStatusField()),
                      ],
                    )
                  else ...[
                    _buildLicenseField(),
                    const SizedBox(height: 18),
                    _buildStatusField(),
                  ],
                  const SizedBox(height: 18),
                  _DriverFieldLabel(
                    label: 'License Expiry Date (Optional)',
                    child: Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _isSaving ? null : _pickExpiryDate,
                            icon: const Icon(Icons.event_outlined, size: 16),
                            label: Text(
                              _licenseExpiryDate == null
                                  ? 'Select License Expiry Date'
                                  : 'Expires: ${Formatters.displayDate(_licenseExpiryDate)}',
                            ),
                          ),
                        ),
                        if (_licenseExpiryDate != null) ...[
                          const SizedBox(width: 8),
                          IconButton(
                            tooltip: 'Clear expiry date',
                            onPressed: _isSaving
                                ? null
                                : () =>
                                      setState(() => _licenseExpiryDate = null),
                            icon: const Icon(Icons.clear, size: 18),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  _DriverFieldLabel(
                    label: 'Notes (Optional)',
                    child: TextFormField(
                      controller: _notesController,
                      maxLines: 3,
                      maxLength: 500,
                      decoration: const InputDecoration(
                        hintText: 'Shift availability, license class, etc.',
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  if (_saveError != null) ...[
                    Container(
                      margin: const EdgeInsets.only(bottom: 16),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppTheme.statusDisconnectedBg,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: AppTheme.statusDisconnectedBorder,
                        ),
                      ),
                      child: Text(
                        _saveError!,
                        style: const TextStyle(
                          color: AppTheme.statusDisconnectedText,
                          fontSize: 12.5,
                        ),
                      ),
                    ),
                  ],
                  SizedBox(
                    height: 46,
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
                          : const Text('Save Driver'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );

    return StarkShellScaffold(
      selectedTabIndex: 2,
      headerTitle: _isEditing ? 'Drivers / Update' : 'Drivers / New Profile',
      body: content,
      backLabel: 'Back to drivers',
      onBack: () => Navigator.of(context).pop(),
      onTabSelected: (index) {
        Navigator.of(context).pop();
        widget.onNavigateTab?.call(index);
      },
    );
  }

  Widget _buildNameField() {
    return _DriverFieldLabel(
      label: 'Full Name',
      child: TextFormField(
        controller: _nameController,
        decoration: const InputDecoration(hintText: 'e.g. Rahim Uddin'),
        validator: (val) => (val == null || val.trim().isEmpty)
            ? 'Enter the driver full name.'
            : null,
      ),
    );
  }

  Widget _buildPhoneField() {
    return _DriverFieldLabel(
      label: 'Phone Number',
      child: TextFormField(
        controller: _phoneController,
        decoration: const InputDecoration(hintText: 'e.g. +8801711000000'),
        validator: (val) {
          final v = val?.trim() ?? '';
          if (v.isEmpty) return 'Enter the phone number.';
          if (!RegExp(r'^[0-9+()\-\s]{6,32}$').hasMatch(v)) {
            return 'Enter a valid phone number.';
          }
          return null;
        },
      ),
    );
  }

  Widget _buildLicenseField() {
    return _DriverFieldLabel(
      label: 'License Number',
      child: TextFormField(
        controller: _licenseController,
        textCapitalization: TextCapitalization.characters,
        decoration: const InputDecoration(hintText: 'e.g. DL-2026-8842'),
        validator: (val) => (val == null || val.trim().isEmpty)
            ? 'Enter the license number.'
            : null,
      ),
    );
  }

  Widget _buildStatusField() {
    return _DriverFieldLabel(
      label: 'Status',
      child: DropdownButtonFormField<DriverStatus>(
        initialValue: _status,
        items: DriverStatus.values
            .map((s) => DropdownMenuItem(value: s, child: Text(s.label)))
            .toList(),
        onChanged: (val) {
          if (val != null) setState(() => _status = val);
        },
      ),
    );
  }
}

class _DriverFieldLabel extends StatelessWidget {
  const _DriverFieldLabel({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTheme.fieldLabelStyle()),
        const SizedBox(height: 6),
        child,
      ],
    );
  }
}
