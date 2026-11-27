import 'dart:typed_data';

import 'package:vms_frontend/features/vehicles/data/vehicle_api_client.dart';
import 'package:vms_frontend/features/vehicles/maintenance_record.dart';
import 'package:vms_frontend/features/vehicles/vehicle.dart';
import 'package:vms_frontend/features/vehicles/vehicle_document.dart';

class VehicleRepository {
  const VehicleRepository(this._apiClient);

  final VehicleApiClient _apiClient;

  Future<PagedResult<Vehicle>> listVehicles([
    VehicleQuery query = const VehicleQuery(),
  ]) => _apiClient.listVehicles(query);

  Future<Vehicle> getVehicle(String id) => _apiClient.getVehicle(id);

  Future<Vehicle> createVehicle(Vehicle vehicle) =>
      _apiClient.createVehicle(vehicle);

  Future<Vehicle> updateVehicle(Vehicle vehicle) =>
      _apiClient.updateVehicle(vehicle);

  Future<Vehicle> updateVehicleStatus(String id, VehicleStatus status) =>
      _apiClient.updateVehicleStatus(id, status);

  Future<Vehicle> assignDriver(String vehicleId, String driverId) =>
      _apiClient.assignDriver(vehicleId, driverId);

  Future<Vehicle> unassignDriver(String vehicleId) =>
      _apiClient.unassignDriver(vehicleId);

  Future<void> deleteVehicle(String id) => _apiClient.deleteVehicle(id);

  Future<VehicleDocumentList> listDocuments(String vehicleId) =>
      _apiClient.listDocuments(vehicleId);

  Future<VehicleDocument> uploadDocument(
    String vehicleId, {
    required Uint8List bytes,
    required String filename,
    required String contentType,
    required DocumentType documentType,
    DateTime? expiryDate,
    String? notes,
  }) => _apiClient.uploadDocument(
    vehicleId,
    bytes: bytes,
    filename: filename,
    contentType: contentType,
    documentType: documentType,
    expiryDate: expiryDate,
    notes: notes,
  );

  Future<DownloadedDocumentBytes> downloadDocumentBytes(
    String vehicleId,
    String documentId, {
    bool download = false,
  }) => _apiClient.downloadDocumentBytes(
    vehicleId,
    documentId,
    download: download,
  );

  Future<void> deleteDocument(String vehicleId, String documentId) =>
      _apiClient.deleteDocument(vehicleId, documentId);

  Future<MaintenanceHistory> getMaintenanceHistory(String vehicleId) =>
      _apiClient.getMaintenanceHistory(vehicleId);

  Future<MaintenanceRecord> addMaintenanceRecord(
    String vehicleId, {
    required DateTime serviceDate,
    required String maintenanceType,
    required double cost,
    required String vendor,
    String? notes,
  }) => _apiClient.addMaintenanceRecord(
    vehicleId,
    serviceDate: serviceDate,
    maintenanceType: maintenanceType,
    cost: cost,
    vendor: vendor,
    notes: notes,
  );

  Future<void> deleteMaintenanceRecord(String vehicleId, String recordId) =>
      _apiClient.deleteMaintenanceRecord(vehicleId, recordId);
}
