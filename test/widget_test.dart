import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vehicle_management/data/mock_vehicles.dart';
import 'package:vehicle_management/main.dart';
import 'package:vehicle_management/screens/login_screen.dart';
import 'package:vehicle_management/screens/vehicle_list_screen.dart';
import 'package:vehicle_management/widgets/dashboard_overview_view.dart';
import 'package:vehicle_management/widgets/delete_confirmation_dialog.dart';
import 'package:vehicle_management/widgets/document_form_dialog.dart';
import 'package:vehicle_management/widgets/driver_form_dialog.dart';
import 'package:vehicle_management/widgets/expiry_badge.dart';
import 'package:vehicle_management/widgets/maintenance_form_dialog.dart';
import 'package:vehicle_management/widgets/status_badge.dart';
import 'package:vehicle_management/widgets/vehicle_details_dialog.dart';
import 'package:vehicle_management/widgets/vehicle_form_dialog.dart';

void main() {
  testWidgets('App renders LoginScreen without error', (WidgetTester tester) async {
    await tester.pumpWidget(const VehicleManagementApp());
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);
  });

  testWidgets('VehicleListScreen renders without error', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: VehicleListScreen(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(VehicleListScreen), findsOneWidget);
  });

  testWidgets('VehicleFormDialog renders without error', (WidgetTester tester) async {
    final vehicles = MockVehicleData.getInitialVehicles();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: VehicleFormDialog(
            existingVehicles: vehicles,
            onSave: (_) {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(VehicleFormDialog), findsOneWidget);
  });

  testWidgets('VehicleDetailsDialog renders without error', (WidgetTester tester) async {
    final vehicle = MockVehicleData.getInitialVehicles().first;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: VehicleDetailsDialog(
            vehicle: vehicle,
            onEdit: () {},
            onDelete: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(VehicleDetailsDialog), findsOneWidget);
    expect(find.text('Overview & Driver'), findsOneWidget);
  });

  testWidgets('DeleteConfirmationDialog renders without error', (WidgetTester tester) async {
    final vehicle = MockVehicleData.getInitialVehicles().first;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DeleteConfirmationDialog(
            vehicle: vehicle,
            onConfirm: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(DeleteConfirmationDialog), findsOneWidget);
  });

  testWidgets('DriverFormDialog, DocumentFormDialog, and MaintenanceFormDialog render cleanly',
      (WidgetTester tester) async {
    final vehicles = MockVehicleData.getInitialVehicles();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DriverFormDialog(onSave: (_) {}),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(DriverFormDialog), findsOneWidget);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DocumentFormDialog(
            vehicles: vehicles,
            onSave: ({
              required int vehicleId,
              required String documentType,
              String? documentNumber,
              String? issueDate,
              String? expiryDate,
              String? notes,
              file,
            }) {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(DocumentFormDialog), findsOneWidget);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MaintenanceFormDialog(
            vehicles: vehicles,
            onSave: (_, _) {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(MaintenanceFormDialog), findsOneWidget);
  });

  testWidgets('StatusBadge, ExpiryBadge, and DashboardOverviewView display correct states',
      (WidgetTester tester) async {
    final vehicles = MockVehicleData.getInitialVehicles();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              const StatusBadge(status: 'ACTIVE'),
              const StatusBadge(status: 'MAINTENANCE'),
              const StatusBadge(status: 'INACTIVE'),
              const ExpiryBadge(expiryStatus: 'EXPIRED', daysUntilExpiry: -5),
              const ExpiryBadge(expiryStatus: 'EXPIRING_SOON', daysUntilExpiry: 10),
              Expanded(
                child: DashboardOverviewView(
                  vehicles: vehicles,
                  onViewAllVehicles: () {},
                  onRegisterVehicle: () {},
                  onViewDetails: (_) {},
                ),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Active'), findsWidgets);
    expect(find.text('Maintenance'), findsWidgets);
    expect(find.text('Inactive'), findsWidgets);
    expect(find.text('Expired 5d ago'), findsOneWidget);
    expect(find.text('Expiring in 10d'), findsOneWidget);
  });
}
