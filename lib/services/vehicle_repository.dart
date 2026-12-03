import 'dart:typed_data';
import '../models/dashboard_summary.dart';
import '../models/driver.dart';
import '../models/maintenance_record.dart';
import '../models/paged_response.dart';
import '../models/vehicle.dart';
import '../models/vehicle_document.dart';
import '../utils/picked_file_data.dart';
import 'api_service.dart';

/// Repository wrapping ApiService for clean separation between UI and Spring Boot REST endpoints.
class VehicleRepository {
  final ApiService _apiService = ApiService();

  Future<List<Vehicle>> getVehicles() => _apiService.getAllVehicles();

  Future<PagedResponse<Vehicle>> searchVehicles({
    String? search,
    String? type,
    String? status,
    int? driverId,
    String? expiryStatus,
    int page = 0,
    int size = 10,
    String sortBy = 'id',
    String sortDir = 'desc',
  }) => _apiService.searchVehicles(
    search: search,
    type: type,
    status: status,
    driverId: driverId,
    expiryStatus: expiryStatus,
    page: page,
    size: size,
    sortBy: sortBy,
    sortDir: sortDir,
  );

  Future<Vehicle> addVehicle(Vehicle vehicle) =>
      _apiService.createVehicle(vehicle);

  Future<Vehicle> updateVehicle(Vehicle vehicle) {
    if (vehicle.id == null) {
      throw Exception('Cannot update vehicle without an ID');
    }
    return _apiService.updateVehicle(vehicle.id!, vehicle);
  }

  Future<Vehicle> updateVehicleStatus(int id, String status) =>
      _apiService.updateVehicleStatus(id, status);

  Future<Vehicle> assignDriver(int vehicleId, int? driverId) =>
      _apiService.assignDriver(vehicleId, driverId);

  Future<void> deleteVehicle(int id) => _apiService.deleteVehicle(id);

  // Drivers
  Future<List<Driver>> getDrivers({String? search, String? status}) =>
      _apiService.getDrivers(search: search, status: status);

  Future<Driver> createDriver(Driver driver) =>
      _apiService.createDriver(driver);

  Future<Driver> updateDriver(Driver driver) {
    if (driver.id == null) {
      throw Exception('Cannot update driver without an ID');
    }
    return _apiService.updateDriver(driver.id!, driver);
  }

  Future<void> deleteDriver(int id) => _apiService.deleteDriver(id);

  // Documents
  Future<List<VehicleDocument>> getVehicleDocuments(int vehicleId) =>
      _apiService.getVehicleDocuments(vehicleId);

  Future<List<VehicleDocument>> getAllDocuments({
    String? expiryStatus,
    String? documentType,
  }) => _apiService.getAllDocuments(
    expiryStatus: expiryStatus,
    documentType: documentType,
  );

  Future<VehicleDocument> uploadVehicleDocument({
    required int vehicleId,
    required String documentType,
    String? documentNumber,
    String? issueDate,
    String? expiryDate,
    String? notes,
    PickedFileData? file,
  }) => _apiService.uploadVehicleDocument(
    vehicleId: vehicleId,
    documentType: documentType,
    documentNumber: documentNumber,
    issueDate: issueDate,
    expiryDate: expiryDate,
    notes: notes,
    file: file,
  );

  Future<VehicleDocument> updateVehicleDocument({
    required int documentId,
    required String documentType,
    String? documentNumber,
    String? issueDate,
    String? expiryDate,
    String? notes,
    PickedFileData? file,
  }) => _apiService.updateVehicleDocument(
    documentId: documentId,
    documentType: documentType,
    documentNumber: documentNumber,
    issueDate: issueDate,
    expiryDate: expiryDate,
    notes: notes,
    file: file,
  );

  Future<Uint8List> downloadDocumentBytes(int documentId) =>
      _apiService.downloadDocumentBytes(documentId);

  Future<void> deleteDocument(int documentId) =>
      _apiService.deleteDocument(documentId);

  // Maintenance
  Future<List<MaintenanceRecord>> getVehicleMaintenance(int vehicleId) =>
      _apiService.getVehicleMaintenance(vehicleId);

  Future<List<MaintenanceRecord>> getAllMaintenance({
    int? vehicleId,
    String? search,
  }) => _apiService.getAllMaintenance(vehicleId: vehicleId, search: search);

  Future<MaintenanceRecord> createMaintenance(
    int vehicleId,
    MaintenanceRecord record,
  ) => _apiService.createMaintenance(vehicleId, record);

  Future<MaintenanceRecord> updateMaintenance(MaintenanceRecord record) {
    if (record.id == null) {
      throw Exception('Cannot update maintenance record without an ID');
    }
    return _apiService.updateMaintenance(record.id!, record);
  }

  Future<void> deleteMaintenance(int recordId) =>
      _apiService.deleteMaintenance(recordId);

  // Dashboard
  Future<DashboardSummary> getDashboardSummary() =>
      _apiService.getDashboardSummary();
}
