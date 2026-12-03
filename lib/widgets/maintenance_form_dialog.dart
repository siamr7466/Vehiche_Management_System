import 'dart:async';
import 'package:flutter/material.dart';
import '../constants/app_constants.dart';
import '../constants/app_theme.dart';
import '../models/maintenance_record.dart';
import '../models/vehicle.dart';
import 'app_dialog_header.dart';

class MaintenanceFormDialog extends StatefulWidget {
  final int? fixedVehicleId;
  final String? fixedVehicleNumber;
  final List<Vehicle> vehicles;
  final MaintenanceRecord? existingRecord;
  final FutureOr<void> Function(int vehicleId, MaintenanceRecord record) onSave;

  const MaintenanceFormDialog({
    super.key,
    this.fixedVehicleId,
    this.fixedVehicleNumber,
    this.vehicles = const [],
    this.existingRecord,
    required this.onSave,
  });

  @override
  State<MaintenanceFormDialog> createState() => _MaintenanceFormDialogState();
}

class _MaintenanceFormDialogState extends State<MaintenanceFormDialog> {
  final _formKey = GlobalKey<FormState>();
  int? _selectedVehicleId;
  late String _selectedType;
  late TextEditingController _dateController;
  late TextEditingController _costController;
  late TextEditingController _vendorController;
  late TextEditingController _odometerController;
  late TextEditingController _notesController;

  bool _isSubmitting = false;
  String? _errorMessage;

  bool get isEditing => widget.existingRecord != null;

  @override
  void initState() {
    super.initState();
    final r = widget.existingRecord;
    _selectedVehicleId = widget.fixedVehicleId ??
        r?.vehicleId ??
        (widget.vehicles.isNotEmpty ? widget.vehicles.first.id : null);

    _selectedType = (r != null && AppConstants.maintenanceTypes.contains(r.maintenanceType))
        ? r.maintenanceType
        : AppConstants.maintenanceTypes.first;

    final now = DateTime.now();
    final todayStr =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

    _dateController = TextEditingController(text: r?.serviceDate ?? todayStr);
    _costController = TextEditingController(text: r != null ? r.cost.toStringAsFixed(2) : '');
    _vendorController = TextEditingController(text: r?.workshopVendor ?? '');
    _odometerController = TextEditingController(text: r?.odometerKm?.toString() ?? '');
    _notesController = TextEditingController(text: r?.notes ?? '');
  }

  @override
  void dispose() {
    _dateController.dispose();
    _costController.dispose();
    _vendorController.dispose();
    _odometerController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final initial = DateTime.tryParse(_dateController.text) ?? DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) {
      _dateController.text =
          '${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedVehicleId == null) {
      setState(() => _errorMessage = 'Please select a vehicle.');
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    final record = MaintenanceRecord(
      id: widget.existingRecord?.id,
      vehicleId: _selectedVehicleId!,
      serviceDate: _dateController.text.trim(),
      maintenanceType: _selectedType,
      cost: double.tryParse(_costController.text.trim()) ?? 0.0,
      workshopVendor: _vendorController.text.trim(),
      odometerKm: int.tryParse(_odometerController.text.trim()),
      notes: _notesController.text.trim(),
    );

    try {
      await widget.onSave(_selectedVehicleId!, record);
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
          _errorMessage = e.toString().replaceFirst('Exception: ', '');
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.white,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AppDialogHeader(
                    icon: Icons.build_circle_outlined,
                    title: isEditing ? 'Edit Maintenance Record' : 'Record Vehicle Maintenance',
                    subtitle: widget.fixedVehicleNumber != null
                        ? 'Vehicle: ${widget.fixedVehicleNumber}'
                        : 'Log service date, repair type, cost, and workshop vendor',
                  ),
                  if (_errorMessage != null) ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      margin: const EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(
                        color: AppColors.deleteBg,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppColors.deleteBorder),
                      ),
                      child: Text(_errorMessage!, style: const TextStyle(color: AppColors.red, fontSize: 13)),
                    ),
                  ],
                  if (widget.fixedVehicleId == null && !isEditing) ...[
                    _label('Vehicle *'),
                    DropdownButtonFormField<int>(
                      initialValue: _selectedVehicleId,
                      isExpanded: true,
                      items: widget.vehicles
                          .where((v) => v.id != null)
                          .map((v) => DropdownMenuItem(
                                value: v.id,
                                child: Text(
                                  '${v.vehicleNumber} • ${v.brand} ${v.model}',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ))
                          .toList(),
                      onChanged: (v) => setState(() => _selectedVehicleId = v),
                      validator: (v) => v == null ? 'Select a vehicle' : null,
                    ),
                    const SizedBox(height: 14),
                  ],
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _label('Service Date *'),
                            TextFormField(
                              controller: _dateController,
                              readOnly: true,
                              onTap: _pickDate,
                              decoration: InputDecoration(
                                hintText: 'YYYY-MM-DD',
                                prefixIcon: const Icon(Icons.event_outlined),
                                suffixIcon: IconButton(
                                  icon: const Icon(Icons.calendar_today, size: 16),
                                  onPressed: _pickDate,
                                ),
                              ),
                              validator: (v) =>
                                  (v == null || v.trim().isEmpty) ? 'Date is required' : null,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _label('Maintenance Type *'),
                            DropdownButtonFormField<String>(
                              initialValue: _selectedType,
                              isExpanded: true,
                              items: AppConstants.maintenanceTypes
                                  .map((t) => DropdownMenuItem(
                                        value: t,
                                        child: Text(t, overflow: TextOverflow.ellipsis),
                                      ))
                                  .toList(),
                              onChanged: (v) {
                                if (v != null) setState(() => _selectedType = v);
                              },
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _label('Cost (\$) *'),
                            TextFormField(
                              controller: _costController,
                              keyboardType: const TextInputType.numberWithOptions(decimal: true),
                              decoration: const InputDecoration(
                                hintText: '0.00',
                                prefixIcon: Icon(Icons.attach_money_rounded),
                              ),
                              validator: (v) {
                                final parsed = double.tryParse((v ?? '').trim());
                                if (parsed == null || parsed < 0) {
                                  return 'Enter valid non-negative cost';
                                }
                                return null;
                              },
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _label('Odometer (km)'),
                            TextFormField(
                              controller: _odometerController,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                hintText: 'e.g. 24500',
                                prefixIcon: Icon(Icons.speed_outlined),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  _label('Workshop / Vendor *'),
                  TextFormField(
                    controller: _vendorController,
                    decoration: const InputDecoration(
                      hintText: 'e.g. Stark Auto Care Center',
                      prefixIcon: Icon(Icons.store_mall_directory_outlined),
                    ),
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? 'Workshop / vendor is required' : null,
                  ),
                  const SizedBox(height: 14),
                  _label('Service Notes'),
                  TextFormField(
                    controller: _notesController,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      hintText: 'Parts replaced, diagnostics, warranty notes...',
                    ),
                  ),
                  const SizedBox(height: 22),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      OutlinedButton(
                        onPressed: _isSubmitting ? null : () => Navigator.of(context).pop(),
                        child: const Text('Cancel'),
                      ),
                      const SizedBox(width: 12),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF2563EB),
                          foregroundColor: Colors.white,
                        ),
                        onPressed: _isSubmitting ? null : _submit,
                        icon: _isSubmitting
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                              )
                            : const Icon(Icons.save_outlined, size: 18),
                        label: Text(isEditing ? 'Update Record' : 'Save Maintenance'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(
          text,
          style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: Color(0xFF334155)),
        ),
      );
}
