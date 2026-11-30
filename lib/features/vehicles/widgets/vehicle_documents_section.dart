import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:vms_frontend/core/constants/app_constants.dart';
import 'package:vms_frontend/core/theme/app_theme.dart';
import 'package:vms_frontend/core/utils/formatters.dart';
import 'package:vms_frontend/core/utils/web_file_helper.dart';
import 'package:vms_frontend/features/vehicles/data/vehicle_repository.dart';
import 'package:vms_frontend/features/vehicles/vehicle_document.dart';
import 'package:vms_frontend/shared/widgets/motion_kit.dart';
import 'package:vms_frontend/shared/widgets/status_badge.dart';

class PendingVehicleDocument {
  const PendingVehicleDocument({
    required this.bytes,
    required this.filename,
    required this.contentType,
    required this.documentType,
    this.expiryDate,
    this.notes,
  });

  final Uint8List bytes;
  final String filename;
  final String contentType;
  final DocumentType documentType;
  final DateTime? expiryDate;
  final String? notes;
}

Future<bool?> showExistingDocumentDialog(
  BuildContext context, {
  required String vehicleId,
  required VehicleRepository vehicleRepository,
  VehicleDocument? existingDocument,
}) {
  return showScaledDialog<bool>(
    context: context,
    barrierLabel: 'Close document dialog',
    builder: (_) => _DocumentFormDialog(
      vehicleId: vehicleId,
      vehicleRepository: vehicleRepository,
      existingDocument: existingDocument,
    ),
  );
}

Future<PendingVehicleDocument?> showPendingDocumentDialog(
  BuildContext context, {
  PendingVehicleDocument? existingPending,
}) {
  return showScaledDialog<PendingVehicleDocument>(
    context: context,
    barrierLabel: 'Close document dialog',
    builder: (_) => _DocumentFormDialog(existingPending: existingPending),
  );
}

