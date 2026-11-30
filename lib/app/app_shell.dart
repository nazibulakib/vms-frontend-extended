import 'dart:async';

import 'package:flutter/material.dart';
import 'package:vms_frontend/core/theme/app_theme.dart';
import 'package:vms_frontend/features/auth/data/auth_service.dart';
import 'package:vms_frontend/features/auth/login_screen.dart';
import 'package:vms_frontend/features/dashboard/dashboard_screen.dart';
import 'package:vms_frontend/features/dashboard/dashboard_summary.dart';
import 'package:vms_frontend/features/dashboard/data/dashboard_api_client.dart';
import 'package:vms_frontend/features/drivers/data/driver_api_client.dart';
import 'package:vms_frontend/features/drivers/data/driver_repository.dart';
import 'package:vms_frontend/features/drivers/driver.dart';
import 'package:vms_frontend/features/drivers/driver_detail_screen.dart';
import 'package:vms_frontend/features/drivers/driver_form_screen.dart';
import 'package:vms_frontend/features/drivers/driver_list_screen.dart';
import 'package:vms_frontend/features/vehicles/data/vehicle_api_client.dart';
import 'package:vms_frontend/features/vehicles/data/vehicle_repository.dart';
import 'package:vms_frontend/features/vehicles/vehicle.dart';
import 'package:vms_frontend/features/vehicles/vehicle_detail_screen.dart';
import 'package:vms_frontend/features/vehicles/vehicle_form_screen.dart';
import 'package:vms_frontend/features/vehicles/vehicle_list_screen.dart';
import 'package:vms_frontend/features/vehicles/widgets/assign_driver_dialog.dart';
import 'package:vms_frontend/features/vehicles/widgets/vehicle_maintenance_section.dart';
import 'package:vms_frontend/shared/widgets/confirm_dialog.dart';
import 'package:vms_frontend/shared/widgets/error_view.dart';
import 'package:vms_frontend/shared/widgets/floating_toast.dart';
import 'package:vms_frontend/shared/widgets/inspector_drawer.dart';
import 'package:vms_frontend/shared/widgets/motion_kit.dart';
import 'package:vms_frontend/shared/widgets/server_request_progress.dart';
import 'package:vms_frontend/shared/widgets/skeleton_loaders.dart';
import 'package:vms_frontend/shared/widgets/stark_shell_scaffold.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key, required this.authService});

  final AuthService authService;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  late final VehicleRepository _vehicleRepository;
  late final DriverRepository _driverRepository;
  late final DashboardApiClient _dashboardApiClient;

  int _selectedTabIndex = 0; // 0: Dashboard, 1: Vehicles, 2: Drivers
  bool _isMutating = false;

  // Dashboard state
  DashboardSummary? _summary;
  bool _isDashboardLoading = true;
  String? _dashboardError;

  // Vehicle list state (server-side paginated)
  VehicleQuery _vehicleQuery = const VehicleQuery();
  PagedResult<Vehicle>? _vehiclePage;
  bool _isVehiclesLoading = true;
  String? _vehiclesError;

  // Driver list state (server-side paginated)
  DriverQuery _driverQuery = const DriverQuery();
  PagedResult<Driver>? _driverPage;
  bool _isDriversLoading = true;
  String? _driversError;

  @override
  void initState() {
    super.initState();
    String? tokenProvider() => widget.authService.accessToken;
    _vehicleRepository = VehicleRepository(
      VehicleApiClient(accessTokenProvider: tokenProvider),
    );
    _driverRepository = DriverRepository(
      DriverApiClient(accessTokenProvider: tokenProvider),
    );
    _dashboardApiClient = DashboardApiClient(
      accessTokenProvider: tokenProvider,
    );
    unawaited(_loadDashboard());
  }

  Future<void> _loadDashboard() async {
    setState(() {
      _isDashboardLoading = true;
      _dashboardError = null;
    });
    try {
      final summary = await _dashboardApiClient.fetchSummary();
      if (!mounted) return;
      setState(() {
        _summary = summary;
        _isDashboardLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _dashboardError = error.toString();
        _isDashboardLoading = false;
      });
    }
  }

  Future<void> _loadVehicles([VehicleQuery? nextQuery]) async {
    final query = nextQuery ?? _vehicleQuery;
    setState(() {
      _vehicleQuery = query;
      _isVehiclesLoading = true;
      _vehiclesError = null;
    });
    try {
      final page = await _vehicleRepository.listVehicles(query);
      if (!mounted) return;
      setState(() {
        _vehiclePage = page;
        _isVehiclesLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _vehiclesError = error.toString();
        _isVehiclesLoading = false;
      });
    }
  }

  Future<void> _loadDrivers([DriverQuery? nextQuery]) async {
    final query = nextQuery ?? _driverQuery;
    setState(() {
      _driverQuery = query;
      _isDriversLoading = true;
      _driversError = null;
    });
    try {
      final page = await _driverRepository.listDrivers(query);
      if (!mounted) return;
      setState(() {
        _driverPage = page;
        _isDriversLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _driversError = error.toString();
        _isDriversLoading = false;
      });
    }
  }

  void _selectTab(int index) {
    setState(() => _selectedTabIndex = index);
    if (index == 0) {
      unawaited(_loadDashboard());
    } else if (index == 1) {
      unawaited(_loadVehicles());
    } else if (index == 2) {
      unawaited(_loadDrivers());
    }
  }

  void _navigateToFilteredVehicles({
    VehicleStatus? status,
    VehicleExpiryStatus? expiryStatus,
  }) {
    final nextQuery = VehicleQuery(
      status: status,
      expiryStatus: expiryStatus,
      size: _vehicleQuery.size,
      sortBy: _vehicleQuery.sortBy,
      sortDir: _vehicleQuery.sortDir,
    );
    setState(() {
      _selectedTabIndex = 1;
      _vehicleQuery = nextQuery;
    });
    unawaited(_loadVehicles(nextQuery));
  }

  void _refreshActiveAndDashboard() {
    unawaited(_loadDashboard());
    if (_selectedTabIndex == 1 || _vehiclePage != null) {
      unawaited(_loadVehicles());
    }
    if (_selectedTabIndex == 2 || _driverPage != null) {
      unawaited(_loadDrivers());
    }
  }

  Future<Vehicle?> _openVehicleForm({Vehicle? vehicle}) async {
    final result = await Navigator.of(context).push<dynamic>(
      SmoothRouteTransition<dynamic>(
        builder: (_) => VehicleFormScreen(
          vehicle: vehicle,
          vehicleRepository: _vehicleRepository,
          onSave: (draft) => vehicle == null
              ? _vehicleRepository.createVehicle(draft)
              : _vehicleRepository.updateVehicle(draft),
          onDocumentsChanged: _refreshActiveAndDashboard,
          onNavigateToDashboard: () => _selectTab(0),
          onNavigateToVehicles: () => _selectTab(1),
          onNavigateToDrivers: () => _selectTab(2),
        ),
      ),
    );
    if (!mounted || result == null) return null;
    if (result == 'nav_dashboard') {
      _selectTab(0);
      return null;
    }
    if (result == 'nav_vehicles') {
      _selectTab(1);
      return null;
    }
    if (result == 'nav_drivers') {
      _selectTab(2);
      return null;
    }
    if (result is Vehicle) {
      _refreshActiveAndDashboard();
      FloatingToast.success(
        context,
        vehicle == null
            ? 'Vehicle registered successfully.'
            : 'Vehicle updated successfully.',
      );
      return result;
    }
    return null;
  }

  Future<bool> _deleteVehicle(Vehicle vehicle) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete vehicle?',
      message:
          'Remove ${vehicle.vehicleNumber} along with its documents and maintenance history?',
      confirmLabel: 'Delete vehicle',
    );
    if (!confirmed || !mounted) return false;
    setState(() => _isMutating = true);
    try {
      await _vehicleRepository.deleteVehicle(vehicle.id);
      if (!mounted) return false;
      setState(() => _isMutating = false);
      _refreshActiveAndDashboard();
      FloatingToast.info(context, 'Vehicle deleted successfully.');
      return true;
    } catch (error) {
      if (!mounted) return false;
      setState(() => _isMutating = false);
      FloatingToast.error(context, error.toString());
      return false;
    }
  }

  Future<void> _assignDriverFromList(Vehicle vehicle) async {
    final result = await showAssignDriverDialog(
      context,
      driverRepository: _driverRepository,
      vehicleNumber: vehicle.vehicleNumber,
      currentDriver: vehicle.driver,
    );
    if (result == null || !mounted) return;

    setState(() => _isMutating = true);
    try {
      if (result is UnassignDriverResult) {
        await _vehicleRepository.unassignDriver(vehicle.id);
        if (!mounted) return;
        setState(() => _isMutating = false);
        _refreshActiveAndDashboard();
        FloatingToast.info(
          context,
          'Driver unassigned from ${vehicle.vehicleNumber}.',
        );
      } else if (result is AssignDriverSelection) {
        await _vehicleRepository.assignDriver(vehicle.id, result.driverId);
        if (!mounted) return;
        setState(() => _isMutating = false);
        _refreshActiveAndDashboard();
        FloatingToast.success(
          context,
          'Driver assigned to ${vehicle.vehicleNumber}.',
        );
      }
    } catch (error) {
      if (!mounted) return;
      setState(() => _isMutating = false);
      FloatingToast.error(context, error.toString());
    }
  }

  Future<void> _openVehicleMaintenance(Vehicle vehicle) async {
    await showVehicleMaintenanceModal(
      context,
      vehicle: vehicle,
      vehicleRepository: _vehicleRepository,
      onChanged: _refreshActiveAndDashboard,
    );
  }

  Future<void> _quickManageMaintenance() async {
    final selected = await showDialog<Vehicle>(
      context: context,
      builder: (_) => _SelectVehicleForMaintenanceDialog(
        vehicleRepository: _vehicleRepository,
      ),
    );
    if (selected == null || !mounted) return;
    await _openVehicleMaintenance(selected);
  }

  Future<void> _openVehicleDetail(String vehicleId) async {
    final useDrawer = MediaQuery.sizeOf(context).width >= 760;
    if (useDrawer) {
      await showInspectorDrawer<void>(
        context,
        width: 520,
        barrierLabel: 'Close vehicle inspector',
        builder: (_) => VehicleDetailInspector(
          vehicleId: vehicleId,
          vehicleRepository: _vehicleRepository,
          driverRepository: _driverRepository,
          onEditVehicle: (v) => _openVehicleForm(vehicle: v),
          onDeleteVehicle: _deleteVehicle,
          onOpenDriver: _openDriverDetail,
          onChanged: _refreshActiveAndDashboard,
        ),
      );
    } else {
      await Navigator.of(context).push<void>(
        SmoothRouteTransition<void>(
          builder: (_) => VehicleDetailScreen(
            vehicleId: vehicleId,
            vehicleRepository: _vehicleRepository,
            driverRepository: _driverRepository,
            onEditVehicle: (v) => _openVehicleForm(vehicle: v),
            onDeleteVehicle: _deleteVehicle,
            onOpenDriver: _openDriverDetail,
            onChanged: _refreshActiveAndDashboard,
            onNavigateTab: _selectTab,
          ),
        ),
      );
    }
    if (mounted) _refreshActiveAndDashboard();
  }

  Future<Driver?> _openDriverForm({Driver? driver}) async {
    final result = await Navigator.of(context).push<dynamic>(
      SmoothRouteTransition<dynamic>(
        builder: (_) => DriverFormScreen(
          driver: driver,
          onSave: (draft) => driver == null
              ? _driverRepository.createDriver(draft)
              : _driverRepository.updateDriver(draft),
          onNavigateTab: _selectTab,
        ),
      ),
    );
    if (!mounted || result is! Driver) return null;
    _refreshActiveAndDashboard();
    FloatingToast.success(
      context,
      driver == null
          ? 'Driver registered successfully.'
          : 'Driver updated successfully.',
    );
    return result;
  }

  Future<bool> _deleteDriver(Driver driver) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete driver?',
      message: 'Remove ${driver.fullName} (${driver.licenseNumber})?',
      confirmLabel: 'Delete driver',
    );
    if (!confirmed || !mounted) return false;
    setState(() => _isMutating = true);
    try {
      await _driverRepository.deleteDriver(driver.id);
      if (!mounted) return false;
      setState(() => _isMutating = false);
      _refreshActiveAndDashboard();
      FloatingToast.info(context, 'Driver deleted successfully.');
      return true;
    } catch (error) {
      if (!mounted) return false;
      setState(() => _isMutating = false);
      FloatingToast.error(context, error.toString());
      return false;
    }
  }

  Future<void> _openDriverDetail(String driverId) async {
    final useDrawer = MediaQuery.sizeOf(context).width >= 760;
    if (useDrawer) {
      await showInspectorDrawer<void>(
        context,
        width: 480,
        barrierLabel: 'Close driver inspector',
        builder: (_) => DriverDetailInspector(
          driverId: driverId,
          driverRepository: _driverRepository,
          vehicleRepository: _vehicleRepository,
          onEditDriver: (d) => _openDriverForm(driver: d),
          onDeleteDriver: _deleteDriver,
          onOpenVehicle: _openVehicleDetail,
          onChanged: _refreshActiveAndDashboard,
        ),
      );
    } else {
      await Navigator.of(context).push<void>(
        SmoothRouteTransition<void>(
          builder: (_) => DriverDetailScreen(
            driverId: driverId,
            driverRepository: _driverRepository,
            vehicleRepository: _vehicleRepository,
            onEditDriver: (d) => _openDriverForm(driver: d),
            onDeleteDriver: _deleteDriver,
            onOpenVehicle: _openVehicleDetail,
            onChanged: _refreshActiveAndDashboard,
            onNavigateTab: _selectTab,
          ),
        ),
      );
    }
    if (mounted) _refreshActiveAndDashboard();
  }

  Future<void> _signOut() async {
    try {
      await widget.authService.logout();
    } catch (_) {
      widget.authService.clearSession();
    }
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil<void>(
      SmoothRouteTransition<void>(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  String get _headerTitle => switch (_selectedTabIndex) {
    0 => 'Overview',
    1 => 'Fleet Directory',
    _ => 'Driver Roster',
  };

  Widget _buildActiveView() {
    switch (_selectedTabIndex) {
      case 0:
        if (_isDashboardLoading && _summary == null) {
          return const DashboardSkeletonLoader(key: ValueKey('DashboardSkeleton'));
        }
        if (_dashboardError != null && _summary == null) {
          return ErrorView(
            title: 'Could not load dashboard',
            message: _dashboardError!,
            onRetry: _loadDashboard,
          );
        }
        return DashboardScreen(
          key: const ValueKey('DashboardView'),
          summary: _summary!,
          onNavigateToVehicles: _navigateToFilteredVehicles,
          onNavigateToDrivers: () => _selectTab(2),
          onOpenVehicle: _openVehicleDetail,
          onCreateVehicle: () => unawaited(_openVehicleForm()),
          onCreateDriver: () => unawaited(_openDriverForm()),
          onRefresh: _loadDashboard,
          onManageMaintenance: () => unawaited(_quickManageMaintenance()),
        );
      case 1:
        return VehicleListScreen(
          key: const ValueKey('VehicleListView'),
          result: _vehiclePage,
          query: _vehicleQuery,
          isLoading: _isVehiclesLoading,
          errorMessage: _vehiclesError,
          onQueryChanged: _loadVehicles,
          onRefresh: _loadVehicles,
          onCreate: () => unawaited(_openVehicleForm()),
          onView: (v) => unawaited(_openVehicleDetail(v.id)),
          onEdit: (v) => unawaited(_openVehicleForm(vehicle: v)),
          onDelete: (v) => unawaited(_deleteVehicle(v)),
          onAssignDriver: (v) => unawaited(_assignDriverFromList(v)),
          onManageMaintenance: (v) => unawaited(_openVehicleMaintenance(v)),
        );
      default:
        return DriverListScreen(
          key: const ValueKey('DriverListView'),
          result: _driverPage,
          query: _driverQuery,
          isLoading: _isDriversLoading,
          errorMessage: _driversError,
          onQueryChanged: _loadDrivers,
          onRefresh: _loadDrivers,
          onCreate: () => unawaited(_openDriverForm()),
          onView: (d) => unawaited(_openDriverDetail(d.id)),
          onEdit: (d) => unawaited(_openDriverForm(driver: d)),
          onDelete: (d) => unawaited(_deleteDriver(d)),
          onOpenVehicle: (vid) => unawaited(_openVehicleDetail(vid)),
        );
    }
  }

  Future<void> _refreshCurrentTab() {
    return switch (_selectedTabIndex) {
      0 => _loadDashboard(),
      1 => _loadVehicles(),
      _ => _loadDrivers(),
    };
  }

  bool get _isCurrentTabRefreshing => switch (_selectedTabIndex) {
    0 => _isDashboardLoading,
    1 => _isVehiclesLoading,
    _ => _isDriversLoading,
  };

  @override
  Widget build(BuildContext context) {
    final p = context.stark;
    return StarkShellScaffold(
      selectedTabIndex: _selectedTabIndex,
      headerTitle: _headerTitle,
      onTabSelected: _selectTab,
      onSignOut: _signOut,
      onRefresh: _refreshCurrentTab,
      isRefreshing: _isCurrentTabRefreshing,
      body: Stack(
        children: [
          AnimatedSwitcher(
            duration: StarkTokens.standardDuration,
            switchInCurve: StarkTokens.easeOut,
            switchOutCurve: Curves.easeInCubic,
            transitionBuilder: (child, animation) {
              return FadeTransition(
                opacity: animation,
                child: SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(0, 0.015),
                    end: Offset.zero,
                  ).animate(animation),
                  child: child,
                ),
              );
            },
            child: _buildActiveView(),
          ),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 180),
            child: _isMutating
                ? Positioned.fill(
                    key: const ValueKey('MutatingOverlay'),
                    child: ColoredBox(
                      color: p.scrim,
                      child: Center(
                        child: Container(
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(
                            color: p.surfaceElevated,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: p.border),
                            boxShadow: p.cardShadows,
                          ),
                          child: const ServerRequestProgress(),
                        ),
                      ),
                    ),
                  )
                : const SizedBox.shrink(key: ValueKey('IdleOverlay')),
          ),
        ],
      ),
    );
  }
}

