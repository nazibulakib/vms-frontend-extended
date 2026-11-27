enum DocumentType {
  registration,
  taxToken,
  insurance,
  fitnessCertificate,
  other,
}

extension DocumentTypeInfo on DocumentType {
  String get apiValue => switch (this) {
    DocumentType.registration => 'REGISTRATION',
    DocumentType.taxToken => 'TAX_TOKEN',
    DocumentType.insurance => 'INSURANCE',
    DocumentType.fitnessCertificate => 'FITNESS_CERTIFICATE',
    DocumentType.other => 'OTHER',
  };

  String get label => switch (this) {
    DocumentType.registration => 'Registration',
    DocumentType.taxToken => 'Tax Token',
    DocumentType.insurance => 'Insurance',
    DocumentType.fitnessCertificate => 'Fitness Certificate',
    DocumentType.other => 'Other',
  };

  static DocumentType fromApi(String raw) {
    switch (raw.trim().toUpperCase()) {
      case 'REGISTRATION':
        return DocumentType.registration;
      case 'TAX_TOKEN':
        return DocumentType.taxToken;
      case 'INSURANCE':
        return DocumentType.insurance;
      case 'FITNESS_CERTIFICATE':
        return DocumentType.fitnessCertificate;
      default:
        return DocumentType.other;
    }
  }
}

enum DocumentExpiryStatus { expired, expiringSoon, valid, noExpiry }

extension DocumentExpiryStatusInfo on DocumentExpiryStatus {
  static DocumentExpiryStatus fromApi(String raw) {
    switch (raw.trim().toUpperCase()) {
      case 'EXPIRED':
        return DocumentExpiryStatus.expired;
      case 'EXPIRING_SOON':
        return DocumentExpiryStatus.expiringSoon;
      case 'VALID':
        return DocumentExpiryStatus.valid;
      default:
        return DocumentExpiryStatus.noExpiry;
    }
  }
}

class VehicleDocument {
  const VehicleDocument({
    required this.id,
    required this.vehicleId,
    required this.documentType,
    required this.originalFilename,
    required this.contentType,
    required this.fileSize,
    this.expiryDate,
    required this.expiryStatus,
    this.daysUntilExpiry,
    this.notes,
    required this.uploadedAt,
  });

  factory VehicleDocument.fromJson(Map<String, dynamic> json) {
    return VehicleDocument(
      id: json['id'].toString(),
      vehicleId: json['vehicleId'].toString(),
      documentType: DocumentTypeInfo.fromApi(json['documentType'] as String),
      originalFilename: json['originalFilename'] as String,
      contentType: json['contentType'] as String,
      fileSize: (json['fileSize'] as num).toInt(),
      expiryDate: json['expiryDate'] != null
          ? DateTime.parse(json['expiryDate'] as String)
          : null,
      expiryStatus: DocumentExpiryStatusInfo.fromApi(
        json['expiryStatus'] as String,
      ),
      daysUntilExpiry: (json['daysUntilExpiry'] as num?)?.toInt(),
      notes: json['notes'] as String?,
      uploadedAt: DateTime.parse(json['uploadedAt'] as String),
    );
  }

  final String id;
  final String vehicleId;
  final DocumentType documentType;
  final String originalFilename;
  final String contentType;
  final int fileSize;
  final DateTime? expiryDate;
  final DocumentExpiryStatus expiryStatus;
  final int? daysUntilExpiry;
  final String? notes;
  final DateTime uploadedAt;

  bool get isImage => contentType.startsWith('image/');
  bool get isPdf => contentType == 'application/pdf';
}

class VehicleDocumentList {
  const VehicleDocumentList({
    required this.vehicleId,
    required this.expiringSoonDays,
    required this.expiredCount,
    required this.expiringSoonCount,
    required this.validCount,
    required this.noExpiryCount,
    required this.documents,
  });

  factory VehicleDocumentList.fromJson(Map<String, dynamic> json) {
    final docsJson = (json['documents'] as List<dynamic>? ?? []);
    return VehicleDocumentList(
      vehicleId: json['vehicleId'].toString(),
      expiringSoonDays: (json['expiringSoonDays'] as num).toInt(),
      expiredCount: (json['expiredCount'] as num).toInt(),
      expiringSoonCount: (json['expiringSoonCount'] as num).toInt(),
      validCount: (json['validCount'] as num).toInt(),
      noExpiryCount: (json['noExpiryCount'] as num).toInt(),
      documents: docsJson
          .map((item) => VehicleDocument.fromJson(item as Map<String, dynamic>))
          .toList(growable: false),
    );
  }

  final String vehicleId;
  final int expiringSoonDays;
  final int expiredCount;
  final int expiringSoonCount;
  final int validCount;
  final int noExpiryCount;
  final List<VehicleDocument> documents;
}
