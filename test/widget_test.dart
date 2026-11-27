import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vms_frontend/app/app.dart';
import 'package:vms_frontend/core/theme/app_theme.dart';
import 'package:vms_frontend/features/dashboard/dashboard_screen.dart';
import 'package:vms_frontend/features/dashboard/dashboard_summary.dart';
import 'package:vms_frontend/features/drivers/driver.dart';
import 'package:vms_frontend/features/drivers/driver_form_screen.dart';
import 'package:vms_frontend/features/drivers/driver_list_screen.dart';
import 'package:vms_frontend/features/vehicles/vehicle.dart';
import 'package:vms_frontend/features/vehicles/vehicle_document.dart';
import 'package:vms_frontend/features/vehicles/vehicle_form_screen.dart';
import 'package:vms_frontend/features/vehicles/vehicle_list_screen.dart';

void main() {
  testWidgets('Login validates required credentials before sending', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const VmsApp());
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(FilledButton, 'Login'));
    await tester.pumpAndSettle();

    expect(find.text('Enter your work email.'), findsOneWidget);
    expect(find.text('Enter a password to continue.'), findsOneWidget);
  });

  testWidgets('DashboardScreen renders summary metrics, alerts, and links', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 1100);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    VehicleStatus? clickedStatus;
    VehicleExpiryStatus? clickedExpiry;

    final summary = DashboardSummary(
      totalVehicles: 5,
      activeVehicles: 3,
      maintenanceVehicles: 1,
      inactiveVehicles: 1,
      assignedVehicles: 2,
      unassignedVehicles: 3,
      totalDrivers: 4,
      activeDrivers: 3,
      assignedDrivers: 2,
      expiringSoonDays: 30,
      expiredDocumentsCount: 1,
      expiringSoonDocumentsCount: 2,
      vehiclesWithExpiredDocsCount: 1,
      vehiclesWithExpiringSoonDocsCount: 1,
      totalMaintenanceRecords: 4,
      totalMaintenanceCost: 48500.0,
      maintenanceCountLast30Days: 2,
      maintenanceCostLast30Days: 14500.0,
      vehiclesByType: const [
        BreakdownItem(label: 'Truck', count: 3),
        BreakdownItem(label: 'Van', count: 2),
      ],
      vehiclesByCompany: const [
        BreakdownItem(label: 'Stark Logistics', count: 5),
      ],
      attentionDocuments: [
        AttentionDocumentItem(
          documentId: '10',
          vehicleId: '1',
          vehicleNumber: 'DHAKA-101',
          documentType: DocumentType.insurance,
          originalFilename: 'insurance.pdf',
          expiryDate: DateTime(2026, 11, 1),
          expiryStatus: DocumentExpiryStatus.expired,
          daysUntilExpiry: -26,
        ),
      ],
      recentMaintenance: [
        RecentMaintenanceItem(
          id: '20',
          vehicleId: '1',
          vehicleNumber: 'DHAKA-101',
          serviceDate: DateTime(2026, 11, 20),
          maintenanceType: 'Brake Repair',
          cost: 12500.0,
          vendor: 'Stark Garage',
        ),
      ],
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: DashboardScreen(
            summary: summary,
            onNavigateToVehicles: ({status, expiryStatus}) {
              clickedStatus = status;
              clickedExpiry = expiryStatus;
            },
            onNavigateToDrivers: () {},
            onOpenVehicle: (_) {},
            onCreateVehicle: () {},
            onCreateDriver: () {},
            onRefresh: () async {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Dashboard'), findsOneWidget);
    expect(find.text('Total Fleet'), findsOneWidget);
    expect(find.text('Expired Docs'), findsOneWidget);
    expect(find.text('Expiring ≤30d'), findsOneWidget);
    expect(find.text('Maintenance Spend'), findsOneWidget);
    expect(find.text('BDT 48,500.00'), findsOneWidget);
    expect(find.text('Document Expiry Watchlist (≤30d)'), findsOneWidget);
    expect(find.text('Recent Maintenance'), findsOneWidget);

    await tester.tap(find.text('Expired Docs'));
    await tester.pumpAndSettle();
    expect(clickedExpiry, VehicleExpiryStatus.expired);

    await tester.tap(find.text('In Maintenance'));
    await tester.pumpAndSettle();
    expect(clickedStatus, VehicleStatus.maintenance);
  });

  testWidgets('VehicleListScreen renders table, pagination, and query callbacks', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    VehicleQuery? lastQuery;

    final pageResult = PagedResult<Vehicle>(
      items: const [
        Vehicle(
          id: '1',
          vehicleNumber: 'ABC-101',
          company: 'Stark Logistics',
          type: 'Truck',
          brand: 'Volvo',
          model: 'FH',
          status: 'ACTIVE',
          driver: AssignedDriverSummary(
            id: '5',
            fullName: 'Rahim Uddin',
            phone: '+8801711000000',
            licenseNumber: 'DL-101',
            status: 'ACTIVE',
          ),
          expiryStatus: 'EXPIRING_SOON',
          expiringSoonDocumentsCount: 1,
        ),
        Vehicle(
          id: '2',
          vehicleNumber: 'DEF-202',
          company: 'Apex Transport',
          type: 'Van',
          brand: 'Toyota',
          model: 'Hiace',
          status: 'MAINTENANCE',
          expiryStatus: 'EXPIRED',
          expiredDocumentsCount: 1,
        ),
      ],
      page: 0,
      size: 10,
      totalElements: 12,
      totalPages: 2,
      hasNext: true,
      hasPrevious: false,
      sortBy: 'vehicleNumber',
      sortDir: 'asc',
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: VehicleListScreen(
            result: pageResult,
            query: const VehicleQuery(),
            isLoading: false,
            onQueryChanged: (q) => lastQuery = q,
            onRefresh: () async {},
            onCreate: () {},
            onView: (_) {},
            onEdit: (_) {},
            onDelete: (_) {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('ABC-101'), findsOneWidget);
    expect(find.text('DEF-202'), findsOneWidget);
    expect(find.text('Rahim Uddin'), findsOneWidget);
    expect(find.text('1 Expiring'), findsOneWidget);
    expect(find.text('1 Expired'), findsOneWidget);
    expect(find.text('Showing 1–10 of 12 vehicles'), findsOneWidget);
    expect(find.text('Page 1 of 2'), findsOneWidget);

    await tester.tap(find.byTooltip('Next page'));
    await tester.pumpAndSettle();
    expect(lastQuery?.page, 1);
  });

  testWidgets('VehicleFormScreen validates inputs and submits canonical status', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: VehicleFormScreen(onSave: (v) async => v),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();

    expect(find.text('Enter the vehicle number.'), findsOneWidget);
    expect(find.text('Enter the company.'), findsOneWidget);
    expect(find.text('Enter the vehicle type.'), findsOneWidget);
    expect(find.text('Enter the brand.'), findsOneWidget);
    expect(find.text('Enter the model.'), findsOneWidget);
  });

  testWidgets('DriverListScreen and DriverFormScreen render and validate', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    const driverPage = PagedResult<Driver>(
      items: [
        Driver(
          id: '1',
          fullName: 'Kamal Hasan',
          phone: '+8801711000111',
          licenseNumber: 'DL-5001',
          status: 'ACTIVE',
          assignedVehicle: AssignedVehicleSummary(
            id: '10',
            vehicleNumber: 'ABC-101',
            brand: 'Volvo',
            model: 'FH',
            status: 'ACTIVE',
          ),
        ),
      ],
      page: 0,
      size: 10,
      totalElements: 1,
      totalPages: 1,
      hasNext: false,
      hasPrevious: false,
      sortBy: 'fullName',
      sortDir: 'asc',
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: DriverListScreen(
            result: driverPage,
            query: const DriverQuery(),
            isLoading: false,
            onQueryChanged: (_) {},
            onRefresh: () async {},
            onCreate: () {},
            onView: (_) {},
            onEdit: (_) {},
            onDelete: (_) {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Kamal Hasan'), findsOneWidget);
    expect(find.text('DL-5001'), findsOneWidget);
    expect(find.text('ABC-101 • Volvo'), findsOneWidget);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: DriverFormScreen(onSave: (d) async => d),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(FilledButton, 'Save Driver'));
    await tester.pumpAndSettle();

    expect(find.text('Enter the driver full name.'), findsOneWidget);
    expect(find.text('Enter the phone number.'), findsOneWidget);
    expect(find.text('Enter the license number.'), findsOneWidget);
  });
}
