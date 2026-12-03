class Driver {
  final int? id;
  final String fullName;
  final String licenseNumber;
  final String? licenseExpiryDate; // yyyy-MM-dd
  final String licenseExpiryStatus; // EXPIRED, EXPIRING_SOON, VALID, NONE
  final int? daysUntilLicenseExpiry;
  final String phone;
  final String? email;
  final String? address;
  final String status; // ACTIVE, ON_LEAVE, INACTIVE
  final String? notes;
  final int assignedVehicleCount;
  final List<String> assignedVehicleNumbers;

  Driver({
    this.id,
    required this.fullName,
    required this.licenseNumber,
    this.licenseExpiryDate,
    this.licenseExpiryStatus = 'NONE',
    this.daysUntilLicenseExpiry,
    required this.phone,
    this.email,
    this.address,
    this.status = 'ACTIVE',
    this.notes,
    this.assignedVehicleCount = 0,
    this.assignedVehicleNumbers = const [],
  });

  factory Driver.fromJson(Map<String, dynamic> json) {
    int? parseInt(dynamic v) =>
        v == null ? null : (v is int ? v : int.tryParse(v.toString()));

    final rawAssigned = json['assignedVehicleNumbers'];
    final List<String> assignedList = rawAssigned is List
        ? rawAssigned.map((e) => e.toString()).toList()
        : const [];

    return Driver(
      id: parseInt(json['id']),
      fullName: json['fullName']?.toString() ?? '',
      licenseNumber: json['licenseNumber']?.toString() ?? '',
      licenseExpiryDate: json['licenseExpiryDate']?.toString(),
      licenseExpiryStatus: json['licenseExpiryStatus']?.toString() ?? 'NONE',
      daysUntilLicenseExpiry: parseInt(json['daysUntilLicenseExpiry']),
      phone: json['phone']?.toString() ?? '',
      email: json['email']?.toString(),
      address: json['address']?.toString(),
      status: json['status']?.toString() ?? 'ACTIVE',
      notes: json['notes']?.toString(),
      assignedVehicleCount: parseInt(json['assignedVehicleCount']) ?? 0,
      assignedVehicleNumbers: assignedList,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'fullName': fullName.trim(),
      'licenseNumber': licenseNumber.trim().toUpperCase(),
      if (licenseExpiryDate != null && licenseExpiryDate!.isNotEmpty)
        'licenseExpiryDate': licenseExpiryDate,
      'phone': phone.trim(),
      if (email != null && email!.trim().isNotEmpty) 'email': email!.trim(),
      if (address != null && address!.trim().isNotEmpty) 'address': address!.trim(),
      'status': status,
      if (notes != null && notes!.trim().isNotEmpty) 'notes': notes!.trim(),
    };
  }
}
