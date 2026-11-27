class MaintenanceRecord {
  const MaintenanceRecord({
    required this.id,
    required this.vehicleId,
    required this.serviceDate,
    required this.maintenanceType,
    required this.cost,
    required this.vendor,
    this.notes,
    required this.createdAt,
  });

  factory MaintenanceRecord.fromJson(Map<String, dynamic> json) {
    return MaintenanceRecord(
      id: json['id'].toString(),
      vehicleId: json['vehicleId'].toString(),
      serviceDate: DateTime.parse(json['serviceDate'] as String),
      maintenanceType: json['maintenanceType'] as String,
      cost: (json['cost'] as num).toDouble(),
      vendor: json['vendor'] as String,
      notes: json['notes'] as String?,
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }

  final String id;
  final String vehicleId;
  final DateTime serviceDate;
  final String maintenanceType;
  final double cost;
  final String vendor;
  final String? notes;
  final DateTime createdAt;
}

class MaintenanceHistory {
  const MaintenanceHistory({
    required this.vehicleId,
    required this.totalRecords,
    required this.totalCost,
    this.latestServiceDate,
    required this.records,
  });

  factory MaintenanceHistory.fromJson(Map<String, dynamic> json) {
    final recordsJson = json['records'] as List<dynamic>? ?? [];
    return MaintenanceHistory(
      vehicleId: json['vehicleId'].toString(),
      totalRecords: (json['totalRecords'] as num).toInt(),
      totalCost: (json['totalCost'] as num).toDouble(),
      latestServiceDate: json['latestServiceDate'] != null
          ? DateTime.parse(json['latestServiceDate'] as String)
          : null,
      records: recordsJson
          .map(
            (item) => MaintenanceRecord.fromJson(item as Map<String, dynamic>),
          )
          .toList(growable: false),
    );
  }

  final String vehicleId;
  final int totalRecords;
  final double totalCost;
  final DateTime? latestServiceDate;
  final List<MaintenanceRecord> records;
}
