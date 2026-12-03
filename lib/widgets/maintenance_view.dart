import 'package:flutter/material.dart';
import '../models/maintenance_record.dart';
import '../models/vehicle.dart';
import '../services/vehicle_repository.dart';
import 'maintenance_form_dialog.dart';
import 'page_header.dart';
import 'registration_plate_badge.dart';
import 'stat_card.dart';

class MaintenanceView extends StatefulWidget {
  final List<Vehicle> vehicles;
  final VoidCallback? onMaintenanceChanged;

  const MaintenanceView({
    super.key,
    required this.vehicles,
    this.onMaintenanceChanged,
  });

  @override
  State<MaintenanceView> createState() => _MaintenanceViewState();
}

class _MaintenanceViewState extends State<MaintenanceView> {
  final VehicleRepository _repository = VehicleRepository();
  final TextEditingController _searchController = TextEditingController();

  List<MaintenanceRecord> _records = [];
  bool _isLoading = true;
  String? _error;
  int? _vehicleFilterId;
  String _search = '';

  @override
  void initState() {
    super.initState();
    _loadRecords();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadRecords() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final list = await _repository.getAllMaintenance(
        vehicleId: _vehicleFilterId,
        search: _search.isEmpty ? null : _search,
      );
      if (!mounted) return;
      setState(() {
        _records = list;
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

  void _openMaintenanceForm([MaintenanceRecord? existing]) {
    showDialog(
      context: context,
      builder: (_) => MaintenanceFormDialog(
        vehicles: widget.vehicles,
        existingRecord: existing,
        onSave: (vehicleId, record) async {
          if (existing?.id != null) {
            await _repository.updateMaintenance(record);
          } else {
            await _repository.createMaintenance(vehicleId, record);
          }
          await _loadRecords();
          widget.onMaintenanceChanged?.call();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final totalCost = _records.fold<double>(0.0, (sum, r) => sum + r.cost);
    final avgCost = _records.isNotEmpty ? totalCost / _records.length : 0.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PageHeader(
          title: 'Maintenance & Service Logs',
          subtitle: 'Record vehicle servicing, repair costs, workshop vendors, and inspect service history',
          actionLabel: 'Record Maintenance',
          actionIcon: Icons.build_circle_outlined,
          onAction: widget.vehicles.isNotEmpty ? () => _openMaintenanceForm() : null,
        ),
        Wrap(
          spacing: 14,
          runSpacing: 12,
          children: [
            StatCard(
              label: 'Service Records',
              value: '${_records.length}',
              icon: Icons.history_rounded,
              color: const Color(0xFF2563EB),
            ),
            StatCard(
              label: 'Total Maintenance Cost',
              value: '\$${totalCost.toStringAsFixed(2)}',
              icon: Icons.payments_outlined,
              color: const Color(0xFF047857),
            ),
            StatCard(
              label: 'Average Service Cost',
              value: '\$${avgCost.toStringAsFixed(2)}',
              icon: Icons.analytics_outlined,
              color: const Color(0xFFD97706),
            ),
          ],
        ),
        const SizedBox(height: 18),

        // Search & Vehicle filter
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: 'Search by vehicle number, maintenance type, workshop, or notes...',
                    prefixIcon: const Icon(Icons.search_rounded, size: 20),
                    suffixIcon: _search.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear_rounded, size: 16),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _search = '');
                              _loadRecords();
                            },
                          )
                        : null,
                    filled: true,
                    fillColor: const Color(0xFFF8FAFC),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                    ),
                  ),
                  onChanged: (val) {
                    setState(() => _search = val.trim());
                    _loadRecords();
                  },
                ),
              ),
              const SizedBox(width: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<int?>(
                    value: _vehicleFilterId,
                    items: [
                      const DropdownMenuItem<int?>(value: null, child: Text('Vehicle: All')),
                      ...widget.vehicles.where((v) => v.id != null).map((v) => DropdownMenuItem<int?>(
                            value: v.id,
                            child: Text(v.vehicleNumber),
                          )),
                    ],
                    onChanged: (v) {
                      setState(() => _vehicleFilterId = v);
                      _loadRecords();
                    },
                  ),
                ),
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
                  : _records.isEmpty
                      ? const Center(
                          child: Text('No maintenance records found.',
                              style: TextStyle(color: Color(0xFF64748B))),
                        )
                      : Container(
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: const Color(0xFFE2E8F0)),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: ListView.separated(
                            itemCount: _records.length,
                            separatorBuilder: (_, _) => const Divider(height: 1, color: Color(0xFFF1F5F9)),
                            itemBuilder: (_, index) {
                              final r = _records[index];
                              return Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                                child: Wrap(
                                  alignment: WrapAlignment.spaceBetween,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  spacing: 16,
                                  runSpacing: 10,
                                  children: [
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        RegistrationPlateBadge(plateNumber: r.vehicleNumber),
                                        const SizedBox(width: 14),
                                        Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              '${r.maintenanceType} • ${r.workshopVendor}',
                                              style: const TextStyle(
                                                fontWeight: FontWeight.bold,
                                                fontSize: 13.5,
                                                color: Color(0xFF0F172A),
                                              ),
                                            ),
                                            const SizedBox(height: 3),
                                            Text(
                                              '${r.serviceDate} • ${r.vehicleBrand} ${r.vehicleModel}'
                                              '${r.odometerKm != null ? ' • ${r.odometerKm} km' : ''}',
                                              style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                                            ),
                                            if (r.notes != null && r.notes!.isNotEmpty)
                                              Text(
                                                r.notes!,
                                                style: const TextStyle(fontSize: 11.5, color: Color(0xFF94A3B8)),
                                              ),
                                          ],
                                        ),
                                      ],
                                    ),
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFECFDF5),
                                            borderRadius: BorderRadius.circular(16),
                                            border: Border.all(color: const Color(0xFFA7F3D0)),
                                          ),
                                          child: Text(
                                            '\$${r.cost.toStringAsFixed(2)}',
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 12.5,
                                              color: Color(0xFF047857),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        IconButton(
                                          icon: const Icon(Icons.edit_outlined, color: Color(0xFF2563EB)),
                                          tooltip: 'Edit Record',
                                          onPressed: () => _openMaintenanceForm(r),
                                        ),
                                        IconButton(
                                          icon: const Icon(Icons.delete_outline, color: Color(0xFFDC2626)),
                                          tooltip: 'Delete Record',
                                          onPressed: () async {
                                            if (r.id != null) {
                                              await _repository.deleteMaintenance(r.id!);
                                              await _loadRecords();
                                              widget.onMaintenanceChanged?.call();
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
}
