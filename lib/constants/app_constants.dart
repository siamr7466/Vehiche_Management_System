class AppConstants {
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://localhost:8080',
  );

  static const String vehiclesEndpoint = '$apiBaseUrl/api/vehicles';
  static const String vehiclesSearchEndpoint =
      '$apiBaseUrl/api/vehicles/search';
  static const String driversEndpoint = '$apiBaseUrl/api/drivers';
  static const String documentsEndpoint = '$apiBaseUrl/api/documents';
  static const String maintenanceEndpoint = '$apiBaseUrl/api/maintenance';
  static const String dashboardSummaryEndpoint =
      '$apiBaseUrl/api/dashboard/summary';
  static const String authLoginEndpoint = '$apiBaseUrl/api/auth/login';
  static const String authLogoutEndpoint = '$apiBaseUrl/api/auth/logout';

  // Backward compatibility alias
  static const String baseUrl = vehiclesEndpoint;

  static const List<String> vehicleTypes = [
    'Car',
    'SUV',
    'Truck',
    'Motorcycle',
    'Van',
    'Bus',
  ];

  // Canonical Assignment 2 vehicle statuses
  static const List<String> vehicleStatuses = [
    'ACTIVE',
    'MAINTENANCE',
    'INACTIVE',
  ];

  static const List<String> driverStatuses = ['ACTIVE', 'ON_LEAVE', 'INACTIVE'];

  static const List<String> documentTypes = [
    'REGISTRATION',
    'TAX_TOKEN',
    'INSURANCE',
    'FITNESS_CERTIFICATE',
    'ROUTE_PERMIT',
    'OTHER',
  ];

  static const List<String> maintenanceTypes = [
    'Routine Service',
    'Oil Change',
    'Tire Replacement',
    'Brake Service',
    'Engine Repair',
    'Electrical',
    'Bodywork',
    'Inspection',
    'Other',
  ];

  static String normalizeVehicleStatus(String? status) {
    final clean = (status ?? 'ACTIVE').trim().toUpperCase().replaceAll(
      ' ',
      '_',
    );
    if (clean == 'UNDER_MAINTENANCE' || clean == 'MAINTENANCE') {
      return 'MAINTENANCE';
    }
    if (clean == 'INACTIVE') return 'INACTIVE';
    return 'ACTIVE';
  }

  static String vehicleStatusLabel(String status) {
    switch (normalizeVehicleStatus(status)) {
      case 'MAINTENANCE':
        return 'Maintenance';
      case 'INACTIVE':
        return 'Inactive';
      default:
        return 'Active';
    }
  }

  static String driverStatusLabel(String status) {
    switch (status.trim().toUpperCase()) {
      case 'ON_LEAVE':
        return 'On Leave';
      case 'INACTIVE':
        return 'Inactive';
      default:
        return 'Active';
    }
  }

  static String documentTypeLabel(String type) {
    switch (type.trim().toUpperCase()) {
      case 'REGISTRATION':
        return 'Registration';
      case 'TAX_TOKEN':
        return 'Tax Token';
      case 'INSURANCE':
        return 'Insurance';
      case 'FITNESS_CERTIFICATE':
        return 'Fitness Certificate';
      case 'ROUTE_PERMIT':
        return 'Route Permit';
      default:
        return 'Other';
    }
  }
}
