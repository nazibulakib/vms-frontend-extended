import 'package:vms_frontend/core/constants/app_constants.dart';

enum DriverStatus { active, inactive }

extension DriverStatusInfo on DriverStatus {
  String get apiValue => switch (this) {
    DriverStatus.active => 'ACTIVE',
    DriverStatus.inactive => 'INACTIVE',
  };

  String get label => switch (this) {
    DriverStatus.active => 'Active',
    DriverStatus.inactive => 'Inactive',
  };

  static DriverStatus fromApi(String raw) {
    return raw.trim().toUpperCase() == 'ACTIVE'
        ? DriverStatus.active
        : DriverStatus.inactive;
  }
}

class AssignedVehicleSummary {
  const AssignedVehicleSummary({
    required this.id,
    required this.vehicleNumber,
    required this.brand,
    required this.model,
    required this.status,
  });

  factory AssignedVehicleSummary.fromJson(Map<String, dynamic> json) {
    return AssignedVehicleSummary(
      id: json['id'].toString(),
      vehicleNumber: json['vehicleNumber'] as String,
      brand: json['brand'] as String,
      model: json['model'] as String,
      status: json['status'] as String,
    );
  }

  final String id;
  final String vehicleNumber;
  final String brand;
  final String model;
  final String status;
}

class Driver {
  const Driver({
    required this.id,
    required this.fullName,
    required this.phone,
    required this.licenseNumber,
    this.licenseExpiryDate,
    required this.status,
    this.notes,
    this.assignedVehicle,
  });

  factory Driver.fromJson(Map<String, dynamic> json) {
    return Driver(
      id: json['id'].toString(),
      fullName: json['fullName'] as String,
      phone: json['phone'] as String,
      licenseNumber: json['licenseNumber'] as String,
      licenseExpiryDate: json['licenseExpiryDate'] != null
          ? DateTime.parse(json['licenseExpiryDate'] as String)
          : null,
      status: json['status'] as String,
      notes: json['notes'] as String?,
      assignedVehicle: json['assignedVehicle'] is Map<String, dynamic>
          ? AssignedVehicleSummary.fromJson(
              json['assignedVehicle'] as Map<String, dynamic>,
            )
          : null,
    );
  }

  final String id;
  final String fullName;
  final String phone;
  final String licenseNumber;
  final DateTime? licenseExpiryDate;
  final String status;
  final String? notes;
  final AssignedVehicleSummary? assignedVehicle;

  DriverStatus get statusEnum => DriverStatusInfo.fromApi(status);
}

class DriverQuery {
  const DriverQuery({
    this.search = '',
    this.status,
    this.assigned,
    this.page = AppConstants.defaultPageNumber,
    this.size = AppConstants.defaultPageSize,
    this.sortBy = 'fullName',
    this.sortDir = 'asc',
  });

  final String search;
  final DriverStatus? status;
  final bool? assigned;
  final int page;
  final int size;
  final String sortBy;
  final String sortDir;

  DriverQuery copyWith({
    String? search,
    DriverStatus? status,
    bool clearStatus = false,
    bool? assigned,
    bool clearAssigned = false,
    int? page,
    int? size,
    String? sortBy,
    String? sortDir,
  }) {
    return DriverQuery(
      search: search ?? this.search,
      status: clearStatus ? null : (status ?? this.status),
      assigned: clearAssigned ? null : (assigned ?? this.assigned),
      page: page ?? this.page,
      size: size ?? this.size,
      sortBy: sortBy ?? this.sortBy,
      sortDir: sortDir ?? this.sortDir,
    );
  }
}
