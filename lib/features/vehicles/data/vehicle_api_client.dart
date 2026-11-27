import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:vms_frontend/core/network/api_client_base.dart';
import 'package:vms_frontend/core/utils/formatters.dart';
import 'package:vms_frontend/features/vehicles/data/vehicle_api_exception.dart';
import 'package:vms_frontend/features/vehicles/maintenance_record.dart';
import 'package:vms_frontend/features/vehicles/vehicle.dart';
import 'package:vms_frontend/features/vehicles/vehicle_document.dart';

class DownloadedDocumentBytes {
  const DownloadedDocumentBytes({
    required this.bytes,
    required this.contentType,
  });

  final Uint8List bytes;
  final String contentType;
}

class VehicleApiClient extends ApiClientBase {
  VehicleApiClient({super.client, super.baseUrl, super.accessTokenProvider});

  Future<PagedResult<Vehicle>> listVehicles([
    VehicleQuery query = const VehicleQuery(),
  ]) async {
    final params = <String, String>{
      'page': query.page.toString(),
      'size': query.size.toString(),
      'sortBy': query.sortBy,
      'sortDir': query.sortDir,
    };
    if (query.search.trim().isNotEmpty) {
      params['search'] = query.search.trim();
    }
    if (query.status != null) {
      params['status'] = query.status!.apiValue;
    }
    if (query.expiryStatus != null) {
      params['expiryStatus'] = query.expiryStatus!.apiValue;
    }
    if (query.assigned != null) {
      params['assigned'] = query.assigned!.toString();
    }

    final response = await send(
      () => client.get(uri('/vehicles', params), headers: headers()),
    );
    final decoded = decodeResponse(response);
    if (decoded is! Map<String, dynamic> || decoded['items'] is! List) {
      throw const VehicleApiException(
        'The server returned an invalid vehicle list.',
      );
    }

    final items = (decoded['items'] as List<dynamic>)
        .map((item) => Vehicle.fromJson(item as Map<String, dynamic>))
        .toList(growable: false);

    return PagedResult<Vehicle>(
      items: items,
      page: (decoded['page'] as num).toInt(),
      size: (decoded['size'] as num).toInt(),
      totalElements: (decoded['totalElements'] as num).toInt(),
      totalPages: (decoded['totalPages'] as num).toInt(),
      hasNext: decoded['hasNext'] as bool,
      hasPrevious: decoded['hasPrevious'] as bool,
      sortBy: decoded['sortBy'] as String,
      sortDir: decoded['sortDir'] as String,
    );
  }

  Future<Vehicle> getVehicle(String id) async {
    final response = await send(
      () => client.get(uri('/vehicles/$id'), headers: headers()),
    );
    return _vehicleFromResponse(response);
  }

  Future<Vehicle> createVehicle(Vehicle vehicle) async {
    final response = await send(
      () => client.post(
        uri('/vehicles'),
        headers: headers(json: true),
        body: jsonEncode(_requestBody(vehicle)),
      ),
    );
    return _vehicleFromResponse(response);
  }

  Future<Vehicle> updateVehicle(Vehicle vehicle) async {
    final response = await send(
      () => client.put(
        uri('/vehicles/${vehicle.id}'),
        headers: headers(json: true),
        body: jsonEncode(_requestBody(vehicle)),
      ),
    );
    return _vehicleFromResponse(response);
  }

  Future<Vehicle> updateVehicleStatus(String id, VehicleStatus status) async {
    final response = await send(
      () => client.patch(
        uri('/vehicles/$id/status'),
        headers: headers(json: true),
        body: jsonEncode({'status': status.apiValue}),
      ),
    );
    return _vehicleFromResponse(response);
  }

  Future<Vehicle> assignDriver(String vehicleId, String driverId) async {
    final response = await send(
      () => client.put(
        uri('/vehicles/$vehicleId/driver'),
        headers: headers(json: true),
        body: jsonEncode({'driverId': int.parse(driverId)}),
      ),
    );
    return _vehicleFromResponse(response);
  }

  Future<Vehicle> unassignDriver(String vehicleId) async {
    final response = await send(
      () => client.delete(uri('/vehicles/$vehicleId/driver'), headers: headers()),
    );
    return _vehicleFromResponse(response);
  }

  Future<void> deleteVehicle(String id) async {
    final response = await send(
      () => client.delete(uri('/vehicles/$id'), headers: headers()),
    );
    if (response.statusCode != 204) {
      throwApiError(response);
    }
  }

