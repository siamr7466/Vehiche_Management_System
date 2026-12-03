import 'dart:async';
import 'package:flutter/material.dart';
import '../constants/app_constants.dart';
import '../constants/app_theme.dart';
import '../models/vehicle.dart';
import '../models/vehicle_document.dart';
import '../utils/file_helper.dart';
import 'app_dialog_header.dart';

class DocumentFormDialog extends StatefulWidget {
  final int? fixedVehicleId;
  final String? fixedVehicleNumber;
  final List<Vehicle> vehicles;
  final VehicleDocument? existingDocument;
  final FutureOr<void> Function({
    required int vehicleId,
    required String documentType,
    String? documentNumber,
    String? issueDate,
    String? expiryDate,
    String? notes,
    PickedFileData? file,
  }) onSave;

  const DocumentFormDialog({
    super.key,
    this.fixedVehicleId,
    this.fixedVehicleNumber,
    this.vehicles = const [],
    this.existingDocument,
    required this.onSave,
  });

  @override
  State<DocumentFormDialog> createState() => _DocumentFormDialogState();
}

class _DocumentFormDialogState extends State<DocumentFormDialog> {
  final _formKey = GlobalKey<FormState>();
  int? _selectedVehicleId;
  late String _selectedDocType;
  late TextEditingController _docNumberController;
  late TextEditingController _issueDateController;
  late TextEditingController _expiryDateController;
  late TextEditingController _notesController;

  PickedFileData? _pickedFile;
  bool _isSubmitting = false;
  String? _errorMessage;

  bool get isEditing => widget.existingDocument != null;

  @override
  void initState() {
    super.initState();
    final d = widget.existingDocument;
    _selectedVehicleId = widget.fixedVehicleId ??
        d?.vehicleId ??
        (widget.vehicles.isNotEmpty ? widget.vehicles.first.id : null);

    _selectedDocType = (d != null && AppConstants.documentTypes.contains(d.documentType))
        ? d.documentType
        : AppConstants.documentTypes.first;

    _docNumberController = TextEditingController(text: d?.documentNumber ?? '');
    _issueDateController = TextEditingController(text: d?.issueDate ?? '');
    _expiryDateController = TextEditingController(text: d?.expiryDate ?? '');
    _notesController = TextEditingController(text: d?.notes ?? '');
  }

  @override
  void dispose() {
    _docNumberController.dispose();
    _issueDateController.dispose();
    _expiryDateController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickDate(TextEditingController controller, {bool defaultFuture = false}) async {
    final now = DateTime.now();
    final initial = DateTime.tryParse(controller.text) ??
        (defaultFuture ? now.add(const Duration(days: 365)) : now);
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateTime(2050),
    );
    if (picked != null) {
      controller.text =
          '${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
    }
  }

  Future<void> _pickFile() async {
    final file = await pickDocumentFile();
    if (file != null && mounted) {
      setState(() => _pickedFile = file);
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

    try {
      await widget.onSave(
        vehicleId: _selectedVehicleId!,
        documentType: _selectedDocType,
        documentNumber: _docNumberController.text.trim(),
        issueDate: _issueDateController.text.trim(),
        expiryDate: _expiryDateController.text.trim(),
        notes: _notesController.text.trim(),
        file: _pickedFile,
      );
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
                    icon: Icons.upload_file_rounded,
                    title: isEditing ? 'Update Document' : 'Upload Vehicle Document',
                    subtitle: widget.fixedVehicleNumber != null
                        ? 'Vehicle: ${widget.fixedVehicleNumber}'
                        : 'Attach compliance documents and track expiry dates',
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
                            _label('Document Type *'),
                            DropdownButtonFormField<String>(
                              initialValue: _selectedDocType,
                              isExpanded: true,
                              items: AppConstants.documentTypes
                                  .map((t) => DropdownMenuItem(
                                        value: t,
                                        child: Text(
                                          AppConstants.documentTypeLabel(t),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ))
                                  .toList(),
                              onChanged: (v) {
                                if (v != null) setState(() => _selectedDocType = v);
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
                            _label('Document Number'),
                            TextFormField(
                              controller: _docNumberController,
                              decoration: const InputDecoration(
                                hintText: 'e.g. INS-2026-991',
                                prefixIcon: Icon(Icons.numbers_rounded),
                              ),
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
                            _label('Issue Date'),
                            TextFormField(
                              controller: _issueDateController,
                              readOnly: true,
                              onTap: () => _pickDate(_issueDateController),
                              decoration: InputDecoration(
                                hintText: 'YYYY-MM-DD',
                                prefixIcon: const Icon(Icons.date_range_outlined),
                                suffixIcon: IconButton(
                                  icon: const Icon(Icons.calendar_today, size: 16),
                                  onPressed: () => _pickDate(_issueDateController),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _label('Expiry Date *'),
                            TextFormField(
                              controller: _expiryDateController,
                              readOnly: true,
                              onTap: () => _pickDate(_expiryDateController, defaultFuture: true),
                              decoration: InputDecoration(
                                hintText: 'YYYY-MM-DD',
                                prefixIcon: const Icon(Icons.event_busy_outlined),
                                suffixIcon: IconButton(
                                  icon: const Icon(Icons.calendar_today, size: 16),
                                  onPressed: () =>
                                      _pickDate(_expiryDateController, defaultFuture: true),
                                ),
                              ),
                              validator: (v) => (v == null || v.trim().isEmpty)
                                  ? 'Expiry date is required'
                                  : null,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _label('Document File (PDF, Image, or Text)'),
                  InkWell(
                    onTap: _pickFile,
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: _pickedFile != null
                              ? const Color(0xFF2563EB)
                              : const Color(0xFFCBD5E1),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            _pickedFile != null ? Icons.check_circle_rounded : Icons.attach_file_rounded,
                            color: _pickedFile != null
                                ? const Color(0xFF10B981)
                                : const Color(0xFF2563EB),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _pickedFile?.name ??
                                      (widget.existingDocument?.fileName ??
                                          'Click to choose a file from your device'),
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF0F172A),
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                                Text(
                                  _pickedFile != null
                                      ? '${(_pickedFile!.bytes.length / 1024).toStringAsFixed(1)} KB ready to upload'
                                      : (widget.existingDocument?.hasFile == true
                                          ? 'Current file attached — click to replace'
                                          : 'Supports PDF, JPG, PNG, DOCX up to 10MB'),
                                  style: const TextStyle(fontSize: 11.5, color: Color(0xFF64748B)),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  _label('Notes'),
                  TextFormField(
                    controller: _notesController,
                    maxLines: 2,
                    decoration: const InputDecoration(hintText: 'Renewal authority or remarks'),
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
                            : const Icon(Icons.cloud_upload_outlined, size: 18),
                        label: Text(isEditing ? 'Update Document' : 'Upload Document'),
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
