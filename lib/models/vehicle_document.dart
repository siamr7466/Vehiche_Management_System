class VehicleDocument {
  final int? id;
  final int vehicleId;
  final String vehicleNumber;
  final String documentType;
  final String? documentNumber;
  final String? issueDate;
  final String? expiryDate;
  final String? fileName;
  final String? contentType;
  final int? fileSize;
  final bool hasFile;
  final String expiryStatus; // EXPIRED, EXPIRING_SOON, VALID, NONE
  final int? daysUntilExpiry;
  final String? notes;

  VehicleDocument({
    this.id,
    required this.vehicleId,
    this.vehicleNumber = '',
    required this.documentType,
    this.documentNumber,
    this.issueDate,
    this.expiryDate,
    this.fileName,
    this.contentType,
    this.fileSize,
    this.hasFile = false,
    this.expiryStatus = 'NONE',
    this.daysUntilExpiry,
    this.notes,
  });

  factory VehicleDocument.fromJson(Map<String, dynamic> json) {
    int? parseInt(dynamic v) =>
        v == null ? null : (v is int ? v : int.tryParse(v.toString()));

    return VehicleDocument(
      id: parseInt(json['id']),
      vehicleId: parseInt(json['vehicleId']) ?? 0,
      vehicleNumber: json['vehicleNumber']?.toString() ?? '',
      documentType: json['documentType']?.toString() ?? 'OTHER',
      documentNumber: json['documentNumber']?.toString(),
      issueDate: json['issueDate']?.toString(),
      expiryDate: json['expiryDate']?.toString(),
      fileName: json['fileName']?.toString(),
      contentType: json['contentType']?.toString(),
      fileSize: parseInt(json['fileSize']),
      hasFile: json['hasFile'] == true,
      expiryStatus: json['expiryStatus']?.toString() ?? 'NONE',
      daysUntilExpiry: parseInt(json['daysUntilExpiry']),
      notes: json['notes']?.toString(),
    );
  }
}
