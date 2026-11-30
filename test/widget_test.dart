import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vms_frontend/app/app.dart';
import 'package:vms_frontend/core/theme/app_theme.dart';
import 'package:vms_frontend/features/dashboard/dashboard_screen.dart';
import 'package:vms_frontend/features/dashboard/dashboard_summary.dart';
import 'package:vms_frontend/features/drivers/driver.dart';
import 'package:vms_frontend/features/drivers/driver_form_screen.dart';
import 'package:vms_frontend/features/drivers/driver_list_screen.dart';
import 'package:vms_frontend/features/vehicles/maintenance_record.dart';
import 'package:vms_frontend/features/vehicles/vehicle.dart';
import 'package:vms_frontend/features/vehicles/vehicle_document.dart';
import 'package:vms_frontend/features/vehicles/vehicle_form_screen.dart';
import 'package:vms_frontend/features/vehicles/vehicle_list_screen.dart';
import 'package:vms_frontend/features/auth/widgets/magnetic_telemetry_field.dart';
import 'package:vms_frontend/features/vehicles/widgets/vehicle_documents_section.dart';
import 'package:vms_frontend/features/vehicles/widgets/vehicle_maintenance_section.dart';
import 'package:vms_frontend/shared/widgets/motion_kit.dart';
import 'package:vms_frontend/shared/widgets/stark_shell_scaffold.dart';

