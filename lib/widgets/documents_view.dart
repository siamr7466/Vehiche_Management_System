import 'package:flutter/material.dart';
import '../constants/app_constants.dart';
import '../models/vehicle.dart';
import '../models/vehicle_document.dart';
import '../services/vehicle_repository.dart';
import '../utils/file_helper.dart';
import 'document_form_dialog.dart';
import 'expiry_badge.dart';
import 'page_header.dart';
import 'registration_plate_badge.dart';
import 'stat_card.dart';

class DocumentsView extends StatefulWidget {
  final List<Vehicle> vehicles;
  final VoidCallback? onDocumentsChanged;

  const DocumentsView({
    super.key,
    required this.vehicles,
    this.onDocumentsChanged,
  });

  @override
  State<DocumentsView> createState() => _DocumentsViewState();
}

class _DocumentsViewState extends State<DocumentsView> {
  final VehicleRepository _repository = VehicleRepository();

  List<VehicleDocument> _documents = [];
  bool _isLoading = true;
  String? _error;
  String _expiryFilter = 'All';
  String _typeFilter = 'All';

  @override
  void initState() {
    super.initState();
    _loadDocuments();
  }

  Future<void> _loadDocuments() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final list = await _repository.getAllDocuments(
        expiryStatus: _expiryFilter == 'All' ? null : _expiryFilter,
        documentType: _typeFilter == 'All' ? null : _typeFilter,
      );
      if (!mounted) return;
      setState(() {
        _documents = list;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  void _openDocumentForm([VehicleDocument? existing]) {
    showDialog(
      context: context,
      builder: (_) => DocumentFormDialog(
        vehicles: widget.vehicles,
        existingDocument: existing,
        onSave: ({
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
          await _loadDocuments();
          widget.onDocumentsChanged?.call();
        },
      ),
    );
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
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Downloaded ${doc.fileName ?? 'document'}')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceFirst('Exception: ', '')),
            backgroundColor: const Color(0xFFDC2626),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final expiredCount = _documents.where((d) => d.expiryStatus == 'EXPIRED').length;
    final expiringSoonCount = _documents.where((d) => d.expiryStatus == 'EXPIRING_SOON').length;
    final validCount = _documents.where((d) => d.expiryStatus == 'VALID').length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PageHeader(
          title: 'Compliance & Document Expiry',
          subtitle: 'Upload Registration, Tax Token, Insurance, and Fitness documents with expiry alerts',
          actionLabel: 'Upload Document',
          actionIcon: Icons.upload_file_rounded,
          onAction: widget.vehicles.isNotEmpty ? () => _openDocumentForm() : null,
        ),
        Wrap(
          spacing: 14,
          runSpacing: 12,
          children: [
            StatCard(
              label: 'Total Documents',
              value: '${_documents.length}',
              icon: Icons.folder_copy_rounded,
              color: const Color(0xFF2563EB),
            ),
            StatCard(
              label: 'Expired',
              value: '$expiredCount',
              icon: Icons.error_outline_rounded,
              color: const Color(0xFFDC2626),
            ),
            StatCard(
              label: 'Expiring Soon (≤30d)',
              value: '$expiringSoonCount',
              icon: Icons.warning_amber_rounded,
              color: const Color(0xFFF59E0B),
            ),
            StatCard(
              label: 'Valid',
              value: '$validCount',
              icon: Icons.verified_outlined,
              color: const Color(0xFF10B981),
            ),
          ],
        ),
        const SizedBox(height: 18),

        // Filters
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Wrap(
            spacing: 12,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _dropdownBox(
                value: _expiryFilter,
                items: const [
                  DropdownMenuItem(value: 'All', child: Text('Expiry: All')),
                  DropdownMenuItem(value: 'EXPIRED', child: Text('Expired')),
                  DropdownMenuItem(value: 'EXPIRING_SOON', child: Text('Expiring Soon (≤30d)')),
                  DropdownMenuItem(value: 'VALID', child: Text('Valid')),
                ],
                onChanged: (v) {
                  if (v != null) {
                    setState(() => _expiryFilter = v);
                    _loadDocuments();
                  }
                },
              ),
              _dropdownBox(
                value: _typeFilter,
                items: [
                  const DropdownMenuItem(value: 'All', child: Text('Type: All')),
                  ...AppConstants.documentTypes.map((t) => DropdownMenuItem(
                        value: t,
                        child: Text(AppConstants.documentTypeLabel(t)),
                      )),
                ],
                onChanged: (v) {
                  if (v != null) {
                    setState(() => _typeFilter = v);
                    _loadDocuments();
                  }
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),

        Expanded(
          child: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : _error != null
                  ? Center(child: Text(_error!, style: const TextStyle(color: Color(0xFFDC2626))))
                  : _documents.isEmpty
                      ? const Center(
                          child: Text('No documents found.', style: TextStyle(color: Color(0xFF64748B))),
                        )
                      : Container(
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: const Color(0xFFE2E8F0)),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: ListView.separated(
                            itemCount: _documents.length,
                            separatorBuilder: (_, _) => const Divider(height: 1, color: Color(0xFFF1F5F9)),
                            itemBuilder: (_, index) {
                              final doc = _documents[index];
                              return Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                                child: Wrap(
                                  alignment: WrapAlignment.spaceBetween,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  spacing: 14,
                                  runSpacing: 10,
                                  children: [
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        RegistrationPlateBadge(plateNumber: doc.vehicleNumber),
                                        const SizedBox(width: 14),
                                        Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              AppConstants.documentTypeLabel(doc.documentType),
                                              style: const TextStyle(
                                                fontWeight: FontWeight.bold,
                                                fontSize: 13.5,
                                                color: Color(0xFF0F172A),
                                              ),
                                            ),
                                            const SizedBox(height: 3),
                                            Text(
                                              [
                                                if (doc.documentNumber != null &&
                                                    doc.documentNumber!.isNotEmpty)
                                                  'Ref: ${doc.documentNumber}',
                                                if (doc.expiryDate != null) 'Expires: ${doc.expiryDate}',
                                                if (doc.fileName != null) doc.fileName!,
                                              ].join(' • '),
                                              style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        ExpiryBadge(
                                          expiryStatus: doc.expiryStatus,
                                          daysUntilExpiry: doc.daysUntilExpiry,
                                        ),
                                        const SizedBox(width: 8),
                                        if (doc.hasFile)
                                          IconButton(
                                            icon: const Icon(Icons.download_rounded, color: Color(0xFF0F766E)),
                                            tooltip: 'Download File',
                                            onPressed: () => _downloadDoc(doc),
                                          ),
                                        IconButton(
                                          icon: const Icon(Icons.edit_outlined, color: Color(0xFF2563EB)),
                                          tooltip: 'Edit Document',
                                          onPressed: () => _openDocumentForm(doc),
                                        ),
                                        IconButton(
                                          icon: const Icon(Icons.delete_outline, color: Color(0xFFDC2626)),
                                          tooltip: 'Delete Document',
                                          onPressed: () async {
                                            if (doc.id != null) {
                                              await _repository.deleteDocument(doc.id!);
                                              await _loadDocuments();
                                              widget.onDocumentsChanged?.call();
                                            }
                                          },
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ),
        ),
      ],
    );
  }

  Widget _dropdownBox({
    required String value,
    required List<DropdownMenuItem<String>> items,
    required ValueChanged<String?> onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(value: value, items: items, onChanged: onChanged),
      ),
    );
  }
}
