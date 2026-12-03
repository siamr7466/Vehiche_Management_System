import 'maintenance_record.dart';
import 'vehicle_document.dart';

class DashboardSummary {
  final int totalVehicles;
  final int activeVehicles;
  final int maintenanceVehicles;
  final int inactiveVehicles;
  final int assignedVehicles;
  final int unassignedVehicles;
  final Map<String, int> vehiclesByType;

  final int totalDrivers;
  final int activeDrivers;
  final int expiredDriverLicenses;
  final int expiringSoonDriverLicenses;

  final int totalDocuments;
  final int expiredDocuments;
  final int expiringSoonDocuments;
  final int validDocuments;
  final List<VehicleDocument> expiringAlerts;

  final int totalMaintenanceRecords;
  final double totalMaintenanceCost;
  final double maintenanceCostLast30Days;
  final Map<String, double> costByMaintenanceType;
  final List<MaintenanceRecord> recentMaintenance;

  DashboardSummary({
    required this.totalVehicles,
    required this.activeVehicles,
    required this.maintenanceVehicles,
    required this.inactiveVehicles,
    required this.assignedVehicles,
    required this.unassignedVehicles,
    required this.vehiclesByType,
    required this.totalDrivers,
    required this.activeDrivers,
    required this.expiredDriverLicenses,
    required this.expiringSoonDriverLicenses,
    required this.totalDocuments,
    required this.expiredDocuments,
    required this.expiringSoonDocuments,
    required this.validDocuments,
    required this.expiringAlerts,
    required this.totalMaintenanceRecords,
    required this.totalMaintenanceCost,
    required this.maintenanceCostLast30Days,
    required this.costByMaintenanceType,
    required this.recentMaintenance,
  });

  factory DashboardSummary.fromJson(Map<String, dynamic> json) {
    int pInt(dynamic v) => v is int ? v : int.tryParse(v?.toString() ?? '') ?? 0;
    double pDouble(dynamic v) => v is num ? v.toDouble() : double.tryParse(v?.toString() ?? '') ?? 0.0;

    final rawByType = json['vehiclesByType'];
    final Map<String, int> byType = {};
    if (rawByType is Map) {
      rawByType.forEach((k, v) => byType[k.toString()] = pInt(v));
    }

    final rawCostByType = json['costByMaintenanceType'];
    final Map<String, double> costByType = {};
    if (rawCostByType is Map) {
      rawCostByType.forEach((k, v) => costByType[k.toString()] = pDouble(v));
    }

    final rawAlerts = json['expiringAlerts'];
    final alerts = rawAlerts is List
        ? rawAlerts.map((e) => VehicleDocument.fromJson(Map<String, dynamic>.from(e))).toList()
        : <VehicleDocument>[];

    final rawMaint = json['recentMaintenance'];
    final recentMaint = rawMaint is List
        ? rawMaint.map((e) => MaintenanceRecord.fromJson(Map<String, dynamic>.from(e))).toList()
        : <MaintenanceRecord>[];

    return DashboardSummary(
      totalVehicles: pInt(json['totalVehicles']),
      activeVehicles: pInt(json['activeVehicles']),
      maintenanceVehicles: pInt(json['maintenanceVehicles']),
      inactiveVehicles: pInt(json['inactiveVehicles']),
      assignedVehicles: pInt(json['assignedVehicles']),
      unassignedVehicles: pInt(json['unassignedVehicles']),
      vehiclesByType: byType,
      totalDrivers: pInt(json['totalDrivers']),
      activeDrivers: pInt(json['activeDrivers']),
      expiredDriverLicenses: pInt(json['expiredDriverLicenses']),
      expiringSoonDriverLicenses: pInt(json['expiringSoonDriverLicenses']),
      totalDocuments: pInt(json['totalDocuments']),
      expiredDocuments: pInt(json['expiredDocuments']),
      expiringSoonDocuments: pInt(json['expiringSoonDocuments']),
      validDocuments: pInt(json['validDocuments']),
      expiringAlerts: alerts,
      totalMaintenanceRecords: pInt(json['totalMaintenanceRecords']),
      totalMaintenanceCost: pDouble(json['totalMaintenanceCost']),
      maintenanceCostLast30Days: pDouble(json['maintenanceCostLast30Days']),
      costByMaintenanceType: costByType,
      recentMaintenance: recentMaint,
    );
  }
}
