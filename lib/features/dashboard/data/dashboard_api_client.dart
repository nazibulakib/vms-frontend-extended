import 'package:vms_frontend/core/network/api_client_base.dart';
import 'package:vms_frontend/features/dashboard/dashboard_summary.dart';
import 'package:vms_frontend/features/vehicles/data/vehicle_api_exception.dart';

class DashboardApiClient extends ApiClientBase {
  DashboardApiClient({super.client, super.baseUrl, super.accessTokenProvider});

  Future<DashboardSummary> fetchSummary() async {
    final response = await send(
      () => client.get(uri('/dashboard/summary'), headers: headers()),
    );
    final decoded = decodeResponse(response);
    if (decoded is! Map<String, dynamic>) {
      throw const VehicleApiException(
        'The server returned an invalid dashboard summary.',
      );
    }
    return DashboardSummary.fromJson(decoded);
  }
}