Future<void> viewOrDownloadVehicleDocument(
  BuildContext context, {
  required VehicleRepository vehicleRepository,
  required String vehicleId,
  required VehicleDocument document,
  required bool forceDownload,
}) async {
  final file = await vehicleRepository.downloadDocumentBytes(
    vehicleId,
    document.id,
    download: forceDownload,
  );
  if (!context.mounted) return;
  if (forceDownload) {
    triggerBytesDownload(
      file.bytes,
      document.originalFilename,
      file.contentType,
    );
    return;
  }
  if (document.isImage) {
    await showScaledDialog<void>(
      context: context,
      barrierLabel: 'Close document preview',
      builder: (dialogContext) {
        final p = dialogContext.stark;
        return Dialog(
          backgroundColor: p.surface,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(StarkTokens.radiusDialog),
            side: BorderSide(color: p.border),
          ),
          clipBehavior: Clip.antiAlias,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 740, maxHeight: 600),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.fromLTRB(20, 14, 14, 14),
                  decoration: BoxDecoration(
                    color: p.surfaceNested,
                    border: Border(bottom: BorderSide(color: p.borderSubtle)),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.image_outlined, size: 18, color: p.primary),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          document.originalFilename,
                          overflow: TextOverflow.ellipsis,
                          style: StarkTokens.displayStyle(
                            color: p.ink,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Close preview',
                        onPressed: () => Navigator.pop(dialogContext),
                        icon: Icon(
                          Icons.close_rounded,
                          size: 18,
                          color: p.mutedInk,
                        ),
                      ),
                    ],
                  ),
                ),
                Flexible(
                  child: Container(
                    color: p.canvas,
                    padding: const EdgeInsets.all(16),
                    child: InteractiveViewer(
                      child: Image.memory(file.bytes, fit: BoxFit.contain),
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
                  decoration: BoxDecoration(
                    color: p.surfaceNested,
                    border: Border(top: BorderSide(color: p.borderSubtle)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      OutlinedButton.icon(
                        onPressed: () => triggerBytesDownload(
                          file.bytes,
                          document.originalFilename,
                          file.contentType,
                        ),
                        icon: const Icon(Icons.download_rounded, size: 16),
                        label: const Text('Download'),
                      ),
                      const SizedBox(width: 10),
                      FilledButton(
                        onPressed: () => Navigator.pop(dialogContext),
                        child: const Text('Close'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
    return;
  }

  openBytesInNewTab(file.bytes, file.contentType);
}

class VehicleDocumentsCard extends StatelessWidget {
  const VehicleDocumentsCard({
    super.key,
    required this.docList,
    required this.isBusy,
    required this.onUpload,
    required this.onView,
    required this.onDownload,
    required this.onEdit,
    required this.onDelete,
  });

  final VehicleDocumentList docList;
  final bool isBusy;
  final VoidCallback onUpload;
  final ValueChanged<VehicleDocument> onView;
  final ValueChanged<VehicleDocument> onDownload;
  final ValueChanged<VehicleDocument> onEdit;
  final ValueChanged<VehicleDocument> onDelete;

  @override
  Widget build(BuildContext context) {
    final p = context.stark;
    return StarkSurfaceCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionCardHeader(
            icon: Icons.description_outlined,
            title: 'Vehicle Documents (${docList.documents.length})',
            subtitle: 'Compliance files and expiry tracking',
            trailing: FilledButton.icon(
              onPressed: isBusy ? null : onUpload,
              icon: const Icon(Icons.upload_file_rounded, size: 16),
              label: const Text('Upload Document'),
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              StatusPill(
                label: 'Expired: ${docList.expiredCount}',
                backgroundColor: docList.expiredCount > 0
                    ? p.dangerBg
                    : p.neutralBg,
                textColor: docList.expiredCount > 0 ? p.danger : p.neutral,
                borderColor: docList.expiredCount > 0
                    ? p.dangerBorder
                    : p.neutralBorder,
                showDot: docList.expiredCount > 0,
                pulse: docList.expiredCount > 0,
              ),
              StatusPill(
                label:
                    'Expiring (≤${docList.expiringSoonDays}d): ${docList.expiringSoonCount}',
                backgroundColor: docList.expiringSoonCount > 0
                    ? p.warningBg
                    : p.neutralBg,
                textColor: docList.expiringSoonCount > 0
                    ? p.warning
                    : p.neutral,
                borderColor: docList.expiringSoonCount > 0
                    ? p.warningBorder
                    : p.neutralBorder,
              ),
              StatusPill(
                label: 'Valid: ${docList.validCount}',
                backgroundColor: p.successBg,
                textColor: p.success,
                borderColor: p.successBorder,
              ),
              StatusPill(
                label: 'No expiry: ${docList.noExpiryCount}',
                backgroundColor: p.neutralBg,
                textColor: p.neutral,
                borderColor: p.neutralBorder,
              ),
            ],
          ),
          const SizedBox(height: 14),
          Divider(color: p.borderSubtle, height: 1),
          if (docList.documents.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 30),
              child: Center(
                child: Column(
                  children: [
                    Icon(
                      Icons.folder_open_rounded,
                      size: 26,
                      color: p.subtleInk,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'No documents uploaded for this vehicle yet.',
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
                children: docList.documents.map((doc) {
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
                            color: p.primarySoft,
                            borderRadius: BorderRadius.circular(9),
                            border: Border.all(color: p.primaryBorder),
                          ),
                          child: Icon(
                            doc.isPdf
                                ? Icons.picture_as_pdf_outlined
                                : Icons.image_outlined,
                            size: 19,
                            color: p.primary,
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
                                    style: StarkTokens.displayStyle(
                                      color: p.ink,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13.5,
                                    ),
                                  ),
                                  DocumentExpiryBadge(
                                    status: doc.expiryStatus,
                                    daysUntilExpiry: doc.daysUntilExpiry,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 5),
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
                                  '${doc.originalFilename} • ${Formatters.fileSize(doc.fileSize)}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: StarkTokens.monoStyle(
                                    color: p.mutedInk,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Uploaded ${Formatters.displayDateTime(doc.uploadedAt)}'
                                '${doc.expiryDate != null ? ' • Expires ${Formatters.displayDate(doc.expiryDate)}' : ''}',
                                style: TextStyle(
                                  color: p.subtleInk,
                                  fontSize: 11.5,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                              if (doc.notes != null && doc.notes!.isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(top: 4),
                                  child: Text(
                                    doc.notes!,
                                    style: TextStyle(
                                      color: p.mutedInk,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 6),
                        Wrap(
                          spacing: 2,
                          children: [
                            IconButton(
                              tooltip: 'View document',
                              icon: Icon(
                                Icons.visibility_outlined,
                                size: 17,
                                color: p.primary,
                              ),
                              onPressed: isBusy ? null : () => onView(doc),
                              visualDensity: VisualDensity.compact,
                            ),
                            IconButton(
                              tooltip: 'Download document',
                              icon: Icon(
                                Icons.download_rounded,
                                size: 17,
                                color: p.ink,
                              ),
                              onPressed: isBusy ? null : () => onDownload(doc),
                              visualDensity: VisualDensity.compact,
                            ),
                            IconButton(
                              tooltip: 'Edit document',
                              icon: Icon(
                                Icons.edit_outlined,
                                size: 17,
                                color: p.primary,
                              ),
                              onPressed: isBusy ? null : () => onEdit(doc),
                              visualDensity: VisualDensity.compact,
                            ),
                            IconButton(
                              tooltip: 'Delete document',
                              icon: Icon(
                                Icons.delete_outline_rounded,
                                size: 17,
                                color: p.danger,
                              ),
                              onPressed: isBusy ? null : () => onDelete(doc),
                              visualDensity: VisualDensity.compact,
                            ),
                          ],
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

class _DocumentFormDialog extends StatefulWidget {
  const _DocumentFormDialog({
    this.vehicleId,
    this.vehicleRepository,
    this.existingDocument,
    this.existingPending,
  });

  final String? vehicleId;
  final VehicleRepository? vehicleRepository;
  final VehicleDocument? existingDocument;
  final PendingVehicleDocument? existingPending;

  @override
  State<_DocumentFormDialog> createState() => _DocumentFormDialogState();
}

class _DocumentFormDialogState extends State<_DocumentFormDialog> {
  late DocumentType _documentType;
  DateTime? _expiryDate;
  late final TextEditingController _notesController;
  PickedDocumentFile? _pickedFile;
  String? _error;
  bool _isUploading = false;

  bool get _isEditingExisting => widget.existingDocument != null;
  bool get _isEditingPending => widget.existingPending != null;
  bool get _isRemoteMode =>
      widget.vehicleId != null && widget.vehicleRepository != null;

  @override
  void initState() {
    super.initState();
    final existingDoc = widget.existingDocument;
    final pendingDoc = widget.existingPending;
    if (existingDoc != null) {
      _documentType = existingDoc.documentType;
      _expiryDate = existingDoc.expiryDate;
      _notesController = TextEditingController(text: existingDoc.notes ?? '');
    } else if (pendingDoc != null) {
      _documentType = pendingDoc.documentType;
      _expiryDate = pendingDoc.expiryDate;
      _notesController = TextEditingController(text: pendingDoc.notes ?? '');
      _pickedFile = PickedDocumentFile(
        filename: pendingDoc.filename,
        bytes: pendingDoc.bytes,
        contentType: pendingDoc.contentType,
      );
    } else {
      _documentType = DocumentType.registration;
      _notesController = TextEditingController();
    }
  }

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
      });
      return;
    }
    if (file.bytes.isEmpty) {
      setState(() {
        _error = 'The selected file is empty.';
      });
      return;
    }
    if (file.bytes.length > AppConstants.maxDocumentSizeBytes) {
      setState(() {
        _error = 'File exceeds the 10 MB maximum upload size.';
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
    if (!_isRemoteMode) {
      if (_pickedFile == null) {
        setState(() => _error = 'Choose a PDF or image file to attach.');
        return;
      }
      Navigator.pop(
        context,
        PendingVehicleDocument(
          bytes: _pickedFile!.bytes,
          filename: _pickedFile!.filename,
          contentType: _pickedFile!.contentType,
          documentType: _documentType,
          expiryDate: _expiryDate,
          notes: _notesController.text.trim().isEmpty
              ? null
              : _notesController.text.trim(),
        ),
      );
      return;
    }

    if (_pickedFile == null && !_isEditingExisting) {
      setState(() => _error = 'Choose a PDF or image file to upload.');
      return;
    }

    setState(() {
      _isUploading = true;
      _error = null;
    });

    try {
      final repo = widget.vehicleRepository!;
      final vehicleId = widget.vehicleId!;
      final existing = widget.existingDocument;

      Uint8List bytes;
      String filename;
      String contentType;

      if (_pickedFile != null) {
        bytes = _pickedFile!.bytes;
        filename = _pickedFile!.filename;
        contentType = _pickedFile!.contentType;
      } else {
        final downloaded = await repo.downloadDocumentBytes(
          vehicleId,
          existing!.id,
          download: true,
        );
        bytes = downloaded.bytes;
        filename = existing.originalFilename;
        contentType = existing.contentType;
      }

      await repo.uploadDocument(
        vehicleId,
        bytes: bytes,
        filename: filename,
        contentType: contentType,
        documentType: _documentType,
        expiryDate: _expiryDate,
        notes: _notesController.text,
      );

      if (existing != null) {
        await repo.deleteDocument(vehicleId, existing.id);
      }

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
    final p = context.stark;
    final title = _isEditingExisting || _isEditingPending
        ? 'Edit Vehicle Document'
        : 'Upload Vehicle Document';
    final submitLabel = _isEditingExisting || _isEditingPending
        ? 'Save Document'
        : _isRemoteMode
        ? 'Upload'
        : 'Attach Document';

    return Dialog(
      backgroundColor: p.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(StarkTokens.radiusDialog),
        side: BorderSide(color: p.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 468, maxHeight: 650),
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
                      color: p.primarySoft,
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Icon(
                      Icons.upload_file_rounded,
                      size: 18,
                      color: p.primary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      title,
                      style: StarkTokens.displayStyle(
                        color: p.ink,
                        fontSize: 16.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close',
                    onPressed: _isUploading
                        ? null
                        : () => Navigator.pop(context),
                    icon: Icon(Icons.close_rounded, size: 18, color: p.mutedInk),
                  ),
                ],
              ),
            ),

            // Scrollable Form Body
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    DropdownButtonFormField<DocumentType>(
                      initialValue: _documentType,
                      decoration: const InputDecoration(
                        labelText: 'Document Type',
                      ),
                      items: DocumentType.values
                          .map(
                            (t) =>
                                DropdownMenuItem(value: t, child: Text(t.label)),
                          )
                          .toList(),
                      onChanged: _isUploading
                          ? null
                          : (val) {
                              if (val != null) {
                                setState(() => _documentType = val);
                              }
                            },
                    ),
                    const SizedBox(height: 16),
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
                          const SizedBox(width: 8),
                          IconButton.outlined(
                            tooltip: 'Clear expiry date',
                            onPressed: _isUploading
                                ? null
                                : () => setState(() => _expiryDate = null),
                            icon: const Icon(Icons.clear_rounded, size: 17),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _notesController,
                      enabled: !_isUploading,
                      maxLines: 2,
                      maxLength: 500,
                      decoration: const InputDecoration(
                        labelText: 'Notes (Optional)',
                        hintText: 'Policy number, issuing authority, etc.',
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Dropzone-style File Upload Card
                    InkWell(
                      onTap: _isUploading ? null : _pickFile,
                      borderRadius: BorderRadius.circular(
                        StarkTokens.radiusNested,
                      ),
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: _pickedFile != null
                              ? p.primarySoft
                              : p.surfaceNested,
                          borderRadius: BorderRadius.circular(
                            StarkTokens.radiusNested,
                          ),
                          border: Border.all(
                            color: _pickedFile != null
                                ? p.primaryBorder
                                : p.border,
                          ),
                        ),
                        child: Column(
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: p.surface,
                                shape: BoxShape.circle,
                                border: Border.all(color: p.border),
                              ),
                              child: Icon(
                                _pickedFile != null
                                    ? Icons.check_circle_outline_rounded
                                    : Icons.cloud_upload_outlined,
                                size: 20,
                                color: _pickedFile != null
                                    ? p.primary
                                    : p.mutedInk,
                              ),
                            ),
                            const SizedBox(height: 10),
                            if (_pickedFile != null)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: p.surface,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(color: p.primaryBorder),
                                ),
                                child: Text(
                                  '${_pickedFile!.filename} (${Formatters.fileSize(_pickedFile!.bytes.length)})',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: StarkTokens.monoStyle(
                                    color: p.primary,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              )
                            else if (_isEditingExisting)
                              Text(
                                'Keep "${widget.existingDocument!.originalFilename}" or click to replace',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: p.ink,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              )
                            else ...[
                              Text(
                                'Click to select vehicle document',
                                style: TextStyle(
                                  color: p.ink,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                'PDF, PNG, JPG, or WEBP • Maximum 10 MB',
                                style: TextStyle(
                                  color: p.subtleInk,
                                  fontSize: 11.5,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),

                    AnimatedSize(
                      duration: StarkTokens.standardDuration,
                      curve: StarkTokens.easeOut,
                      child: _error != null
                          ? Container(
                              margin: const EdgeInsets.only(top: 12),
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
                    onPressed: _isUploading
                        ? null
                        : () => Navigator.pop(context),
                    child: const Text('Cancel'),
                  ),
                  const SizedBox(width: 10),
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
                        : Text(submitLabel),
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