class _SelectVehicleForMaintenanceDialog extends StatefulWidget {
  const _SelectVehicleForMaintenanceDialog({required this.vehicleRepository});

  final VehicleRepository vehicleRepository;

  @override
  State<_SelectVehicleForMaintenanceDialog> createState() =>
      _SelectVehicleForMaintenanceDialogState();
}

class _SelectVehicleForMaintenanceDialogState
    extends State<_SelectVehicleForMaintenanceDialog> {
  final _filterController = TextEditingController();
  List<Vehicle>? _vehicles;
  String? _error;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  @override
  void dispose() {
    _filterController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final page = await widget.vehicleRepository.listVehicles(
        const VehicleQuery(size: 100),
      );
      if (!mounted) return;
      setState(() {
        _vehicles = page.items;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.stark;
    final query = _filterController.text.trim().toLowerCase();
    final filtered = (_vehicles ?? const <Vehicle>[])
        .where((v) {
          if (query.isEmpty) return true;
          return v.vehicleNumber.toLowerCase().contains(query) ||
              v.brand.toLowerCase().contains(query) ||
              v.model.toLowerCase().contains(query);
        })
        .toList(growable: false);

    return AlertDialog(
      title: const Text('Select Vehicle for Maintenance'),
      content: SizedBox(
        width: 440,
        child: _isLoading
            ? const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SkeletonBox(height: 44, radius: 10),
                    SizedBox(height: 10),
                    SkeletonBox(height: 44, radius: 10),
                    SizedBox(height: 10),
                    SkeletonBox(height: 44, radius: 10),
                  ],
                ),
              )
            : _error != null
            ? Text(_error!, style: TextStyle(color: p.danger, fontSize: 13))
            : _vehicles == null || _vehicles!.isEmpty
            ? Text(
                'No vehicles registered yet.',
                style: TextStyle(color: p.mutedInk, fontSize: 13),
              )
            : Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: _filterController,
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                      hintText: 'Search by vehicle number, brand, model…',
                      prefixIcon: Icon(Icons.search_rounded, size: 18),
                    ),
                  ),
                  const SizedBox(height: 12),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 280),
                    child: filtered.isEmpty
                        ? Padding(
                            padding: const EdgeInsets.symmetric(vertical: 20),
                            child: Text(
                              'No matching vehicles.',
                              style: TextStyle(color: p.mutedInk, fontSize: 13),
                            ),
                          )
                        : ListView.builder(
                            shrinkWrap: true,
                            itemCount: filtered.length,
                            itemBuilder: (context, index) {
                              final vehicle = filtered[index];
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 6),
                                child: ListTile(
                                  dense: true,
                                  tileColor: p.surfaceNested,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                    side: BorderSide(color: p.borderSubtle),
                                  ),
                                  leading: Icon(
                                    Icons.directions_car_outlined,
                                    color: p.primary,
                                    size: 20,
                                  ),
                                  title: Text(
                                    vehicle.vehicleNumber,
                                    style: StarkTokens.monoStyle(
                                      color: p.ink,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13,
                                    ),
                                  ),
                                  subtitle: Text(
                                    '${vehicle.brand} ${vehicle.model} • ${vehicle.company}',
                                    style: TextStyle(
                                      color: p.mutedInk,
                                      fontSize: 11.5,
                                    ),
                                  ),
                                  trailing: Icon(
                                    Icons.chevron_right_rounded,
                                    size: 18,
                                    color: p.subtleInk,
                                  ),
                                  onTap: () => Navigator.pop(context, vehicle),
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
      ),
      actions: [
        OutlinedButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
      ],
    );
  }
}
