import '../constants/app_constants.dart';

class Vehicle {
  final int? id;
  final String vehicleNumber;
  final String company;
  final String vehicleType;
  final String brand;
  final String model;
  final int year;
  final String ownerName;
  final String ownerContact;
  final String status;

  // Driver assignment summary
  final int? driverId;
  final String? driverName;
  final String? driverLicenseNumber;
  final String? driverPhone;

  // Document expiry summary
  final int documentCount;
  final int expiredDocumentsCount;
  final int expiringSoonDocumentsCount;
  final String documentAlertStatus; // EXPIRED, EXPIRING_SOON, VALID, NONE

  // Maintenance summary
  final int maintenanceCount;
  final double totalMaintenanceCost;
  final String? lastMaintenanceDate;

  Vehicle({
    this.id,
    required this.vehicleNumber,
    required this.company,
    required this.vehicleType,
    required this.brand,
    required this.model,
    int? year,
    String? ownerName,
    String? ownerContact,
    String status = 'ACTIVE',
    this.driverId,
    this.driverName,
    this.driverLicenseNumber,
    this.driverPhone,
    this.documentCount = 0,
    this.expiredDocumentsCount = 0,
    this.expiringSoonDocumentsCount = 0,
    this.documentAlertStatus = 'NONE',
    this.maintenanceCount = 0,
    this.totalMaintenanceCost = 0.0,
    this.lastMaintenanceDate,
  }) : year = year ?? DateTime.now().year,
       ownerName = ownerName ?? company,
       ownerContact = ownerContact ?? '',
       status = AppConstants.normalizeVehicleStatus(status);

  factory Vehicle.fromJson(Map<String, dynamic> json) {
    int? parseIntNullable(dynamic v) =>
        v == null ? null : (v is int ? v : int.tryParse(v.toString()));

    int parseIntDefault(dynamic v, int fallback) =>
        parseIntNullable(v) ?? fallback;

    double parseDoubleDefault(dynamic v, double fallback) {
      if (v == null) return fallback;
      if (v is num) return v.toDouble();
      return double.tryParse(v.toString()) ?? fallback;
    }

    final companyStr =
        json['company']?.toString() ??
        json['ownerName']?.toString() ??
        'Stark Logistics';

    return Vehicle(
      id: parseIntNullable(json['id']),
      vehicleNumber: json['vehicleNumber']?.toString() ?? '',
      company: companyStr,
      vehicleType:
          json['vehicleType']?.toString() ?? json['type']?.toString() ?? 'Car',
      brand: json['brand']?.toString() ?? '',
      model: json['model']?.toString() ?? '',
      year: parseIntDefault(json['year'], DateTime.now().year),
      ownerName: json['ownerName']?.toString() ?? companyStr,
      ownerContact: json['ownerContact']?.toString() ?? '',
      status: AppConstants.normalizeVehicleStatus(json['status']?.toString()),
      driverId: parseIntNullable(json['driverId']),
      driverName: json['driverName']?.toString(),
      driverLicenseNumber: json['driverLicenseNumber']?.toString(),
      driverPhone: json['driverPhone']?.toString(),
      documentCount: parseIntDefault(json['documentCount'], 0),
      expiredDocumentsCount: parseIntDefault(json['expiredDocumentsCount'], 0),
      expiringSoonDocumentsCount: parseIntDefault(
        json['expiringSoonDocumentsCount'],
        0,
      ),
      documentAlertStatus: json['documentAlertStatus']?.toString() ?? 'NONE',
      maintenanceCount: parseIntDefault(json['maintenanceCount'], 0),
      totalMaintenanceCost: parseDoubleDefault(
        json['totalMaintenanceCost'],
        0.0,
      ),
      lastMaintenanceDate: json['lastMaintenanceDate']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = {
      'vehicleNumber': vehicleNumber.trim().toUpperCase(),
      'company': company.trim(),
      'vehicleType': vehicleType,
      'brand': brand.trim(),
      'model': model.trim(),
      'year': year,
      'ownerName': ownerName.trim(),
      'ownerContact': ownerContact.trim(),
      'status': AppConstants.normalizeVehicleStatus(status),
    };
    if (id != null) {
      data['id'] = id;
    }
    if (driverId != null) {
      data['driverId'] = driverId;
    }
    return data;
  }

  Vehicle copyWith({
    int? id,
    String? vehicleNumber,
    String? company,
    String? vehicleType,
    String? brand,
    String? model,
    int? year,
    String? ownerName,
    String? ownerContact,
    String? status,
    int? driverId,
    String? driverName,
  }) {
    return Vehicle(
      id: id ?? this.id,
      vehicleNumber: vehicleNumber ?? this.vehicleNumber,
      company: company ?? this.company,
      vehicleType: vehicleType ?? this.vehicleType,
      brand: brand ?? this.brand,
      model: model ?? this.model,
      year: year ?? this.year,
      ownerName: ownerName ?? this.ownerName,
      ownerContact: ownerContact ?? this.ownerContact,
      status: status ?? this.status,
      driverId: driverId ?? this.driverId,
      driverName: driverName ?? this.driverName,
      driverLicenseNumber: driverLicenseNumber,
      driverPhone: driverPhone,
      documentCount: documentCount,
      expiredDocumentsCount: expiredDocumentsCount,
      expiringSoonDocumentsCount: expiringSoonDocumentsCount,
      documentAlertStatus: documentAlertStatus,
      maintenanceCount: maintenanceCount,
      totalMaintenanceCost: totalMaintenanceCost,
      lastMaintenanceDate: lastMaintenanceDate,
    );
  }
}
