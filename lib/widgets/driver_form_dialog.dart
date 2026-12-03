import 'dart:async';
import 'package:flutter/material.dart';
import '../constants/app_constants.dart';
import '../constants/app_theme.dart';
import '../models/driver.dart';
import 'app_dialog_header.dart';

class DriverFormDialog extends StatefulWidget {
  final Driver? driver;
  final FutureOr<void> Function(Driver driver) onSave;

  const DriverFormDialog({
    super.key,
    this.driver,
    required this.onSave,
  });

  @override
  State<DriverFormDialog> createState() => _DriverFormDialogState();
}

class _DriverFormDialogState extends State<DriverFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _licenseController;
  late TextEditingController _expiryController;
  late TextEditingController _phoneController;
  late TextEditingController _emailController;
  late TextEditingController _addressController;
  late TextEditingController _notesController;
  late String _selectedStatus;

  bool _isSubmitting = false;
  String? _errorMessage;

  bool get isEditing => widget.driver != null;

  @override
  void initState() {
    super.initState();
    final d = widget.driver;
    _nameController = TextEditingController(text: d?.fullName ?? '');
    _licenseController = TextEditingController(text: d?.licenseNumber ?? '');
    _expiryController = TextEditingController(text: d?.licenseExpiryDate ?? '');
    _phoneController = TextEditingController(text: d?.phone ?? '');
    _emailController = TextEditingController(text: d?.email ?? '');
    _addressController = TextEditingController(text: d?.address ?? '');
    _notesController = TextEditingController(text: d?.notes ?? '');
    _selectedStatus = (d != null && AppConstants.driverStatuses.contains(d.status.toUpperCase()))
        ? d.status.toUpperCase()
        : 'ACTIVE';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _licenseController.dispose();
    _expiryController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _addressController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickExpiryDate() async {
    final now = DateTime.now();
    final initial = DateTime.tryParse(_expiryController.text) ?? now.add(const Duration(days: 365));
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateTime(2050),
    );
    if (picked != null) {
      _expiryController.text =
          '${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    final driver = Driver(
      id: widget.driver?.id,
      fullName: _nameController.text.trim(),
      licenseNumber: _licenseController.text.trim().toUpperCase(),
      licenseExpiryDate: _expiryController.text.trim().isEmpty ? null : _expiryController.text.trim(),
      phone: _phoneController.text.trim(),
      email: _emailController.text.trim().isEmpty ? null : _emailController.text.trim(),
      address: _addressController.text.trim().isEmpty ? null : _addressController.text.trim(),
      status: _selectedStatus,
      notes: _notesController.text.trim().isEmpty ? null : _notesController.text.trim(),
    );

    try {
      await widget.onSave(driver);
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
                    icon: isEditing ? Icons.badge_outlined : Icons.person_add_alt_1_rounded,
                    title: isEditing ? 'Edit Driver Profile' : 'Add Fleet Driver',
                    subtitle: isEditing
                        ? 'Update driver license and contact details'
                        : 'Register a driver for fleet vehicle assignments',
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
                  _label('Full Name *'),
                  TextFormField(
                    controller: _nameController,
                    decoration: const InputDecoration(
                      hintText: 'e.g. Tariq Rahman',
                      prefixIcon: Icon(Icons.person_outline),
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty) ? 'Full name is required' : null,
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _label('License Number *'),
                            TextFormField(
                              controller: _licenseController,
                              textCapitalization: TextCapitalization.characters,
                              decoration: const InputDecoration(
                                hintText: 'DL-DHK-90124',
                                prefixIcon: Icon(Icons.credit_card_outlined),
                              ),
                              validator: (v) =>
                                  (v == null || v.trim().isEmpty) ? 'License number is required' : null,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _label('License Expiry Date'),
                            TextFormField(
                              controller: _expiryController,
                              readOnly: true,
                              onTap: _pickExpiryDate,
                              decoration: InputDecoration(
                                hintText: 'YYYY-MM-DD',
                                prefixIcon: const Icon(Icons.event_outlined),
                                suffixIcon: IconButton(
                                  icon: const Icon(Icons.calendar_today, size: 17),
                                  onPressed: _pickExpiryDate,
                                ),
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
                            _label('Phone Number *'),
                            TextFormField(
                              controller: _phoneController,
                              decoration: const InputDecoration(
                                hintText: '+880 1711-000000',
                                prefixIcon: Icon(Icons.phone_outlined),
                              ),
                              validator: (v) =>
                                  (v == null || v.trim().isEmpty) ? 'Phone is required' : null,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _label('Status'),
                            DropdownButtonFormField<String>(
                              initialValue: _selectedStatus,
                              isExpanded: true,
                              items: AppConstants.driverStatuses
                                  .map((s) => DropdownMenuItem(
                                        value: s,
                                        child: Text(
                                          AppConstants.driverStatusLabel(s),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ))
                                  .toList(),
                              onChanged: (v) {
                                if (v != null) setState(() => _selectedStatus = v);
                              },
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  _label('Email'),
                  TextFormField(
                    controller: _emailController,
                    decoration: const InputDecoration(
                      hintText: 'driver@starkgroup.com',
                      prefixIcon: Icon(Icons.email_outlined),
                    ),
                  ),
                  const SizedBox(height: 14),
                  _label('Address'),
                  TextFormField(
                    controller: _addressController,
                    decoration: const InputDecoration(
                      hintText: 'City / Area',
                      prefixIcon: Icon(Icons.location_on_outlined),
                    ),
                  ),
                  const SizedBox(height: 14),
                  _label('Notes'),
                  TextFormField(
                    controller: _notesController,
                    maxLines: 2,
                    decoration: const InputDecoration(hintText: 'Certifications or notes'),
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
                        label: Text(isEditing ? 'Update Driver' : 'Save Driver'),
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