  Future<VehicleDocumentList> listDocuments(String vehicleId) async {
    final response = await send(
      () => client.get(uri('/vehicles/$vehicleId/documents'), headers: headers()),
    );
    final decoded = decodeResponse(response);
    if (decoded is! Map<String, dynamic>) {
      throw const VehicleApiException(
        'The server returned an invalid document list.',
      );
    }
    return VehicleDocumentList.fromJson(decoded);
  }

  Future<VehicleDocument> uploadDocument(
    String vehicleId, {
    required Uint8List bytes,
    required String filename,
    required String contentType,
    required DocumentType documentType,
    DateTime? expiryDate,
    String? notes,
  }) async {
    final request = http.MultipartRequest(
      'POST',
      uri('/vehicles/$vehicleId/documents'),
    );
    request.fields['documentType'] = documentType.apiValue;
    if (expiryDate != null) {
      request.fields['expiryDate'] = Formatters.isoDate(expiryDate);
    }
    if (notes != null && notes.trim().isNotEmpty) {
      request.fields['notes'] = notes.trim();
    }
    request.files.add(
      http.MultipartFile.fromBytes(
        'file',
        bytes,
        filename: filename,
      ),
    );

    final response = await sendStreamed(request);
    final decoded = decodeResponse(response);
    if (decoded is! Map<String, dynamic>) {
      throw const VehicleApiException(
        'The server returned an invalid document response.',
      );
    }
    return VehicleDocument.fromJson(decoded);
  }

  Future<DownloadedDocumentBytes> downloadDocumentBytes(
    String vehicleId,
    String documentId, {
    bool download = false,
  }) async {
    final response = await send(
      () => client.get(
        uri('/vehicles/$vehicleId/documents/$documentId/file', {
          'download': download.toString(),
        }),
        headers: headers(accept: '*/*'),
      ),
    );
    final contentType =
        response.headers['content-type'] ?? 'application/octet-stream';
    return DownloadedDocumentBytes(
      bytes: response.bodyBytes,
      contentType: contentType,
    );
  }

  Future<void> deleteDocument(String vehicleId, String documentId) async {
    final response = await send(
      () => client.delete(
        uri('/vehicles/$vehicleId/documents/$documentId'),
        headers: headers(),
      ),
    );
    if (response.statusCode != 204) {
      throwApiError(response);
    }
  }

  Future<MaintenanceHistory> getMaintenanceHistory(String vehicleId) async {
    final response = await send(
      () => client.get(
        uri('/vehicles/$vehicleId/maintenance'),
        headers: headers(),
      ),
    );
    final decoded = decodeResponse(response);
    if (decoded is! Map<String, dynamic>) {
      throw const VehicleApiException(
        'The server returned an invalid maintenance history.',
      );
    }
    return MaintenanceHistory.fromJson(decoded);
  }

  Future<MaintenanceRecord> addMaintenanceRecord(
    String vehicleId, {
    required DateTime serviceDate,
    required String maintenanceType,
    required double cost,
    required String vendor,
    String? notes,
  }) async {
    final body = <String, dynamic>{
      'serviceDate': Formatters.isoDate(serviceDate),
      'maintenanceType': maintenanceType.trim(),
      'cost': cost,
      'vendor': vendor.trim(),
      if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
    };

    final response = await send(
      () => client.post(
        uri('/vehicles/$vehicleId/maintenance'),
        headers: headers(json: true),
        body: jsonEncode(body),
      ),
    );
    final decoded = decodeResponse(response);
    if (decoded is! Map<String, dynamic>) {
      throw const VehicleApiException(
        'The server returned an invalid maintenance record.',
      );
    }
    return MaintenanceRecord.fromJson(decoded);
  }

  Future<void> deleteMaintenanceRecord(String vehicleId, String recordId) async {
    final response = await send(
      () => client.delete(
        uri('/vehicles/$vehicleId/maintenance/$recordId'),
        headers: headers(),
      ),
    );
    if (response.statusCode != 204) {
      throwApiError(response);
    }
  }

  Map<String, String> _requestBody(Vehicle vehicle) => {
    'vehicleNumber': vehicle.vehicleNumber,
    'company': vehicle.company,
    'type': vehicle.type,
    'brand': vehicle.brand,
    'model': vehicle.model,
    'status': vehicle.statusEnum.apiValue,
  };

  Vehicle _vehicleFromResponse(http.Response response) {
    final decoded = decodeResponse(response);
    if (decoded is! Map<String, dynamic>) {
      throw const VehicleApiException(
        'The server returned an invalid vehicle.',
      );
    }
    return Vehicle.fromJson(decoded);
  }
}
