import 'package:vms_frontend/features/drivers/data/driver_api_client.dart';
import 'package:vms_frontend/features/drivers/driver.dart';
import 'package:vms_frontend/features/vehicles/vehicle.dart';

class DriverRepository {
  const DriverRepository(this._apiClient);

  final DriverApiClient _apiClient;

  Future<PagedResult<Driver>> listDrivers([
    DriverQuery query = const DriverQuery(),
  ]) => _apiClient.listDrivers(query);

  Future<Driver> getDriver(String id) => _apiClient.getDriver(id);

  Future<Driver> createDriver(Driver driver) => _apiClient.createDriver(driver);

  Future<Driver> updateDriver(Driver driver) => _apiClient.updateDriver(driver);

  Future<void> deleteDriver(String id) => _apiClient.deleteDriver(id);
}
