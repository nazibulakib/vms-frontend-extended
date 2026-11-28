import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:vms_frontend/core/constants/app_constants.dart';
import 'package:vms_frontend/core/theme/app_theme.dart';
import 'package:vms_frontend/core/utils/formatters.dart';
import 'package:vms_frontend/core/utils/web_file_helper.dart';
import 'package:vms_frontend/features/vehicles/data/vehicle_repository.dart';
import 'package:vms_frontend/features/vehicles/vehicle_document.dart';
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
  return showDialog<bool>(
    context: context,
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
  return showDialog<PendingVehicleDocument>(
    context: context,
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
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(document.originalFilename),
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
              document.originalFilename,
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
                onPressed: isBusy ? null : onUpload,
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
                            onPressed: isBusy ? null : () => onView(doc),
                          ),
                          IconButton(
                            tooltip: 'Download document',
                            icon: const Icon(
                              Icons.download_rounded,
                              size: 18,
                              color: AppTheme.ink,
                            ),
                            onPressed: isBusy ? null : () => onDownload(doc),
                          ),
                          IconButton(
                            tooltip: 'Edit document',
                            icon: const Icon(
                              Icons.edit_outlined,
                              size: 18,
                              color: AppTheme.starkBlue,
                            ),
                            onPressed: isBusy ? null : () => onEdit(doc),
                          ),
                          IconButton(
                            tooltip: 'Delete document',
                            icon: const Icon(
                              Icons.delete_outline_rounded,
                              size: 18,
                              color: AppTheme.statusDisconnectedText,
                            ),
                            onPressed: isBusy ? null : () => onDelete(doc),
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
    final title = _isEditingExisting || _isEditingPending
        ? 'Edit Vehicle Document'
        : 'Upload Vehicle Document';
    final submitLabel = _isEditingExisting || _isEditingPending
        ? 'Save Document'
        : _isRemoteMode
        ? 'Upload'
        : 'Attach Document';

    return AlertDialog(
      title: Text(title),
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
                onChanged: _isUploading
                    ? null
                    : (val) {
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
                enabled: !_isUploading,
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
                  _pickedFile != null
                      ? '${_pickedFile!.filename} (${Formatters.fileSize(_pickedFile!.bytes.length)})'
                      : _isEditingExisting
                      ? 'Keep "${widget.existingDocument!.originalFilename}" or choose replacement'
                      : 'Choose File (PDF, PNG, JPG, WEBP • max 10 MB)',
                  overflow: TextOverflow.ellipsis,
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
          onPressed: _isUploading ? null : () => Navigator.pop(context),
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
              : Text(submitLabel),
        ),
      ],
    );
  }
}
