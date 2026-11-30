import 'dart:async';

import 'package:flutter/material.dart';
import 'package:vms_frontend/core/theme/app_theme.dart';
import 'package:vms_frontend/core/utils/formatters.dart';
import 'package:vms_frontend/features/vehicles/data/vehicle_api_exception.dart';
import 'package:vms_frontend/features/vehicles/data/vehicle_repository.dart';
import 'package:vms_frontend/features/vehicles/vehicle.dart';
import 'package:vms_frontend/features/vehicles/vehicle_document.dart';
import 'package:vms_frontend/features/vehicles/widgets/vehicle_documents_section.dart';
import 'package:vms_frontend/shared/widgets/confirm_dialog.dart';
import 'package:vms_frontend/shared/widgets/error_view.dart';
import 'package:vms_frontend/shared/widgets/floating_toast.dart';
import 'package:vms_frontend/shared/widgets/motion_kit.dart';
import 'package:vms_frontend/shared/widgets/server_request_progress.dart';
import 'package:vms_frontend/shared/widgets/skeleton_loaders.dart';
import 'package:vms_frontend/shared/widgets/stark_shell_scaffold.dart';

class VehicleFormScreen extends StatefulWidget {
  const VehicleFormScreen({
    super.key,
    this.vehicle,
    this.vehicleRepository,
    required this.onSave,
    this.onDocumentsChanged,
    this.onNavigateToDashboard,
    this.onNavigateToVehicles,
    this.onNavigateToDrivers,
  });

  final Vehicle? vehicle;
  final VehicleRepository? vehicleRepository;
  final Future<Vehicle> Function(Vehicle vehicle) onSave;
  final VoidCallback? onDocumentsChanged;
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

  Vehicle? _createdVehicle;
  final List<PendingVehicleDocument> _pendingDocuments = [];

  VehicleDocumentList? _docList;
  bool _isDocsLoading = false;
  String? _docsError;
  bool _isDocMutating = false;

  bool get _isEditing => widget.vehicle != null;
  Vehicle? get _effectiveVehicle => widget.vehicle ?? _createdVehicle;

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

    if (vehicle != null && widget.vehicleRepository != null) {
      unawaited(_loadDocuments(vehicle.id));
    }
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

  Future<void> _loadDocuments(String vehicleId) async {
    final repo = widget.vehicleRepository;
    if (repo == null) return;
    setState(() {
      _isDocsLoading = true;
      _docsError = null;
    });
    try {
      final list = await repo.listDocuments(vehicleId);
      if (!mounted) return;
      setState(() {
        _docList = list;
        _isDocsLoading = false;
        _isDocMutating = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _docsError = error.toString();
        _isDocsLoading = false;
        _isDocMutating = false;
      });
    }
  }

