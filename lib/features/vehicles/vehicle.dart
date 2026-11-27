import 'package:vms_frontend/core/constants/app_constants.dart';

enum VehicleStatus { active, maintenance, inactive }

extension VehicleStatusInfo on VehicleStatus {
  String get apiValue => switch (this) {
    VehicleStatus.active => 'ACTIVE',
    VehicleStatus.maintenance => 'MAINTENANCE',
    VehicleStatus.inactive => 'INACTIVE',
  };

  String get label => switch (this) {
    VehicleStatus.active => 'Active',
    VehicleStatus.maintenance => 'Maintenance',
    VehicleStatus.inactive => 'Inactive',
  };

  static VehicleStatus fromApi(String raw) {
    switch (raw.trim().toUpperCase()) {
      case 'ACTIVE':
        return VehicleStatus.active;
      case 'MAINTENANCE':
      case 'IN MAINTENANCE':
        return VehicleStatus.maintenance;
      case 'INACTIVE':
        return VehicleStatus.inactive;
      default:
        return VehicleStatus.inactive;
    }
  }
}

enum VehicleExpiryStatus { expired, expiringSoon, valid, none }

extension VehicleExpiryStatusInfo on VehicleExpiryStatus {
  String get apiValue => switch (this) {
    VehicleExpiryStatus.expired => 'EXPIRED',
    VehicleExpiryStatus.expiringSoon => 'EXPIRING_SOON',
    VehicleExpiryStatus.valid => 'VALID',
    VehicleExpiryStatus.none => 'NONE',
  };

  String get label => switch (this) {
    VehicleExpiryStatus.expired => 'Expired docs',
    VehicleExpiryStatus.expiringSoon => 'Expiring soon',
    VehicleExpiryStatus.valid => 'Compliant',
    VehicleExpiryStatus.none => 'No documents',
  };

  static VehicleExpiryStatus fromApi(String? raw) {
    switch (raw?.trim().toUpperCase()) {
      case 'EXPIRED':
        return VehicleExpiryStatus.expired;
      case 'EXPIRING_SOON':
        return VehicleExpiryStatus.expiringSoon;
      case 'VALID':
        return VehicleExpiryStatus.valid;
      default:
        return VehicleExpiryStatus.none;
    }
  }
}

class AssignedDriverSummary {
  const AssignedDriverSummary({
    required this.id,
    required this.fullName,
    required this.phone,
    required this.licenseNumber,
    required this.status,
  });

  factory AssignedDriverSummary.fromJson(Map<String, dynamic> json) {
    return AssignedDriverSummary(
      id: json['id'].toString(),
      fullName: json['fullName'] as String,
      phone: json['phone'] as String,
      licenseNumber: json['licenseNumber'] as String,
      status: json['status'] as String,
    );
  }

  final String id;
  final String fullName;
  final String phone;
  final String licenseNumber;
  final String status;
}

class Vehicle {
  const Vehicle({
    required this.id,
    required this.vehicleNumber,
    required this.company,
    required this.type,
    required this.brand,
    required this.model,
    required this.status,
    this.driver,
    this.expiryStatus = 'NONE',
    this.expiredDocumentsCount = 0,
    this.expiringSoonDocumentsCount = 0,
    this.totalDocumentsCount = 0,
    this.maintenanceCount = 0,
    this.totalMaintenanceCost = 0.0,
  });

  factory Vehicle.fromJson(Map<String, dynamic> json) => Vehicle(
    id: json['id'].toString(),
    vehicleNumber: json['vehicleNumber'] as String,
    company: json['company'] as String,
    type: json['type'] as String,
    brand: json['brand'] as String,
    model: json['model'] as String,
    status: json['status'] as String,
    driver: json['driver'] is Map<String, dynamic>
        ? AssignedDriverSummary.fromJson(json['driver'] as Map<String, dynamic>)
        : null,
    expiryStatus: (json['expiryStatus'] as String?) ?? 'NONE',
    expiredDocumentsCount:
        (json['expiredDocumentsCount'] as num?)?.toInt() ?? 0,
    expiringSoonDocumentsCount:
        (json['expiringSoonDocumentsCount'] as num?)?.toInt() ?? 0,
    totalDocumentsCount: (json['totalDocumentsCount'] as num?)?.toInt() ?? 0,
    maintenanceCount: (json['maintenanceCount'] as num?)?.toInt() ?? 0,
    totalMaintenanceCost:
        (json['totalMaintenanceCost'] as num?)?.toDouble() ?? 0.0,
  );

