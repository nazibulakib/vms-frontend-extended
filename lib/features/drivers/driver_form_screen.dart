import 'package:flutter/material.dart';
import 'package:vms_frontend/core/theme/app_theme.dart';
import 'package:vms_frontend/core/utils/formatters.dart';
import 'package:vms_frontend/features/drivers/driver.dart';
import 'package:vms_frontend/shared/widgets/motion_kit.dart';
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
    final p = context.stark;
    final width = MediaQuery.sizeOf(context).width;
    final twoColumns = width >= 640;

    final content = ListView(
      padding: EdgeInsets.all(width < 600 ? 16 : 28),
      children: [
        StaggeredEntrance(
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
        StaggeredEntrance(
          delayMs: 50,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 880),
              child: StarkSurfaceCard(
                padding: EdgeInsets.zero,
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Card Header Strip
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: width < 600 ? 18 : 26,
                          vertical: 18,
                        ),
                        decoration: BoxDecoration(
                          color: p.surfaceNested,
                          border: Border(
                            bottom: BorderSide(color: p.borderSubtle),
                          ),
                        ),
                        child: const SectionCardHeader(
                          icon: Icons.badge_outlined,
                          title: 'Driver Profile',
                          subtitle:
                              'Personal identity, contact, and license validity',
                        ),
                      ),

                      // Body
                      Padding(
                        padding: EdgeInsets.all(width < 600 ? 18 : 26),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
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
                              label: 'LICENSE EXPIRY DATE (OPTIONAL)',
                              child: Row(
                                children: [
                                  Expanded(
                                    child: OutlinedButton.icon(
                                      onPressed: _isSaving
                                          ? null
                                          : _pickExpiryDate,
                                      icon: const Icon(
                                        Icons.event_outlined,
                                        size: 16,
                                      ),
                                      label: Text(
                                        _licenseExpiryDate == null
                                            ? 'Select License Expiry Date'
                                            : 'Expires: ${Formatters.displayDate(_licenseExpiryDate)}',
                                      ),
                                    ),
                                  ),
                                  if (_licenseExpiryDate != null) ...[
                                    const SizedBox(width: 8),
                                    IconButton.outlined(
                                      tooltip: 'Clear expiry date',
                                      onPressed: _isSaving
                                          ? null
                                          : () => setState(
                                              () => _licenseExpiryDate = null,
                                            ),
                                      icon: const Icon(
                                        Icons.clear_rounded,
                                        size: 17,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            const SizedBox(height: 18),
                            _DriverFieldLabel(
                              label: 'NOTES (OPTIONAL)',
                              child: TextFormField(
                                controller: _notesController,
                                maxLines: 3,
                                maxLength: 500,
                                decoration: const InputDecoration(
                                  hintText:
                                      'Shift availability, license class, route permissions…',
                                ),
                              ),
                            ),
                            AnimatedSize(
                              duration: StarkTokens.standardDuration,
                              curve: StarkTokens.easeOut,
                              child: _saveError != null
                                  ? Container(
                                      margin: const EdgeInsets.only(top: 16),
                                      padding: const EdgeInsets.all(14),
                                      decoration: BoxDecoration(
                                        color: p.dangerBg,
                                        borderRadius: BorderRadius.circular(10),
                                        border: Border.all(
                                          color: p.dangerBorder,
                                        ),
                                      ),
                                      child: Row(
                                        children: [
                                          Icon(
                                            Icons.error_outline_rounded,
                                            size: 17,
                                            color: p.danger,
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Text(
                                              _saveError!,
                                              style: TextStyle(
                                                color: p.danger,
                                                fontSize: 12.5,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    )
                                  : const SizedBox.shrink(),
                            ),
                          ],
                        ),
                      ),

                      // Sticky-feel Footer Action Bar
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: width < 600 ? 18 : 26,
                          vertical: 16,
                        ),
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
                                  : () => Navigator.of(context).pop(),
                              child: const Text('Cancel'),
                            ),
                            const SizedBox(width: 12),
                            SizedBox(
                              height: 44,
                              child: FilledButton.icon(
                                onPressed: _isSaving ? null : _save,
                                icon: _isSaving
                                    ? const SizedBox(
                                        width: 16,
                                        height: 16,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      )
                                    : const Icon(Icons.check_rounded, size: 17),
                                label: const Text('Save Driver'),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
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
      label: 'FULL NAME',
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
      label: 'PHONE NUMBER',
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
      label: 'LICENSE NUMBER',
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
      label: 'STATUS',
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
    final p = context.stark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: StarkTokens.sectionEyebrowStyle(p.mutedInk)),
        const SizedBox(height: 6),
        child,
      ],
    );
  }
}
