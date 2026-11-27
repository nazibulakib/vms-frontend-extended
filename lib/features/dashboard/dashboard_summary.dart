import 'package:vms_frontend/features/vehicles/vehicle_document.dart';

class BreakdownItem {
  const BreakdownItem({required this.label, required this.count});

  factory BreakdownItem.fromJson(Map<String, dynamic> json) {
    return BreakdownItem(
      label: json['label'] as String,
      count: (json['count'] as num).toInt(),
    );
  }

  final String label;
  final int count;
}

class AttentionDocumentItem {
  const AttentionDocumentItem({
    required this.documentId,
    required this.vehicleId,
    required this.vehicleNumber,
    required this.documentType,
    required this.originalFilename,
    required this.expiryDate,
    required this.expiryStatus,
    this.daysUntilExpiry,
  });

  factory AttentionDocumentItem.fromJson(Map<String, dynamic> json) {
    return AttentionDocumentItem(
      documentId: json['documentId'].toString(),
      vehicleId: json['vehicleId'].toString(),
      vehicleNumber: json['vehicleNumber'] as String,
      documentType: DocumentTypeInfo.fromApi(json['documentType'] as String),
      originalFilename: json['originalFilename'] as String,
      expiryDate: DateTime.parse(json['expiryDate'] as String),
      expiryStatus: DocumentExpiryStatusInfo.fromApi(
        json['expiryStatus'] as String,
      ),
      daysUntilExpiry: (json['daysUntilExpiry'] as num?)?.toInt(),
    );
  }

  final String documentId;
  final String vehicleId;
  final String vehicleNumber;
  final DocumentType documentType;
  final String originalFilename;
  final DateTime expiryDate;
  final DocumentExpiryStatus expiryStatus;
  final int? daysUntilExpiry;
}

class RecentMaintenanceItem {
  const RecentMaintenanceItem({
    required this.id,
    required this.vehicleId,
    required this.vehicleNumber,
    required this.serviceDate,
    required this.maintenanceType,
    required this.cost,
    required this.vendor,
  });

  factory RecentMaintenanceItem.fromJson(Map<String, dynamic> json) {
    return RecentMaintenanceItem(
      id: json['id'].toString(),
      vehicleId: json['vehicleId'].toString(),
      vehicleNumber: json['vehicleNumber'] as String,
      serviceDate: DateTime.parse(json['serviceDate'] as String),
      maintenanceType: json['maintenanceType'] as String,
      cost: (json['cost'] as num).toDouble(),
      vendor: json['vendor'] as String,
    );
  }

  final String id;
  final String vehicleId;
  final String vehicleNumber;
  final DateTime serviceDate;
  final String maintenanceType;
  final double cost;
  final String vendor;
}

class DashboardSummary {
  const DashboardSummary({
    required this.totalVehicles,
    required this.activeVehicles,
    required this.maintenanceVehicles,
    required this.inactiveVehicles,
    required this.assignedVehicles,
    required this.unassignedVehicles,
    required this.totalDrivers,
    required this.activeDrivers,
    required this.assignedDrivers,
    required this.expiringSoonDays,
    required this.expiredDocumentsCount,
    required this.expiringSoonDocumentsCount,
    required this.vehiclesWithExpiredDocsCount,
    required this.vehiclesWithExpiringSoonDocsCount,
    required this.totalMaintenanceRecords,
    required this.totalMaintenanceCost,
    required this.maintenanceCountLast30Days,
    required this.maintenanceCostLast30Days,
    required this.vehiclesByType,
    required this.vehiclesByCompany,
    required this.attentionDocuments,
    required this.recentMaintenance,
  });

  factory DashboardSummary.fromJson(Map<String, dynamic> json) {
    return DashboardSummary(
      totalVehicles: (json['totalVehicles'] as num).toInt(),
      activeVehicles: (json['activeVehicles'] as num).toInt(),
      maintenanceVehicles: (json['maintenanceVehicles'] as num).toInt(),
      inactiveVehicles: (json['inactiveVehicles'] as num).toInt(),
      assignedVehicles: (json['assignedVehicles'] as num).toInt(),
      unassignedVehicles: (json['unassignedVehicles'] as num).toInt(),
      totalDrivers: (json['totalDrivers'] as num).toInt(),
      activeDrivers: (json['activeDrivers'] as num).toInt(),
      assignedDrivers: (json['assignedDrivers'] as num).toInt(),
      expiringSoonDays: (json['expiringSoonDays'] as num).toInt(),
      expiredDocumentsCount: (json['expiredDocumentsCount'] as num).toInt(),
      expiringSoonDocumentsCount:
          (json['expiringSoonDocumentsCount'] as num).toInt(),
      vehiclesWithExpiredDocsCount:
          (json['vehiclesWithExpiredDocsCount'] as num).toInt(),
      vehiclesWithExpiringSoonDocsCount:
          (json['vehiclesWithExpiringSoonDocsCount'] as num).toInt(),
      totalMaintenanceRecords:
          (json['totalMaintenanceRecords'] as num).toInt(),
      totalMaintenanceCost:
          (json['totalMaintenanceCost'] as num).toDouble(),
      maintenanceCountLast30Days:
          (json['maintenanceCountLast30Days'] as num).toInt(),
      maintenanceCostLast30Days:
          (json['maintenanceCostLast30Days'] as num).toDouble(),
      vehiclesByType: (json['vehiclesByType'] as List<dynamic>? ?? [])
          .map((e) => BreakdownItem.fromJson(e as Map<String, dynamic>))
          .toList(growable: false),
      vehiclesByCompany: (json['vehiclesByCompany'] as List<dynamic>? ?? [])
          .map((e) => BreakdownItem.fromJson(e as Map<String, dynamic>))
          .toList(growable: false),
      attentionDocuments: (json['attentionDocuments'] as List<dynamic>? ?? [])
          .map((e) => AttentionDocumentItem.fromJson(e as Map<String, dynamic>))
          .toList(growable: false),
      recentMaintenance: (json['recentMaintenance'] as List<dynamic>? ?? [])
          .map((e) => RecentMaintenanceItem.fromJson(e as Map<String, dynamic>))
          .toList(growable: false),
    );
  }

  final int totalVehicles;
  final int activeVehicles;
  final int maintenanceVehicles;
  final int inactiveVehicles;
  final int assignedVehicles;
  final int unassignedVehicles;
  final int totalDrivers;
  final int activeDrivers;
  final int assignedDrivers;
  final int expiringSoonDays;
  final int expiredDocumentsCount;
  final int expiringSoonDocumentsCount;
  final int vehiclesWithExpiredDocsCount;
  final int vehiclesWithExpiringSoonDocsCount;
  final int totalMaintenanceRecords;
  final double totalMaintenanceCost;
  final int maintenanceCountLast30Days;
  final double maintenanceCostLast30Days;
  final List<BreakdownItem> vehiclesByType;
  final List<BreakdownItem> vehiclesByCompany;
  final List<AttentionDocumentItem> attentionDocuments;
  final List<RecentMaintenanceItem> recentMaintenance;
}
