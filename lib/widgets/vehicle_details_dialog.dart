import 'package:flutter/material.dart';
import '../constants/app_constants.dart';
import '../constants/app_theme.dart';
import '../models/driver.dart';
import '../models/maintenance_record.dart';
import '../models/vehicle.dart';
import '../models/vehicle_document.dart';
import '../services/vehicle_repository.dart';
import '../utils/file_helper.dart';
import 'app_dialog_header.dart';
import 'delete_action_button.dart';
import 'document_form_dialog.dart';
import 'expiry_badge.dart';
import 'maintenance_form_dialog.dart';
import 'registration_plate_badge.dart';
import 'status_badge.dart';

class VehicleDetailsDialog extends StatefulWidget {
  final Vehicle vehicle;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final int initialTab;
  final ValueChanged<Vehicle>? onVehicleUpdated;

  const VehicleDetailsDialog({
    super.key,
    required this.vehicle,
    required this.onEdit,
    required this.onDelete,
    this.initialTab = 0,
    this.onVehicleUpdated,
  });

  @override
  State<VehicleDetailsDialog> createState() => _VehicleDetailsDialogState();
}

class _VehicleDetailsDialogState extends State<VehicleDetailsDialog>
    with SingleTickerProviderStateMixin {
  final VehicleRepository _repository = VehicleRepository();
  late TabController _tabController;
  late Vehicle _vehicle;

  List<VehicleDocument> _documents = [];
  List<MaintenanceRecord> _maintenance = [];
  List<Driver> _drivers = [];
  bool _isLoadingSubData = false;
  bool _isUpdatingVehicle = false;

  @override
  void initState() {
    super.initState();
    _vehicle = widget.vehicle;
    _tabController = TabController(
      length: 3,
      vsync: this,
      initialIndex: widget.initialTab.clamp(0, 2),
    );
    if (_vehicle.id != null) {
      _loadVehicleSubData();
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadVehicleSubData() async {
    final vid = _vehicle.id;
    if (vid == null) return;
    setState(() => _isLoadingSubData = true);
    try {
      final results = await Future.wait([
        _repository.getVehicleDocuments(vid),
        _repository.getVehicleMaintenance(vid),
        _repository.getDrivers(),
      ]);
      if (!mounted) return;
      setState(() {
        _documents = results[0] as List<VehicleDocument>;
        _maintenance = results[1] as List<MaintenanceRecord>;
        _drivers = results[2] as List<Driver>;
        _isLoadingSubData = false;
      });
    } catch (_) {
      if (mounted) setState(() => _isLoadingSubData = false);
    }
  }

  Future<void> _changeStatus(String newStatus) async {
    if (_vehicle.id == null || newStatus == _vehicle.status) return;
    setState(() => _isUpdatingVehicle = true);
    try {
      final updated = await _repository.updateVehicleStatus(
        _vehicle.id!,
        newStatus,
      );
      if (!mounted) return;
      setState(() {
        _vehicle = updated;
        _isUpdatingVehicle = false;
      });
      widget.onVehicleUpdated?.call(updated);
      _showToast(
        'Status updated to ${AppConstants.vehicleStatusLabel(newStatus)}',
      );
    } catch (e) {
      if (mounted) {
        setState(() => _isUpdatingVehicle = false);
        _showToast(e.toString().replaceFirst('Exception: ', ''), isError: true);
      }
    }
  }

  Future<void> _assignDriver(int? driverId) async {
    if (_vehicle.id == null) return;
    setState(() => _isUpdatingVehicle = true);
    try {
      final updated = await _repository.assignDriver(_vehicle.id!, driverId);
      if (!mounted) return;
      setState(() {
        _vehicle = updated;
        _isUpdatingVehicle = false;
      });
      widget.onVehicleUpdated?.call(updated);
      _showToast(
        driverId == null
            ? 'Driver unassigned'
            : 'Driver assigned to ${_vehicle.vehicleNumber}',
      );
    } catch (e) {
      if (mounted) {
        setState(() => _isUpdatingVehicle = false);
        _showToast(e.toString().replaceFirst('Exception: ', ''), isError: true);
      }
    }
  }

  Future<void> _downloadDoc(VehicleDocument doc) async {
    if (doc.id == null || !doc.hasFile) return;
    try {
      final bytes = await _repository.downloadDocumentBytes(doc.id!);
      await downloadBytesFile(
        bytes,
        doc.fileName ?? 'document',
        doc.contentType ?? 'application/octet-stream',
      );
      _showToast('Downloaded ${doc.fileName ?? 'document'}');
    } catch (e) {
      _showToast(e.toString().replaceFirst('Exception: ', ''), isError: true);
    }
  }

  void _openDocumentForm([VehicleDocument? existing]) {
    if (_vehicle.id == null) return;
    showDialog(
      context: context,
      builder: (_) => DocumentFormDialog(
        fixedVehicleId: _vehicle.id,
        fixedVehicleNumber: _vehicle.vehicleNumber,
        existingDocument: existing,
        onSave:
            ({
              required int vehicleId,
              required String documentType,
              String? documentNumber,
              String? issueDate,
              String? expiryDate,
              String? notes,
              PickedFileData? file,
            }) async {
              if (existing?.id != null) {
                await _repository.updateVehicleDocument(
                  documentId: existing!.id!,
                  documentType: documentType,
                  documentNumber: documentNumber,
                  issueDate: issueDate,
                  expiryDate: expiryDate,
                  notes: notes,
                  file: file,
                );
              } else {
                await _repository.uploadVehicleDocument(
                  vehicleId: vehicleId,
                  documentType: documentType,
                  documentNumber: documentNumber,
                  issueDate: issueDate,
                  expiryDate: expiryDate,
                  notes: notes,
                  file: file,
                );
              }
              await _loadVehicleSubData();
              _refreshParentVehicle();
            },
      ),
    );
  }

  void _openMaintenanceForm([MaintenanceRecord? existing]) {
    if (_vehicle.id == null) return;
    showDialog(
      context: context,
      builder: (_) => MaintenanceFormDialog(
        fixedVehicleId: _vehicle.id,
        fixedVehicleNumber: _vehicle.vehicleNumber,
        existingRecord: existing,
        onSave: (vehicleId, record) async {
          if (existing?.id != null) {
            await _repository.updateMaintenance(record);
          } else {
            await _repository.createMaintenance(vehicleId, record);
          }
          await _loadVehicleSubData();
          _refreshParentVehicle();
        },
      ),
    );
  }

  Future<void> _refreshParentVehicle() async {
    if (_vehicle.id == null || widget.onVehicleUpdated == null) return;
    try {
      final all = await _repository.getVehicles();
      final match = all.where((v) => v.id == _vehicle.id).firstOrNull;
      if (match != null && mounted) {
        setState(() => _vehicle = match);
        widget.onVehicleUpdated?.call(match);
      }
    } catch (_) {}
  }

  void _showToast(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: const TextStyle(fontWeight: FontWeight.w600)),
        backgroundColor: isError ? AppColors.red : const Color(0xFF047857),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AppColors.white,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720, maxHeight: 680),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppDialogHeader(
                icon: Icons.directions_car_filled_rounded,
                title: '${_vehicle.brand} ${_vehicle.model}',
                subtitle:
                    'Plate: ${_vehicle.vehicleNumber} • ${_vehicle.company}',
                trailing: StatusBadge(status: _vehicle.status),
              ),

              TabBar(
                controller: _tabController,
                labelColor: const Color(0xFF2563EB),
                unselectedLabelColor: const Color(0xFF64748B),
                indicatorColor: const Color(0xFF2563EB),
                labelStyle: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
                tabs: [
                  const Tab(text: 'Overview & Driver'),
                  Tab(text: 'Documents (${_documents.length})'),
                  Tab(text: 'Maintenance (${_maintenance.length})'),
                ],
              ),
              const SizedBox(height: 16),

              Flexible(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    _buildOverviewTab(),
                    _buildDocumentsTab(),
                    _buildMaintenanceTab(),
                  ],
                ),
              ),

              const SizedBox(height: 16),
              const Divider(height: 1),
              const SizedBox(height: 14),
              Wrap(
                alignment: WrapAlignment.end,
                spacing: 12,
                runSpacing: 8,
                children: [
                  DeleteActionButton(
                    onPressed: () {
                      Navigator.of(context).pop();
                      widget.onDelete();
                    },
                  ),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF2563EB),
                      foregroundColor: Colors.white,
                    ),
                    icon: const Icon(Icons.edit_outlined, size: 16),
                    label: const Text('Edit Vehicle'),
                    onPressed: () {
                      Navigator.of(context).pop();
                      widget.onEdit();
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOverviewTab() {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: RegistrationPlateBadge(
              plateNumber: _vehicle.vehicleNumber,
              isLarge: true,
            ),
          ),
          const SizedBox(height: 18),

          // Quick Status Management Strip
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 10,
              children: [
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Vehicle Operational State',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    Text(
                      'Switch between ACTIVE, MAINTENANCE, and INACTIVE',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
                Wrap(
                  spacing: 8,
                  children: AppConstants.vehicleStatuses.map((status) {
                    final isCurrent = _vehicle.status == status;
                    return ChoiceChip(
                      label: Text(AppConstants.vehicleStatusLabel(status)),
                      selected: isCurrent,
                      onSelected: _isUpdatingVehicle
                          ? null
                          : (_) => _changeStatus(status),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Driver Assignment Card
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFEFF6FF),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFBFDBFE)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.badge_rounded,
                      color: Color(0xFF1D4ED8),
                      size: 19,
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      'Assigned Driver',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1E3A8A),
                      ),
                    ),
                    const Spacer(),
                    if (_vehicle.driverId != null)
                      TextButton(
                        onPressed: _isUpdatingVehicle
                            ? null
                            : () => _assignDriver(null),
                        child: const Text(
                          'Unassign',
                          style: TextStyle(
                            color: Color(0xFFDC2626),
                            fontSize: 12,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                if (_drivers.isNotEmpty)
                  DropdownButtonFormField<int?>(
                    initialValue: _drivers.any((d) => d.id == _vehicle.driverId)
                        ? _vehicle.driverId
                        : null,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                    ),
                    items: [
                      const DropdownMenuItem<int?>(
                        value: null,
                        child: Text('No Driver Assigned'),
                      ),
                      ..._drivers
                          .where((d) => d.id != null)
                          .map(
                            (d) => DropdownMenuItem<int?>(
                              value: d.id,
                              child: Text(
                                '${d.fullName} • ${d.licenseNumber} (${d.phone})',
                              ),
                            ),
                          ),
                    ],
                    onChanged: _isUpdatingVehicle
                        ? null
                        : (val) => _assignDriver(val),
                  )
                else
                  Text(
                    _vehicle.driverName != null
                        ? '${_vehicle.driverName} (${_vehicle.driverLicenseNumber ?? ''})'
                        : 'No driver assigned',
                    style: const TextStyle(
                      fontSize: 13,
                      color: Color(0xFF1E293B),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Core Vehicle Specifications
          Container(
            decoration: BoxDecoration(
              color: AppColors.softGray,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.border),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: Column(
              children: [
                _buildDetailRow(
                  Icons.business_outlined,
                  'Company',
                  _vehicle.company,
                ),
                const Divider(height: 1),
                _buildDetailRow(
                  Icons.category_outlined,
                  'Vehicle Type',
                  _vehicle.vehicleType,
                ),
                const Divider(height: 1),
                _buildDetailRow(
                  Icons.directions_car_outlined,
                  'Make & Model',
                  '${_vehicle.brand} ${_vehicle.model}',
                ),
                const Divider(height: 1),
                _buildDetailRow(
                  Icons.calendar_today_outlined,
                  'Manufacturing Year',
                  '${_vehicle.year}',
                ),
                const Divider(height: 1),
                _buildDetailRow(
                  Icons.person_outline,
                  'Registered Owner',
                  _vehicle.ownerName,
                ),
                const Divider(height: 1),
                _buildDetailRow(
                  Icons.phone_outlined,
                  'Owner Phone',
                  _vehicle.ownerContact,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDocumentsTab() {
    if (_isLoadingSubData) {
      return const Center(child: CircularProgressIndicator());
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Compliance & Expiry Tracking',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: Color(0xFF0F172A),
              ),
            ),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2563EB),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
              ),
              icon: const Icon(Icons.upload_file_rounded, size: 17),
              label: const Text(
                'Upload Document',
                style: TextStyle(fontSize: 12.5),
              ),
              onPressed: _vehicle.id != null ? () => _openDocumentForm() : null,
            ),
          ],
        ),
        const SizedBox(height: 12),
        Expanded(
          child: _documents.isEmpty
              ? const Center(
                  child: Text(
                    'No documents uploaded for this vehicle yet.\nClick "Upload Document" to add Registration, Tax Token, Insurance, or Fitness.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Color(0xFF64748B), fontSize: 13),
                  ),
                )
              : ListView.separated(
                  itemCount: _documents.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (_, index) {
                    final doc = _documents[index];
                    return Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: const Color(0xFFE2E8F0),
                              ),
                            ),
                            child: const Icon(
                              Icons.description_outlined,
                              color: Color(0xFF2563EB),
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 4,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    Text(
                                      AppConstants.documentTypeLabel(
                                        doc.documentType,
                                      ),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13.5,
                                        color: Color(0xFF0F172A),
                                      ),
                                    ),
                                    ExpiryBadge(
                                      expiryStatus: doc.expiryStatus,
                                      daysUntilExpiry: doc.daysUntilExpiry,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  [
                                    if (doc.documentNumber != null &&
                                        doc.documentNumber!.isNotEmpty)
                                      'No: ${doc.documentNumber}',
                                    if (doc.expiryDate != null)
                                      'Expires: ${doc.expiryDate}',
                                    if (doc.fileName != null)
                                      'File: ${doc.fileName}',
                                  ].join(' • '),
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Color(0xFF475569),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (doc.hasFile)
                            IconButton(
                              icon: const Icon(
                                Icons.download_rounded,
                                color: Color(0xFF0F766E),
                                size: 20,
                              ),
                              tooltip: 'Download File',
                              onPressed: () => _downloadDoc(doc),
                            ),
                          IconButton(
                            icon: const Icon(
                              Icons.edit_outlined,
                              color: Color(0xFF2563EB),
                              size: 19,
                            ),
                            tooltip: 'Edit Document',
                            onPressed: () => _openDocumentForm(doc),
                          ),
                          IconButton(
                            icon: const Icon(
                              Icons.delete_outline,
                              color: Color(0xFFDC2626),
                              size: 19,
                            ),
                            tooltip: 'Delete Document',
                            onPressed: () async {
                              if (doc.id != null) {
                                await _repository.deleteDocument(doc.id!);
                                await _loadVehicleSubData();
                                _refreshParentVehicle();
                              }
                            },
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildMaintenanceTab() {
    if (_isLoadingSubData) {
      return const Center(child: CircularProgressIndicator());
    }

    final totalCost = _maintenance.fold<double>(0.0, (sum, r) => sum + r.cost);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Service & Repair History',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF0F172A),
                  ),
                ),
                Text(
                  '${_maintenance.length} records • Total Cost: \$${totalCost.toStringAsFixed(2)}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF64748B),
                  ),
                ),
              ],
            ),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2563EB),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
              ),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text(
                'Record Maintenance',
                style: TextStyle(fontSize: 12.5),
              ),
              onPressed: _vehicle.id != null
                  ? () => _openMaintenanceForm()
                  : null,
            ),
          ],
        ),
        const SizedBox(height: 12),
        Expanded(
          child: _maintenance.isEmpty
              ? const Center(
                  child: Text(
                    'No maintenance history logged for this vehicle yet.',
                    style: TextStyle(color: Color(0xFF64748B), fontSize: 13),
                  ),
                )
              : ListView.separated(
                  itemCount: _maintenance.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (_, index) {
                    final rec = _maintenance[index];
                    return Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(9),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFFBEB),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: const Color(0xFFFDE68A),
                              ),
                            ),
                            child: const Icon(
                              Icons.build_rounded,
                              color: Color(0xFFD97706),
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      rec.maintenanceType,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13.5,
                                        color: Color(0xFF0F172A),
                                      ),
                                    ),
                                    Text(
                                      '\$${rec.cost.toStringAsFixed(2)}',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13.5,
                                        color: Color(0xFF047857),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  '${rec.serviceDate} • ${rec.workshopVendor}'
                                  '${rec.odometerKm != null ? ' • ${rec.odometerKm} km' : ''}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Color(0xFF475569),
                                  ),
                                ),
                                if (rec.notes != null &&
                                    rec.notes!.isNotEmpty) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    rec.notes!,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: Color(0xFF64748B),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          IconButton(
                            icon: const Icon(
                              Icons.edit_outlined,
                              color: Color(0xFF2563EB),
                              size: 18,
                            ),
                            onPressed: () => _openMaintenanceForm(rec),
                          ),
                          IconButton(
                            icon: const Icon(
                              Icons.delete_outline,
                              color: Color(0xFFDC2626),
                              size: 18,
                            ),
                            onPressed: () async {
                              if (rec.id != null) {
                                await _repository.deleteMaintenance(rec.id!);
                                await _loadVehicleSubData();
                                _refreshParentVehicle();
                              }
                            },
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildDetailRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        children: [
          Icon(icon, size: 16, color: AppColors.textSecondary),
          const SizedBox(width: 10),
          Text(label, style: AppTypography.caption.copyWith(fontSize: 13)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: AppTypography.bodyMedium,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
