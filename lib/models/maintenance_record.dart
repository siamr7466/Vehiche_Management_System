class MaintenanceRecord {
  final int? id;
  final int vehicleId;
  final String vehicleNumber;
  final String vehicleBrand;
  final String vehicleModel;
  final String serviceDate; // yyyy-MM-dd
  final String maintenanceType;
  final double cost;
  final String workshopVendor;
  final int? odometerKm;
  final String? notes;

  MaintenanceRecord({
    this.id,
    required this.vehicleId,
    this.vehicleNumber = '',
    this.vehicleBrand = '',
    this.vehicleModel = '',
    required this.serviceDate,
    required this.maintenanceType,
    required this.cost,
    required this.workshopVendor,
    this.odometerKm,
    this.notes,
  });

  factory MaintenanceRecord.fromJson(Map<String, dynamic> json) {
    int? parseInt(dynamic v) =>
        v == null ? null : (v is int ? v : int.tryParse(v.toString()));
    double parseDouble(dynamic v) {
      if (v == null) return 0.0;
      if (v is num) return v.toDouble();
      return double.tryParse(v.toString()) ?? 0.0;
    }

    return MaintenanceRecord(
      id: parseInt(json['id']),
      vehicleId: parseInt(json['vehicleId']) ?? 0,
      vehicleNumber: json['vehicleNumber']?.toString() ?? '',
      vehicleBrand: json['vehicleBrand']?.toString() ?? '',
      vehicleModel: json['vehicleModel']?.toString() ?? '',
      serviceDate: json['serviceDate']?.toString() ?? '',
      maintenanceType: json['maintenanceType']?.toString() ?? 'Routine Service',
      cost: parseDouble(json['cost']),
      workshopVendor: json['workshopVendor']?.toString() ?? '',
      odometerKm: parseInt(json['odometerKm']),
      notes: json['notes']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'serviceDate': serviceDate,
      'maintenanceType': maintenanceType.trim(),
      'cost': cost,
      'workshopVendor': workshopVendor.trim(),
      if (odometerKm != null) 'odometerKm': odometerKm,
      if (notes != null && notes!.trim().isNotEmpty) 'notes': notes!.trim(),
    };
  }
}
