import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import '../constants/app_constants.dart';
import '../models/dashboard_summary.dart';
import '../models/driver.dart';
import '../models/maintenance_record.dart';
import '../models/paged_response.dart';
import '../models/vehicle.dart';
import '../models/vehicle_document.dart';
import '../utils/picked_file_data.dart';
import 'auth_service.dart';

class ApiService {
  final String _baseUrl = AppConstants.vehiclesEndpoint;

  Map<String, String> get _headers {
    final headers = {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    if (AuthService.authToken != null && AuthService.authToken!.isNotEmpty) {
      headers['Authorization'] = 'Bearer ${AuthService.authToken}';
    }
    return headers;
  }

  Map<String, String> get _authOnlyHeaders {
    final headers = <String, String>{'Accept': 'application/json'};
    if (AuthService.authToken != null && AuthService.authToken!.isNotEmpty) {
      headers['Authorization'] = 'Bearer ${AuthService.authToken}';
    }
    return headers;
  }

  // ==================== VEHICLES ====================

  Future<List<Vehicle>> getAllVehicles() async {
    try {
      final response = await http
          .get(Uri.parse(_baseUrl), headers: _headers)
          .timeout(const Duration(seconds: 45));

      if (response.statusCode == 200) {
        final List<dynamic> jsonList = jsonDecode(response.body);
        return jsonList.map((json) => Vehicle.fromJson(json)).toList();
      } else if (response.statusCode == 401) {
        throw Exception(
          'Session expired or unauthorized. Please sign in again.',
        );
      } else {
        final error = _extractErrorMessage(response.body);
        throw Exception(
          error ?? 'Failed to load vehicles (${response.statusCode})',
        );
      }
    } catch (e) {
      if (e.toString().contains('Session expired')) rethrow;
      throw Exception('Could not connect to backend server: $e');
    }
  }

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
  }) async {
    final queryParams = <String, String>{
      'page': '$page',
      'size': '$size',
      'sortBy': sortBy,
      'sortDir': sortDir,
    };
    if (search != null && search.trim().isNotEmpty) {
      queryParams['search'] = search.trim();
    }
    if (type != null && type != 'All') queryParams['type'] = type;
    if (status != null && status != 'All') queryParams['status'] = status;
    if (driverId != null) queryParams['driverId'] = '$driverId';
    if (expiryStatus != null && expiryStatus != 'All') {
      queryParams['expiryStatus'] = expiryStatus;
    }

    final uri = Uri.parse(
      AppConstants.vehiclesSearchEndpoint,
    ).replace(queryParameters: queryParams);
    final response = await http
        .get(uri, headers: _headers)
        .timeout(const Duration(seconds: 45));
    _throwIfError(response, 'Failed to search vehicles');

    final Map<String, dynamic> data = jsonDecode(response.body);
    final List<dynamic> rawContent = data['content'] ?? [];
    return PagedResponse<Vehicle>(
      content: rawContent
          .map((e) => Vehicle.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      page: (data['page'] as num?)?.toInt() ?? 0,
      size: (data['size'] as num?)?.toInt() ?? size,
      totalElements: (data['totalElements'] as num?)?.toInt() ?? 0,
      totalPages: (data['totalPages'] as num?)?.toInt() ?? 0,
      first: data['first'] == true,
      last: data['last'] == true,
      sortBy: data['sortBy']?.toString() ?? sortBy,
      sortDir: data['sortDir']?.toString() ?? sortDir,
    );
  }

  Future<Vehicle> createVehicle(Vehicle vehicle) async {
    final response = await http
        .post(
          Uri.parse(_baseUrl),
          headers: _headers,
          body: jsonEncode(vehicle.toJson()),
        )
        .timeout(const Duration(seconds: 45));

    if (response.statusCode == 201 || response.statusCode == 200) {
      return Vehicle.fromJson(jsonDecode(response.body));
    }
    _throwIfError(response, 'Failed to add vehicle');
    throw Exception('Unexpected error');
  }

  Future<Vehicle> updateVehicle(int id, Vehicle vehicle) async {
    final response = await http
        .put(
          Uri.parse('$_baseUrl/$id'),
          headers: _headers,
          body: jsonEncode(vehicle.toJson()),
        )
        .timeout(const Duration(seconds: 45));

    if (response.statusCode == 200) {
      return Vehicle.fromJson(jsonDecode(response.body));
    }
    _throwIfError(response, 'Failed to update vehicle');
    throw Exception('Unexpected error');
  }

  Future<Vehicle> updateVehicleStatus(int id, String status) async {
    final response = await http
        .patch(
          Uri.parse('$_baseUrl/$id/status'),
          headers: _headers,
          body: jsonEncode({'status': status}),
        )
        .timeout(const Duration(seconds: 45));

    if (response.statusCode == 200) {
      return Vehicle.fromJson(jsonDecode(response.body));
    }
    _throwIfError(response, 'Failed to update status');
    throw Exception('Unexpected error');
  }

  Future<Vehicle> assignDriver(int vehicleId, int? driverId) async {
    final response = await http
        .put(
          Uri.parse('$_baseUrl/$vehicleId/driver'),
          headers: _headers,
          body: jsonEncode({'driverId': driverId}),
        )
        .timeout(const Duration(seconds: 45));

    if (response.statusCode == 200) {
      return Vehicle.fromJson(jsonDecode(response.body));
    }
    _throwIfError(response, 'Failed to assign driver');
    throw Exception('Unexpected error');
  }

  Future<void> deleteVehicle(int id) async {
    final response = await http
        .delete(Uri.parse('$_baseUrl/$id'), headers: _headers)
        .timeout(const Duration(seconds: 45));

    if (response.statusCode == 204 || response.statusCode == 200) return;
    _throwIfError(response, 'Failed to delete vehicle');
  }

  // ==================== DRIVERS ====================

  Future<List<Driver>> getDrivers({String? search, String? status}) async {
    final queryParams = <String, String>{};
    if (search != null && search.trim().isNotEmpty) {
      queryParams['search'] = search.trim();
    }
    if (status != null && status != 'All') queryParams['status'] = status;

    final uri = Uri.parse(
      AppConstants.driversEndpoint,
    ).replace(queryParameters: queryParams.isEmpty ? null : queryParams);
    final response = await http
        .get(uri, headers: _headers)
        .timeout(const Duration(seconds: 45));
    _throwIfError(response, 'Failed to load drivers');

    final List<dynamic> jsonList = jsonDecode(response.body);
    return jsonList
        .map((e) => Driver.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<Driver> createDriver(Driver driver) async {
    final response = await http
        .post(
          Uri.parse(AppConstants.driversEndpoint),
          headers: _headers,
          body: jsonEncode(driver.toJson()),
        )
        .timeout(const Duration(seconds: 45));

    if (response.statusCode == 201 || response.statusCode == 200) {
      return Driver.fromJson(jsonDecode(response.body));
    }
    _throwIfError(response, 'Failed to create driver');
    throw Exception('Unexpected error');
  }

  Future<Driver> updateDriver(int id, Driver driver) async {
    final response = await http
        .put(
          Uri.parse('${AppConstants.driversEndpoint}/$id'),
          headers: _headers,
          body: jsonEncode(driver.toJson()),
        )
        .timeout(const Duration(seconds: 45));

    if (response.statusCode == 200) {
      return Driver.fromJson(jsonDecode(response.body));
    }
    _throwIfError(response, 'Failed to update driver');
    throw Exception('Unexpected error');
  }

  Future<void> deleteDriver(int id) async {
    final response = await http
        .delete(
          Uri.parse('${AppConstants.driversEndpoint}/$id'),
          headers: _headers,
        )
        .timeout(const Duration(seconds: 45));

    if (response.statusCode == 204 || response.statusCode == 200) return;
    _throwIfError(response, 'Failed to delete driver');
  }

  // ==================== VEHICLE DOCUMENTS ====================

  Future<List<VehicleDocument>> getVehicleDocuments(int vehicleId) async {
    final response = await http
        .get(Uri.parse('$_baseUrl/$vehicleId/documents'), headers: _headers)
        .timeout(const Duration(seconds: 45));
    _throwIfError(response, 'Failed to load vehicle documents');

    final List<dynamic> jsonList = jsonDecode(response.body);
    return jsonList
        .map((e) => VehicleDocument.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<List<VehicleDocument>> getAllDocuments({
    String? expiryStatus,
    String? documentType,
  }) async {
    final queryParams = <String, String>{};
    if (expiryStatus != null && expiryStatus != 'All') {
      queryParams['expiryStatus'] = expiryStatus;
    }
    if (documentType != null && documentType != 'All') {
      queryParams['documentType'] = documentType;
    }

    final uri = Uri.parse(
      AppConstants.documentsEndpoint,
    ).replace(queryParameters: queryParams.isEmpty ? null : queryParams);
    final response = await http
        .get(uri, headers: _headers)
        .timeout(const Duration(seconds: 45));
    _throwIfError(response, 'Failed to load documents');

    final List<dynamic> jsonList = jsonDecode(response.body);
    return jsonList
        .map((e) => VehicleDocument.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<VehicleDocument> uploadVehicleDocument({
    required int vehicleId,
    required String documentType,
    String? documentNumber,
    String? issueDate,
    String? expiryDate,
    String? notes,
    PickedFileData? file,
  }) async {
    final request = http.MultipartRequest(
      'POST',
      Uri.parse('$_baseUrl/$vehicleId/documents'),
    );
    request.headers.addAll(_authOnlyHeaders);
    request.fields['documentType'] = documentType;
    if (documentNumber != null && documentNumber.isNotEmpty) {
      request.fields['documentNumber'] = documentNumber;
    }
    if (issueDate != null && issueDate.isNotEmpty) {
      request.fields['issueDate'] = issueDate;
    }
    if (expiryDate != null && expiryDate.isNotEmpty) {
      request.fields['expiryDate'] = expiryDate;
    }
    if (notes != null && notes.isNotEmpty) request.fields['notes'] = notes;

    if (file != null) {
      request.files.add(
        http.MultipartFile.fromBytes('file', file.bytes, filename: file.name),
      );
    }

    final streamed = await request.send().timeout(const Duration(seconds: 60));
    final response = await http.Response.fromStream(streamed);
    if (response.statusCode == 201 || response.statusCode == 200) {
      return VehicleDocument.fromJson(jsonDecode(response.body));
    }
    _throwIfError(response, 'Failed to upload document');
    throw Exception('Unexpected error');
  }

  Future<VehicleDocument> updateVehicleDocument({
    required int documentId,
    required String documentType,
    String? documentNumber,
    String? issueDate,
    String? expiryDate,
    String? notes,
    PickedFileData? file,
  }) async {
    final request = http.MultipartRequest(
      'PUT',
      Uri.parse('${AppConstants.documentsEndpoint}/$documentId'),
    );
    request.headers.addAll(_authOnlyHeaders);
    request.fields['documentType'] = documentType;
    if (documentNumber != null) {
      request.fields['documentNumber'] = documentNumber;
    }
    if (issueDate != null && issueDate.isNotEmpty) {
      request.fields['issueDate'] = issueDate;
    }
    if (expiryDate != null && expiryDate.isNotEmpty) {
      request.fields['expiryDate'] = expiryDate;
    }
    if (notes != null) request.fields['notes'] = notes;

    if (file != null) {
      request.files.add(
        http.MultipartFile.fromBytes('file', file.bytes, filename: file.name),
      );
    }

    final streamed = await request.send().timeout(const Duration(seconds: 60));
    final response = await http.Response.fromStream(streamed);
    if (response.statusCode == 200) {
      return VehicleDocument.fromJson(jsonDecode(response.body));
    }
    _throwIfError(response, 'Failed to update document');
    throw Exception('Unexpected error');
  }

  Future<Uint8List> downloadDocumentBytes(int documentId) async {
    final response = await http
        .get(
          Uri.parse('${AppConstants.documentsEndpoint}/$documentId/download'),
          headers: _authOnlyHeaders,
        )
        .timeout(const Duration(seconds: 60));

    if (response.statusCode == 200) {
      return response.bodyBytes;
    }
    _throwIfError(response, 'Failed to download document');
    throw Exception('Unexpected error');
  }

  Future<void> deleteDocument(int documentId) async {
    final response = await http
        .delete(
          Uri.parse('${AppConstants.documentsEndpoint}/$documentId'),
          headers: _headers,
        )
        .timeout(const Duration(seconds: 45));
    if (response.statusCode == 204 || response.statusCode == 200) return;
    _throwIfError(response, 'Failed to delete document');
  }

  // ==================== MAINTENANCE ====================

  Future<List<MaintenanceRecord>> getVehicleMaintenance(int vehicleId) async {
    final response = await http
        .get(Uri.parse('$_baseUrl/$vehicleId/maintenance'), headers: _headers)
        .timeout(const Duration(seconds: 45));
    _throwIfError(response, 'Failed to load maintenance history');

    final List<dynamic> jsonList = jsonDecode(response.body);
    return jsonList
        .map((e) => MaintenanceRecord.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<List<MaintenanceRecord>> getAllMaintenance({
    int? vehicleId,
    String? search,
  }) async {
    final queryParams = <String, String>{};
    if (vehicleId != null) queryParams['vehicleId'] = '$vehicleId';
    if (search != null && search.trim().isNotEmpty) {
      queryParams['search'] = search.trim();
    }

    final uri = Uri.parse(
      AppConstants.maintenanceEndpoint,
    ).replace(queryParameters: queryParams.isEmpty ? null : queryParams);
    final response = await http
        .get(uri, headers: _headers)
        .timeout(const Duration(seconds: 45));
    _throwIfError(response, 'Failed to load maintenance records');

    final List<dynamic> jsonList = jsonDecode(response.body);
    return jsonList
        .map((e) => MaintenanceRecord.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<MaintenanceRecord> createMaintenance(
    int vehicleId,
    MaintenanceRecord record,
  ) async {
    final response = await http
        .post(
          Uri.parse('$_baseUrl/$vehicleId/maintenance'),
          headers: _headers,
          body: jsonEncode(record.toJson()),
        )
        .timeout(const Duration(seconds: 45));

    if (response.statusCode == 201 || response.statusCode == 200) {
      return MaintenanceRecord.fromJson(jsonDecode(response.body));
    }
    _throwIfError(response, 'Failed to record maintenance');
    throw Exception('Unexpected error');
  }

  Future<MaintenanceRecord> updateMaintenance(
    int recordId,
    MaintenanceRecord record,
  ) async {
    final response = await http
        .put(
          Uri.parse('${AppConstants.maintenanceEndpoint}/$recordId'),
          headers: _headers,
          body: jsonEncode(record.toJson()),
        )
        .timeout(const Duration(seconds: 45));

    if (response.statusCode == 200) {
      return MaintenanceRecord.fromJson(jsonDecode(response.body));
    }
    _throwIfError(response, 'Failed to update maintenance');
    throw Exception('Unexpected error');
  }

  Future<void> deleteMaintenance(int recordId) async {
    final response = await http
        .delete(
          Uri.parse('${AppConstants.maintenanceEndpoint}/$recordId'),
          headers: _headers,
        )
        .timeout(const Duration(seconds: 45));
    if (response.statusCode == 204 || response.statusCode == 200) return;
    _throwIfError(response, 'Failed to delete maintenance record');
  }

  // ==================== DASHBOARD ====================

  Future<DashboardSummary> getDashboardSummary() async {
    final response = await http
        .get(
          Uri.parse(AppConstants.dashboardSummaryEndpoint),
          headers: _headers,
        )
        .timeout(const Duration(seconds: 45));
    _throwIfError(response, 'Failed to load dashboard summary');

    return DashboardSummary.fromJson(jsonDecode(response.body));
  }

  // ==================== HELPERS ====================

  void _throwIfError(http.Response response, String defaultPrefix) {
    if (response.statusCode >= 200 && response.statusCode < 300) return;
    if (response.statusCode == 401) {
      throw Exception('Session expired or unauthorized. Please sign in again.');
    }
    final extracted = _extractErrorMessage(response.body);
    throw Exception(extracted ?? '$defaultPrefix (${response.statusCode})');
  }

  String? _extractErrorMessage(String responseBody) {
    try {
      final decoded = jsonDecode(responseBody);
      if (decoded is Map<String, dynamic>) {
        if (decoded['validationErrors'] is List &&
            (decoded['validationErrors'] as List).isNotEmpty) {
          return (decoded['validationErrors'] as List).join(', ');
        }
        return decoded['message']?.toString() ?? decoded['error']?.toString();
      }
    } catch (_) {}
    return null;
  }
}