  String? _required(String? value, String label) {
    if (value == null || value.trim().isEmpty) return 'Enter the $label.';
    return null;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final original = _effectiveVehicle;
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
      final saved = _createdVehicle ?? await widget.onSave(draft);
      if (!mounted) return;
      _createdVehicle = saved;

      final repo = widget.vehicleRepository;
      if (repo != null && _pendingDocuments.isNotEmpty) {
        final queue = List<PendingVehicleDocument>.from(_pendingDocuments);
        for (final doc in queue) {
          await repo.uploadDocument(
            saved.id,
            bytes: doc.bytes,
            filename: doc.filename,
            contentType: doc.contentType,
            documentType: doc.documentType,
            expiryDate: doc.expiryDate,
            notes: doc.notes,
          );
          _pendingDocuments.remove(doc);
        }
        widget.onDocumentsChanged?.call();
      }

      if (mounted) Navigator.of(context).pop(saved);
    } catch (error) {
      if (mounted) {
        final savedAlready = _createdVehicle != null && widget.vehicle == null;
        setState(() {
          _isSaving = false;
          _saveError = savedAlready
              ? 'Vehicle was registered, but a document upload failed: $error'
              : error.toString();
          _saveTimedOut = error is VehicleApiException && error.timedOut;
        });
      }
    }
  }

  Future<void> _addOrEditPendingDocument([int? index]) async {
    final existing = index != null ? _pendingDocuments[index] : null;
    final result = await showPendingDocumentDialog(
      context,
      existingPending: existing,
    );
    if (result == null || !mounted) return;
    setState(() {
      if (index != null) {
        _pendingDocuments[index] = result;
      } else {
        _pendingDocuments.add(result);
      }
    });
  }

  Future<void> _openExistingDocumentDialog([VehicleDocument? existing]) async {
    final vehicle = _effectiveVehicle;
    final repo = widget.vehicleRepository;
    if (vehicle == null || repo == null) return;
    final saved = await showExistingDocumentDialog(
      context,
      vehicleId: vehicle.id,
      vehicleRepository: repo,
      existingDocument: existing,
    );
    if (saved == true && mounted) {
      await _loadDocuments(vehicle.id);
      widget.onDocumentsChanged?.call();
      if (!mounted) return;
      FloatingToast.success(
        context,
        existing == null ? 'Document uploaded.' : 'Document updated.',
      );
    }
  }

  Future<void> _viewOrDownloadExisting(
    VehicleDocument doc, {
    required bool forceDownload,
  }) async {
    final vehicle = _effectiveVehicle;
    final repo = widget.vehicleRepository;
    if (vehicle == null || repo == null) return;
    setState(() => _isDocMutating = true);
    try {
      await viewOrDownloadVehicleDocument(
        context,
        vehicleRepository: repo,
        vehicleId: vehicle.id,
        document: doc,
        forceDownload: forceDownload,
      );
      if (!mounted) return;
      setState(() => _isDocMutating = false);
    } catch (error) {
      if (!mounted) return;
      setState(() => _isDocMutating = false);
      FloatingToast.error(context, error.toString());
    }
  }

  Future<void> _deleteExistingDocument(VehicleDocument doc) async {
    final vehicle = _effectiveVehicle;
    final repo = widget.vehicleRepository;
    if (vehicle == null || repo == null) return;
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete document?',
      message:
          'Permanently delete ${doc.originalFilename} (${doc.documentType.label})?',
      confirmLabel: 'Delete document',
    );
    if (!confirmed || !mounted) return;

    setState(() => _isDocMutating = true);
    try {
      await repo.deleteDocument(vehicle.id, doc.id);
      if (!mounted) return;
      await _loadDocuments(vehicle.id);
      widget.onDocumentsChanged?.call();
      if (!mounted) return;
      FloatingToast.info(context, 'Document deleted.');
    } catch (error) {
      if (!mounted) return;
      setState(() => _isDocMutating = false);
      FloatingToast.error(context, error.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.stark;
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
        StaggeredEntrance(
          delayMs: 0,
          child: ResponsivePageHeader(
            title: _isEditing ? 'Edit Vehicle' : 'Register Vehicle',
            subtitle: _isEditing
                ? 'Update fleet vehicle specifications and compliance documents.'
                : 'Add a new fleet asset and optionally attach compliance documents.',
            onBack: () => Navigator.of(context).pop(_createdVehicle),
            backTooltip: 'Back to vehicle list',
          ),
        ),
        const SizedBox(height: 18),
        StaggeredEntrance(
          delayMs: 50,
          child: StarkSurfaceCard(
            padding: EdgeInsets.all(width < 600 ? 18 : 26),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SectionCardHeader(
                    icon: Icons.directions_car_outlined,
                    title: 'Vehicle Information',
                    subtitle: 'Registration number, model, company, and status',
                  ),
                  const SizedBox(height: 20),
                  _FieldLabel(
                    label: 'VEHICLE NUMBER',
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
                    label: 'STATUS',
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
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 20),
        StaggeredEntrance(delayMs: 100, child: _buildDocumentsSection()),
        const SizedBox(height: 20),
        AnimatedSize(
          duration: StarkTokens.standardDuration,
          curve: StarkTokens.easeOut,
          child: _saveError != null
              ? Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: p.dangerBg,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: p.dangerBorder),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _saveError!,
                        style: TextStyle(color: p.danger, fontSize: 12.5),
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
                )
              : const SizedBox.shrink(),
        ),
        if (_isSaving) ...[
          const ServerRequestProgress(),
          const SizedBox(height: 16),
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
    );

    return StarkShellScaffold(
      selectedTabIndex: 1,
      headerTitle: _isEditing ? 'Vehicles / Update' : 'Vehicles / New Asset',
      body: formContent,
      backLabel: 'Back to fleet',
      onBack: () => Navigator.of(context).pop(_createdVehicle),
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

  Widget _buildDocumentsSection() {
    final p = context.stark;
    final effectiveVehicle = _effectiveVehicle;
    if (effectiveVehicle != null && widget.vehicleRepository != null) {
      if (_isDocsLoading && _docList == null) {
        return const StarkSurfaceCard(
          padding: EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SkeletonBox(width: 210, height: 18, radius: 6),
              SizedBox(height: 14),
              SkeletonBox(height: 58, radius: 10),
              SizedBox(height: 10),
              SkeletonBox(height: 58, radius: 10),
            ],
          ),
        );
      }
      if (_docsError != null && _docList == null) {
        return StarkSurfaceCard(
          child: ErrorView(
            title: 'Could not load documents',
            message: _docsError!,
            onRetry: () => _loadDocuments(effectiveVehicle.id),
          ),
        );
      }
      if (_docList != null) {
        return VehicleDocumentsCard(
          docList: _docList!,
          isBusy: _isDocMutating || _isSaving,
          onUpload: () => unawaited(_openExistingDocumentDialog()),
          onView: (doc) => unawaited(
            _viewOrDownloadExisting(doc, forceDownload: false),
          ),
          onDownload: (doc) => unawaited(
            _viewOrDownloadExisting(doc, forceDownload: true),
          ),
          onEdit: (doc) => unawaited(_openExistingDocumentDialog(doc)),
          onDelete: (doc) => unawaited(_deleteExistingDocument(doc)),
        );
      }
    }

    return StarkSurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionCardHeader(
            icon: Icons.description_outlined,
            title: 'Vehicle Documents (${_pendingDocuments.length})',
            subtitle: 'Queued uploads submitted alongside registration',
            trailing: OutlinedButton.icon(
              onPressed: _isSaving
                  ? null
                  : () => unawaited(_addOrEditPendingDocument()),
              icon: const Icon(Icons.upload_file_rounded, size: 16),
              label: const Text('Add Document'),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Optional: attach registration, tax token, insurance, or fitness documents now. They will upload when you click Save.',
            style: TextStyle(color: p.mutedInk, fontSize: 12.5),
          ),
          const SizedBox(height: 14),
          Divider(color: p.borderSubtle, height: 1),
          if (_pendingDocuments.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Center(
                child: Text(
                  'No documents queued yet.',
                  style: TextStyle(color: p.mutedInk, fontSize: 13),
                ),
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Column(
                children: [
                  for (var i = 0; i < _pendingDocuments.length; i++)
                    Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(12),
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
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: p.primarySoft,
                              borderRadius: BorderRadius.circular(9),
                              border: Border.all(color: p.primaryBorder),
                            ),
                            child: Icon(
                              _pendingDocuments[i].contentType ==
                                      'application/pdf'
                                  ? Icons.picture_as_pdf_outlined
                                  : Icons.image_outlined,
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
                                  _pendingDocuments[i].documentType.label,
                                  style: StarkTokens.displayStyle(
                                    color: p.ink,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13.5,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: p.surface,
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(color: p.borderSubtle),
                                  ),
                                  child: Text(
                                    '${_pendingDocuments[i].filename} • ${Formatters.fileSize(_pendingDocuments[i].bytes.length)}',
                                    style: StarkTokens.monoStyle(
                                      color: p.mutedInk,
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                                if (_pendingDocuments[i].expiryDate != null)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 4),
                                    child: Text(
                                      'Expiry Date: ${Formatters.displayDate(_pendingDocuments[i].expiryDate)}',
                                      style: TextStyle(
                                        color: p.ink,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w500,
                                        fontFeatures: const [
                                          FontFeature.tabularFigures(),
                                        ],
                                      ),
                                    ),
                                  ),
                                if (_pendingDocuments[i].notes != null &&
                                    _pendingDocuments[i].notes!.isNotEmpty)
                                  Text(
                                    _pendingDocuments[i].notes!,
                                    style: TextStyle(
                                      color: p.subtleInk,
                                      fontSize: 12,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'Edit document',
                            icon: Icon(
                              Icons.edit_outlined,
                              size: 17,
                              color: p.primary,
                            ),
                            onPressed: _isSaving
                                ? null
                                : () => unawaited(_addOrEditPendingDocument(i)),
                            visualDensity: VisualDensity.compact,
                          ),
                          IconButton(
                            tooltip: 'Remove document',
                            icon: Icon(
                              Icons.delete_outline_rounded,
                              size: 17,
                              color: p.danger,
                            ),
                            onPressed: _isSaving
                                ? null
                                : () => setState(
                                    () => _pendingDocuments.removeAt(i),
                                  ),
                            visualDensity: VisualDensity.compact,
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildTypeField(List<String> vehicleTypes) {
    return _FieldLabel(
      label: 'TYPE',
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
      label: 'BRAND',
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
      label: 'MODEL',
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
      label: 'COMPANY',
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
