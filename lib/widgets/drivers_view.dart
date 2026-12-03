import 'package:flutter/material.dart';
import '../constants/app_constants.dart';
import '../models/driver.dart';
import '../services/vehicle_repository.dart';
import 'driver_form_dialog.dart';
import 'expiry_badge.dart';
import 'page_header.dart';
import 'stat_card.dart';
import 'status_badge.dart';

class DriversView extends StatefulWidget {
  final VoidCallback? onDriversChanged;

  const DriversView({super.key, this.onDriversChanged});

  @override
  State<DriversView> createState() => _DriversViewState();
}

class _DriversViewState extends State<DriversView> {
  final VehicleRepository _repository = VehicleRepository();
  final TextEditingController _searchController = TextEditingController();

  List<Driver> _drivers = [];
  bool _isLoading = true;
  String? _error;
  String _search = '';
  String _statusFilter = 'All';

  @override
  void initState() {
    super.initState();
    _loadDrivers();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadDrivers() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final list = await _repository.getDrivers(
        search: _search.isEmpty ? null : _search,
        status: _statusFilter == 'All' ? null : _statusFilter,
      );
      if (!mounted) return;
      setState(() {
        _drivers = list;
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

  void _openDriverForm([Driver? existing]) {
    showDialog(
      context: context,
      builder: (_) => DriverFormDialog(
        driver: existing,
        onSave: (driver) async {
          if (existing?.id != null) {
            await _repository.updateDriver(driver);
          } else {
            await _repository.createDriver(driver);
          }
          await _loadDrivers();
          widget.onDriversChanged?.call();
        },
      ),
    );
  }

  Future<void> _confirmDeleteDriver(Driver driver) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Driver?'),
        content: Text(
          'Remove ${driver.fullName} (${driver.licenseNumber})? '
          '${driver.assignedVehicleCount > 0 ? 'Any assigned vehicles will be unassigned.' : ''}',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFDC2626), foregroundColor: Colors.white),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirm == true && driver.id != null) {
      await _repository.deleteDriver(driver.id!);
      await _loadDrivers();
      widget.onDriversChanged?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    final activeCount = _drivers.where((d) => d.status == 'ACTIVE').length;
    final assignedCount = _drivers.where((d) => d.assignedVehicleCount > 0).length;
    final licenseAlertCount = _drivers
        .where((d) => d.licenseExpiryStatus == 'EXPIRED' || d.licenseExpiryStatus == 'EXPIRING_SOON')
        .length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PageHeader(
          title: 'Driver Directory',
          subtitle: 'Manage fleet drivers, license validity, and active vehicle assignments',
          actionLabel: 'Add Driver',
          onAction: () => _openDriverForm(),
        ),
        Wrap(
          spacing: 14,
          runSpacing: 12,
          children: [
            StatCard(
              label: 'Total Drivers',
              value: '${_drivers.length}',
              icon: Icons.badge_rounded,
              color: const Color(0xFF2563EB),
            ),
            StatCard(
              label: 'Active Drivers',
              value: '$activeCount',
              icon: Icons.verified_user_rounded,
              color: const Color(0xFF10B981),
            ),
            StatCard(
              label: 'Assigned to Vehicles',
              value: '$assignedCount',
              icon: Icons.directions_car_filled_rounded,
              color: const Color(0xFF0F766E),
            ),
            StatCard(
              label: 'License Alerts',
              value: '$licenseAlertCount',
              icon: Icons.warning_amber_rounded,
              color: const Color(0xFFF59E0B),
            ),
          ],
        ),
        const SizedBox(height: 18),

        // Search & Filter Bar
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
                    hintText: 'Search by driver name, license number, phone...',
                    prefixIcon: const Icon(Icons.search_rounded, size: 20),
                    suffixIcon: _search.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear_rounded, size: 16),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _search = '');
                              _loadDrivers();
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
                  onSubmitted: (val) {
                    setState(() => _search = val.trim());
                    _loadDrivers();
                  },
                  onChanged: (val) {
                    setState(() => _search = val.trim());
                    _loadDrivers();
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
                  child: DropdownButton<String>(
                    value: _statusFilter,
                    items: ['All', ...AppConstants.driverStatuses]
                        .map((s) => DropdownMenuItem(
                              value: s,
                              child: Text(s == 'All' ? 'Status: All' : AppConstants.driverStatusLabel(s)),
                            ))
                        .toList(),
                    onChanged: (val) {
                      if (val != null) {
                        setState(() => _statusFilter = val);
                        _loadDrivers();
                      }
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
                  : _drivers.isEmpty
                      ? const Center(
                          child: Text('No drivers found matching your criteria.',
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
                            itemCount: _drivers.length,
                            separatorBuilder: (_, _) => const Divider(height: 1, color: Color(0xFFF1F5F9)),
                            itemBuilder: (_, index) {
                              final d = _drivers[index];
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
                                        CircleAvatar(
                                          radius: 20,
                                          backgroundColor: const Color(0xFFEFF6FF),
                                          child: Text(
                                            d.fullName.isNotEmpty ? d.fullName[0].toUpperCase() : 'D',
                                            style: const TextStyle(
                                              color: Color(0xFF2563EB),
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 14),
                                        Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Text(
                                                  d.fullName,
                                                  style: const TextStyle(
                                                    fontWeight: FontWeight.bold,
                                                    fontSize: 14,
                                                    color: Color(0xFF0F172A),
                                                  ),
                                                ),
                                                const SizedBox(width: 8),
                                                StatusBadge(status: d.status),
                                              ],
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              'License: ${d.licenseNumber} • Phone: ${d.phone}'
                                              '${d.email != null ? ' • ${d.email}' : ''}',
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
                                          expiryStatus: d.licenseExpiryStatus,
                                          daysUntilExpiry: d.daysUntilLicenseExpiry,
                                        ),
                                        const SizedBox(width: 10),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFF1F5F9),
                                            borderRadius: BorderRadius.circular(16),
                                          ),
                                          child: Text(
                                            d.assignedVehicleNumbers.isEmpty
                                                ? 'Unassigned'
                                                : d.assignedVehicleNumbers.join(', '),
                                            style: const TextStyle(
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w600,
                                              color: Color(0xFF334155),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        IconButton(
                                          icon: const Icon(Icons.edit_outlined, color: Color(0xFF2563EB), size: 19),
                                          tooltip: 'Edit Driver',
                                          onPressed: () => _openDriverForm(d),
                                        ),
                                        IconButton(
                                          icon: const Icon(Icons.delete_outline, color: Color(0xFFDC2626), size: 19),
                                          tooltip: 'Delete Driver',
                                          onPressed: () => _confirmDeleteDriver(d),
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
