import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:vms_frontend/core/network/api_client_base.dart';
import 'package:vms_frontend/core/utils/formatters.dart';
import 'package:vms_frontend/features/drivers/driver.dart';
import 'package:vms_frontend/features/vehicles/data/vehicle_api_exception.dart';
import 'package:vms_frontend/features/vehicles/vehicle.dart';

class DriverApiClient extends ApiClientBase {
  DriverApiClient({super.client, super.baseUrl, super.accessTokenProvider});

  Future<PagedResult<Driver>> listDrivers([
    DriverQuery query = const DriverQuery(),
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
    if (query.assigned != null) {
      params['assigned'] = query.assigned!.toString();
    }

    final response = await send(
      () => client.get(uri('/drivers', params), headers: headers()),
    );
    final decoded = decodeResponse(response);
    if (decoded is! Map<String, dynamic> || decoded['items'] is! List) {
      throw const VehicleApiException(
        'The server returned an invalid driver list.',
      );
    }

    final items = (decoded['items'] as List<dynamic>)
        .map((item) => Driver.fromJson(item as Map<String, dynamic>))
        .toList(growable: false);

    return PagedResult<Driver>(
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

  Future<Driver> getDriver(String id) async {
    final response = await send(
      () => client.get(uri('/drivers/$id'), headers: headers()),
    );
    return _driverFromResponse(response);
  }

  Future<Driver> createDriver(Driver driver) async {
    final response = await send(
      () => client.post(
        uri('/drivers'),
        headers: headers(json: true),
        body: jsonEncode(_requestBody(driver)),
      ),
    );
    return _driverFromResponse(response);
  }

  Future<Driver> updateDriver(Driver driver) async {
    final response = await send(
      () => client.put(
        uri('/drivers/${driver.id}'),
        headers: headers(json: true),
        body: jsonEncode(_requestBody(driver)),
      ),
    );
    return _driverFromResponse(response);
  }

  Future<void> deleteDriver(String id) async {
    final response = await send(
      () => client.delete(uri('/drivers/$id'), headers: headers()),
    );
    if (response.statusCode != 204) {
      throwApiError(response);
    }
  }

  Map<String, dynamic> _requestBody(Driver driver) => {
    'fullName': driver.fullName.trim(),
    'phone': driver.phone.trim(),
    'licenseNumber': driver.licenseNumber.trim().toUpperCase(),
    'licenseExpiryDate': driver.licenseExpiryDate != null
        ? Formatters.isoDate(driver.licenseExpiryDate!)
        : null,
    'status': driver.statusEnum.apiValue,
    'notes': driver.notes?.trim().isNotEmpty == true
        ? driver.notes!.trim()
        : null,
  };

  Driver _driverFromResponse(http.Response response) {
    final decoded = decodeResponse(response);
    if (decoded is! Map<String, dynamic>) {
      throw const VehicleApiException(
        'The server returned an invalid driver.',
      );
    }
    return Driver.fromJson(decoded);
  }
}