  final String id;
  final String vehicleNumber;
  final String company;
  final String type;
  final String brand;
  final String model;
  final String status;
  final AssignedDriverSummary? driver;
  final String expiryStatus;
  final int expiredDocumentsCount;
  final int expiringSoonDocumentsCount;
  final int totalDocumentsCount;
  final int maintenanceCount;
  final double totalMaintenanceCost;

  VehicleStatus get statusEnum => VehicleStatusInfo.fromApi(status);
  VehicleExpiryStatus get expiryEnum =>
      VehicleExpiryStatusInfo.fromApi(expiryStatus);

  Vehicle copyWith({
    String? id,
    String? vehicleNumber,
    String? company,
    String? type,
    String? brand,
    String? model,
    String? status,
    AssignedDriverSummary? driver,
    bool clearDriver = false,
    String? expiryStatus,
    int? expiredDocumentsCount,
    int? expiringSoonDocumentsCount,
    int? totalDocumentsCount,
    int? maintenanceCount,
    double? totalMaintenanceCost,
  }) {
    return Vehicle(
      id: id ?? this.id,
      vehicleNumber: vehicleNumber ?? this.vehicleNumber,
      company: company ?? this.company,
      type: type ?? this.type,
      brand: brand ?? this.brand,
      model: model ?? this.model,
      status: status ?? this.status,
      driver: clearDriver ? null : (driver ?? this.driver),
      expiryStatus: expiryStatus ?? this.expiryStatus,
      expiredDocumentsCount:
          expiredDocumentsCount ?? this.expiredDocumentsCount,
      expiringSoonDocumentsCount:
          expiringSoonDocumentsCount ?? this.expiringSoonDocumentsCount,
      totalDocumentsCount: totalDocumentsCount ?? this.totalDocumentsCount,
      maintenanceCount: maintenanceCount ?? this.maintenanceCount,
      totalMaintenanceCost: totalMaintenanceCost ?? this.totalMaintenanceCost,
    );
  }
}

class PagedResult<T> {
  const PagedResult({
    required this.items,
    required this.page,
    required this.size,
    required this.totalElements,
    required this.totalPages,
    required this.hasNext,
    required this.hasPrevious,
    required this.sortBy,
    required this.sortDir,
  });

  final List<T> items;
  final int page;
  final int size;
  final int totalElements;
  final int totalPages;
  final bool hasNext;
  final bool hasPrevious;
  final String sortBy;
  final String sortDir;
}

class VehicleQuery {
  const VehicleQuery({
    this.search = '',
    this.status,
    this.expiryStatus,
    this.assigned,
    this.page = AppConstants.defaultPageNumber,
    this.size = AppConstants.defaultPageSize,
    this.sortBy = 'vehicleNumber',
    this.sortDir = 'asc',
  });

  final String search;
  final VehicleStatus? status;
  final VehicleExpiryStatus? expiryStatus;
  final bool? assigned;
  final int page;
  final int size;
  final String sortBy;
  final String sortDir;

  VehicleQuery copyWith({
    String? search,
    VehicleStatus? status,
    bool clearStatus = false,
    VehicleExpiryStatus? expiryStatus,
    bool clearExpiryStatus = false,
    bool? assigned,
    bool clearAssigned = false,
    int? page,
    int? size,
    String? sortBy,
    String? sortDir,
  }) {
    return VehicleQuery(
      search: search ?? this.search,
      status: clearStatus ? null : (status ?? this.status),
      expiryStatus: clearExpiryStatus
          ? null
          : (expiryStatus ?? this.expiryStatus),
      assigned: clearAssigned ? null : (assigned ?? this.assigned),
      page: page ?? this.page,
      size: size ?? this.size,
      sortBy: sortBy ?? this.sortBy,
      sortDir: sortDir ?? this.sortDir,
    );
  }
}