DashboardSummary _sampleSummary() => DashboardSummary(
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

void main() {
  testWidgets('Login validates required credentials and toggles theme cleanly', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const VmsApp());
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(FilledButton, 'Login'));
    await tester.pumpAndSettle();

    expect(find.text('Enter your work email.'), findsOneWidget);
    expect(find.text('Enter a password to continue.'), findsOneWidget);

    await tester.tap(find.byTooltip('Switch to Dark Mode'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Switch to Light Mode'), findsOneWidget);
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
    final summary = _sampleSummary();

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
    expect(find.text('Active Fleet'), findsAtLeastNWidgets(1));
    expect(find.text('Expired Docs'), findsOneWidget);
    expect(find.text('Expiring ≤30d'), findsOneWidget);
    expect(find.text('Maintenance Spend'), findsOneWidget);
    expect(find.text('BDT 48,500.00'), findsOneWidget);
    expect(find.text('Document Expiry Watchlist (≤30d)'), findsOneWidget);
    expect(find.text('Recent Maintenance'), findsOneWidget);
    expect(find.text('Quick Filter Shortcuts'), findsOneWidget);

    // Ratio KPIs + Breakdown progress bars ONLY (absolute cards omit bars):
    // Active Fleet (0.6), In Maintenance (0.2), Expired Docs (0.2),
    // Expiring <=30d (0.2), 30d Service Cost share (~0.299),
    // Truck (0.6), Van (0.4), Stark Logistics (1.0) => 8 total.
    final progressBars = tester
        .widgetList<AnimatedProgressFill>(find.byType(AnimatedProgressFill))
        .toList();
    expect(progressBars.length, equals(8));
    expect(progressBars[0].progress, closeTo(0.6, 0.001)); // 3/5 active
    expect(progressBars[1].progress, closeTo(0.2, 0.001)); // 1/5 maintenance
    expect(progressBars[2].progress, closeTo(0.2, 0.001)); // 1/5 expired
    expect(progressBars[3].progress, closeTo(0.2, 0.001)); // 1/5 expiring soon
    expect(progressBars[4].progress, closeTo(14500.0 / 48500.0, 0.001));

    await tester.tap(find.text('Expired Docs'));
    await tester.pumpAndSettle();
    expect(clickedExpiry, VehicleExpiryStatus.expired);

    await tester.tap(find.text('In Maintenance').first);
    await tester.pumpAndSettle();
    expect(clickedStatus, VehicleStatus.maintenance);

    clickedStatus = null;
    await tester.tap(find.text('In Maintenance').last);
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
    Vehicle? assignedVehicle;
    Vehicle? maintenanceVehicle;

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
            onAssignDriver: (v) => assignedVehicle = v,
            onManageMaintenance: (v) => maintenanceVehicle = v,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('ABC-101'), findsOneWidget);
    expect(find.text('DEF-202'), findsOneWidget);
    expect(find.text('Rahim Uddin'), findsOneWidget);
    expect(find.text('Assign driver'), findsOneWidget);
    expect(find.text('1 Expiring'), findsOneWidget);
    expect(find.text('1 Expired'), findsOneWidget);
    expect(find.text('Showing 1–10 of 12 vehicles'), findsOneWidget);
    expect(find.text('Page 1 of 2'), findsOneWidget);

    await tester.tap(find.text('Assign driver'));
    await tester.pumpAndSettle();
    expect(assignedVehicle?.id, '2');

    await tester.tap(find.byTooltip('Maintenance log').first);
    await tester.pumpAndSettle();
    expect(maintenanceVehicle?.id, '1');

    await tester.tap(find.byTooltip('Next page'));
    await tester.pumpAndSettle();
    expect(lastQuery?.page, 1);
  });

  testWidgets('VehicleFormScreen validates inputs and shows documents section', (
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

    expect(find.text('Vehicle Documents (0)'), findsOneWidget);
    expect(find.widgetWithText(OutlinedButton, 'Add Document'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();

    expect(find.text('Enter the vehicle number.'), findsOneWidget);
    expect(find.text('Enter the company.'), findsOneWidget);
    expect(find.text('Enter the vehicle type.'), findsOneWidget);
    expect(find.text('Enter the brand.'), findsOneWidget);
    expect(find.text('Enter the model.'), findsOneWidget);
  });

  testWidgets('VehicleDocumentsCard and VehicleMaintenanceCard expose edit actions', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    VehicleDocument? editedDoc;
    MaintenanceRecord? editedRecord;

    final doc = VehicleDocument(
      id: '10',
      vehicleId: '1',
      documentType: DocumentType.insurance,
      originalFilename: 'insurance.pdf',
      contentType: 'application/pdf',
      fileSize: 2048,
      expiryStatus: DocumentExpiryStatus.valid,
      uploadedAt: DateTime(2026, 11, 1),
    );

    final record = MaintenanceRecord(
      id: '20',
      vehicleId: '1',
      serviceDate: DateTime(2026, 11, 20),
      maintenanceType: 'Brake Repair',
      cost: 12500.0,
      vendor: 'Stark Garage',
      createdAt: DateTime(2026, 11, 20),
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: SingleChildScrollView(
            child: Column(
              children: [
                VehicleDocumentsCard(
                  docList: VehicleDocumentList(
                    vehicleId: '1',
                    expiringSoonDays: 30,
                    expiredCount: 0,
                    expiringSoonCount: 0,
                    validCount: 1,
                    noExpiryCount: 0,
                    documents: [doc],
                  ),
                  isBusy: false,
                  onUpload: () {},
                  onView: (_) {},
                  onDownload: (_) {},
                  onEdit: (d) => editedDoc = d,
                  onDelete: (_) {},
                ),
                VehicleMaintenanceCard(
                  history: MaintenanceHistory(
                    vehicleId: '1',
                    totalRecords: 1,
                    totalCost: 12500.0,
                    latestServiceDate: DateTime(2026, 11, 20),
                    records: [record],
                  ),
                  isBusy: false,
                  onAdd: () {},
                  onEdit: (r) => editedRecord = r,
                  onDelete: (_) {},
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Edit document'));
    await tester.pumpAndSettle();
    expect(editedDoc?.id, '10');

    await tester.tap(find.byTooltip('Edit record'));
    await tester.pumpAndSettle();
    expect(editedRecord?.id, '20');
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

  testWidgets('Responsive headers and cards render cleanly on mobile width', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    const page = PagedResult<Vehicle>(
      items: [
        Vehicle(
          id: '1',
          vehicleNumber: 'DHAKA-METRO-GA-11-4821',
          company: 'Stark Logistics',
          type: 'Truck',
          brand: 'Volvo',
          model: 'FH',
          status: 'ACTIVE',
        ),
      ],
      page: 0,
      size: 10,
      totalElements: 1,
      totalPages: 1,
      hasNext: false,
      hasPrevious: false,
      sortBy: 'vehicleNumber',
      sortDir: 'asc',
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: VehicleListScreen(
            result: page,
            query: const VehicleQuery(),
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

    expect(find.text('Vehicle List'), findsOneWidget);
    expect(find.text('DHAKA-METRO-GA-11-4821'), findsOneWidget);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: DriverListScreen(
            result: const PagedResult<Driver>(
              items: [
                Driver(
                  id: '1',
                  fullName: 'Kamal Hasan',
                  phone: '+8801711000111',
                  licenseNumber: 'DL-5001',
                  status: 'ACTIVE',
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
            ),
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

    expect(find.text('Drivers'), findsOneWidget);
    expect(find.text('Kamal Hasan'), findsOneWidget);
  });

  testWidgets(
    'Shell, Dashboard, and Lists render zero overflow across viewports and themes',
    (WidgetTester tester) async {
      final viewports = <Size>[
        const Size(1920, 1080),
        const Size(1440, 900),
        const Size(1024, 768),
        const Size(390, 844),
      ];
      final summary = _sampleSummary();
      const vehiclePage = PagedResult<Vehicle>(
        items: [
          Vehicle(
            id: '1',
            vehicleNumber: 'DHAKA-101',
            company: 'Stark Logistics',
            type: 'Truck',
            brand: 'Volvo',
            model: 'FH16',
            status: 'ACTIVE',
            expiryStatus: 'VALID',
          ),
        ],
        page: 0,
        size: 10,
        totalElements: 1,
        totalPages: 1,
        hasNext: false,
        hasPrevious: false,
        sortBy: 'vehicleNumber',
        sortDir: 'asc',
      );

      for (final theme in [AppTheme.lightTheme, AppTheme.darkTheme]) {
        for (final size in viewports) {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1.0;

          await tester.pumpWidget(
            MaterialApp(
              theme: theme,
              home: StarkShellScaffold(
                selectedTabIndex: 0,
                headerTitle: 'Overview',
                userEmail: 'admin@stark.com',
                onSignOut: () {},
                onRefresh: () async {},
                onTabSelected: (_) {},
                body: DashboardScreen(
                  summary: summary,
                  onNavigateToVehicles: ({status, expiryStatus}) {},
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

          await tester.pumpWidget(
            MaterialApp(
              theme: theme,
              home: StarkShellScaffold(
                selectedTabIndex: 1,
                headerTitle: 'Fleet Directory',
                onTabSelected: (_) {},
                body: VehicleListScreen(
                  result: vehiclePage,
                  query: const VehicleQuery(),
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
          expect(find.text('DHAKA-101'), findsOneWidget);
        }
      }

      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    },
  );

  testWidgets(
    'Geist typography tokens and playable MagneticTelemetryField react to pointer/clicks',
    (WidgetTester tester) async {
      expect(StarkTokens.uiFontFamily, equals('Geist'));
      expect(StarkTokens.displayFontFamily, equals('Geist'));
      expect(StarkTokens.monoFontFamily, equals('Geist Mono'));

      final controller = MagneticTelemetryController();
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: Listener(
              behavior: HitTestBehavior.translucent,
              onPointerHover: (e) => controller.updatePointer(e.localPosition),
              onPointerDown: (e) => controller.spawnRipple(e.localPosition),
              child: MagneticTelemetryField(
                controller: controller,
                isAuthenticating: false,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(controller.nodeCount, inInclusiveRange(55, 80));

      // Background click spawns sonar shockwave ripple without calling setState
      await tester.tapAt(const Offset(40, 40));
      await tester.pump();
      expect(controller.rippleCount, equals(1));
      expect(controller.rippleOrigins.first, equals(const Offset(40, 40)));

      // Auth wait state spawns expanding radar ripple from behind card
      controller.setAuthenticating(true);
      await tester.pump();
      expect(controller.rippleCount, equals(2));

      // Click outside login card on real LoginScreen does not break form input
      await tester.pumpWidget(const VmsApp());
      await tester.pumpAndSettle();
      await tester.tapAt(const Offset(16, 16));
      await tester.pump();
      await tester.tap(find.widgetWithText(FilledButton, 'Login'));
      await tester.pumpAndSettle();
      expect(find.text('Enter your work email.'), findsOneWidget);
    },
  );
}
