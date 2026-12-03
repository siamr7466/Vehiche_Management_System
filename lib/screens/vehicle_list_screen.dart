import 'dart:async';
import 'package:flutter/material.dart';
import '../constants/app_constants.dart';
import '../constants/app_routes.dart';
import '../constants/app_theme.dart';
import '../models/dashboard_summary.dart';
import '../models/driver.dart';
import '../models/vehicle.dart';
import '../services/vehicle_repository.dart';
import '../widgets/app_sidebar.dart';
import '../widgets/app_top_bar.dart';
import '../widgets/dashboard_overview_view.dart';
import '../widgets/delete_confirmation_dialog.dart';
import '../widgets/documents_view.dart';
import '../widgets/drivers_view.dart';
import '../widgets/maintenance_view.dart';
import '../widgets/page_header.dart';
import '../widgets/registration_plate_badge.dart';
import '../widgets/stat_card.dart';
import '../widgets/status_badge.dart';
import '../widgets/vehicle_details_dialog.dart';
import '../widgets/vehicle_form_dialog.dart';

class VehicleListScreen extends StatefulWidget {
  const VehicleListScreen({super.key});

  @override
  State<VehicleListScreen> createState() => _VehicleListScreenState();
}

class _VehicleListScreenState extends State<VehicleListScreen> {
  final VehicleRepository _repository = VehicleRepository();
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final TextEditingController _searchController = TextEditingController();
  Timer? _searchDebounce;

  NavPage _currentPage =
      NavPage.dashboard; // Default to comprehensive Fleet Dashboard
  List<Vehicle> _allVehicles = [];
  List<Vehicle> _pagedVehicles = [];
  List<Driver> _drivers = [];
  DashboardSummary? _summary;

  bool _isLoading = true;
  bool _isTableLoading = false;
  String? _errorMessage;

  // Server-side search, filter, sort, and pagination state
  String _searchQuery = '';
  String _selectedTypeFilter = 'All';
  String _selectedStatusFilter = 'All';
  String _selectedExpiryFilter = 'All';
  String _sortBy = 'id';
  String _sortDir = 'asc';
  int _pageIndex = 0;
  int _pageSize = 10;
  int _totalElements = 0;
  int _totalPages = 1;

  @override
  void initState() {
    super.initState();
    _loadAllFleetData();
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadAllFleetData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final results = await Future.wait([
        _repository.searchVehicles(
          search: _searchQuery,
          type: _selectedTypeFilter,
          status: _selectedStatusFilter,
          expiryStatus: _selectedExpiryFilter,
          page: _pageIndex,
          size: _pageSize,
          sortBy: _sortBy,
          sortDir: _sortDir,
        ),
        _repository.getVehicles(),
        _repository.getDrivers(),
        _repository.getDashboardSummary(),
      ]);

      final paged = results[0] as dynamic;
      final all = results[1] as List<Vehicle>;
      final drivers = results[2] as List<Driver>;
      final summary = results[3] as DashboardSummary;

      if (!mounted) return;
      setState(() {
        _pagedVehicles = paged.content;
        _totalElements = paged.totalElements;
        _totalPages = paged.totalPages > 0 ? paged.totalPages : 1;
        _allVehicles = all;
        _drivers = drivers;
        _summary = summary;
        _isLoading = false;
      });
    } catch (e) {
      final err = e.toString().replaceFirst('Exception: ', '');
      if (!mounted) return;
      setState(() {
        _errorMessage = err;
        _isLoading = false;
      });
      if (_allVehicles.isNotEmpty) {
        _showSnackBar(err, AppColors.inactive);
      }
    }
  }

  Future<void> _fetchPagedVehiclesOnly() async {
    setState(() => _isTableLoading = true);
    try {
      final paged = await _repository.searchVehicles(
        search: _searchQuery,
        type: _selectedTypeFilter,
        status: _selectedStatusFilter,
        expiryStatus: _selectedExpiryFilter,
        page: _pageIndex,
        size: _pageSize,
        sortBy: _sortBy,
        sortDir: _sortDir,
      );
      if (!mounted) return;
      setState(() {
        _pagedVehicles = paged.content;
        _totalElements = paged.totalElements;
        _totalPages = paged.totalPages > 0 ? paged.totalPages : 1;
        _isTableLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isTableLoading = false);
      _showSnackBar(
        e.toString().replaceFirst('Exception: ', ''),
        AppColors.inactive,
      );
    }
  }

  Future<void> _refreshSummaryAndLists() async {
    try {
      final results = await Future.wait([
        _repository.getVehicles(),
        _repository.getDrivers(),
        _repository.getDashboardSummary(),
      ]);
      if (!mounted) return;
      setState(() {
        _allVehicles = results[0] as List<Vehicle>;
        _drivers = results[1] as List<Driver>;
        _summary = results[2] as DashboardSummary;
      });
      await _fetchPagedVehiclesOnly();
    } catch (_) {}
  }

  Future<void> _addVehicle(Vehicle vehicle) async {
    try {
      await _repository.addVehicle(vehicle);
      await _refreshSummaryAndLists();
      _showSnackBar(
        'Vehicle "${vehicle.vehicleNumber}" registered successfully!',
        AppColors.active,
      );
    } catch (e) {
      final err = e.toString().replaceFirst('Exception: ', '');
      _showSnackBar(err, AppColors.inactive);
      rethrow;
    }
  }

  Future<void> _updateVehicle(Vehicle vehicle) async {
    if (vehicle.id == null) return;
    try {
      await _repository.updateVehicle(vehicle);
      await _refreshSummaryAndLists();
      _showSnackBar(
        'Vehicle "${vehicle.vehicleNumber}" updated successfully!',
        AppColors.active,
      );
    } catch (e) {
      final err = e.toString().replaceFirst('Exception: ', '');
      _showSnackBar(err, AppColors.inactive);
      rethrow;
    }
  }

  Future<void> _quickUpdateStatus(Vehicle vehicle, String newStatus) async {
    if (vehicle.id == null || vehicle.status == newStatus) return;
    try {
      await _repository.updateVehicleStatus(vehicle.id!, newStatus);
      await _refreshSummaryAndLists();
      _showSnackBar(
        '${vehicle.vehicleNumber} marked as ${AppConstants.vehicleStatusLabel(newStatus)}',
        AppColors.active,
      );
    } catch (e) {
      _showSnackBar(
        e.toString().replaceFirst('Exception: ', ''),
        AppColors.inactive,
      );
    }
  }

  Future<void> _quickAssignDriver(Vehicle vehicle) async {
    if (vehicle.id == null) return;
    int? chosenDriverId = vehicle.driverId;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text('Assign Driver • ${vehicle.vehicleNumber}'),
          content: SizedBox(
            width: 380,
            child: DropdownButtonFormField<int?>(
              initialValue: _drivers.any((d) => d.id == chosenDriverId)
                  ? chosenDriverId
                  : null,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Select Driver',
                prefixIcon: Icon(Icons.badge_outlined),
              ),
              items: [
                const DropdownMenuItem<int?>(
                  value: null,
                  child: Text('Unassigned'),
                ),
                ..._drivers
                    .where((d) => d.id != null)
                    .map(
                      (d) => DropdownMenuItem<int?>(
                        value: d.id,
                        child: Text('${d.fullName} (${d.licenseNumber})'),
                      ),
                    ),
              ],
              onChanged: (val) => setDialogState(() => chosenDriverId = val),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2563EB),
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Save Assignment'),
            ),
          ],
        ),
      ),
    );

    if (confirmed == true) {
      try {
        await _repository.assignDriver(vehicle.id!, chosenDriverId);
        await _refreshSummaryAndLists();
        _showSnackBar(
          'Driver assignment updated for ${vehicle.vehicleNumber}',
          AppColors.active,
        );
      } catch (e) {
        _showSnackBar(
          e.toString().replaceFirst('Exception: ', ''),
          AppColors.inactive,
        );
      }
    }
  }

  Future<void> _deleteVehicle(Vehicle vehicle) async {
    if (vehicle.id == null) return;
    try {
      await _repository.deleteVehicle(vehicle.id!);
      await _refreshSummaryAndLists();
      _showSnackBar(
        'Vehicle "${vehicle.vehicleNumber}" deleted successfully!',
        AppColors.maintenance,
      );
    } catch (e) {
      _showSnackBar(
        e.toString().replaceFirst('Exception: ', ''),
        AppColors.inactive,
      );
    }
  }

  void _showSnackBar(String message, Color color) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  void _openViewDetailsDialog(Vehicle vehicle, {int initialTab = 0}) {
    showDialog(
      context: context,
      builder: (ctx) => VehicleDetailsDialog(
        vehicle: vehicle,
        initialTab: initialTab,
        onEdit: () => _openVehicleFormDialog(vehicle),
        onDelete: () => _openDeleteConfirmDialog(vehicle),
        onVehicleUpdated: (_) => _refreshSummaryAndLists(),
      ),
    );
  }

  void _openVehicleFormDialog([Vehicle? vehicle]) {
    showDialog(
      context: context,
      builder: (ctx) => VehicleFormDialog(
        vehicle: vehicle,
        existingVehicles: _allVehicles,
        drivers: _drivers,
        onSave: (v) async {
          if (vehicle == null) {
            await _addVehicle(v);
          } else {
            await _updateVehicle(v);
          }
        },
      ),
    );
  }

  void _openDeleteConfirmDialog(Vehicle vehicle) {
    showDialog(
      context: context,
      builder: (ctx) => DeleteConfirmationDialog(
        vehicle: vehicle,
        onConfirm: () => _deleteVehicle(vehicle),
      ),
    );
  }

  String _getCurrentPageTitle() {
    switch (_currentPage) {
      case NavPage.dashboard:
        return 'Dashboard';
      case NavPage.vehicles:
        return 'Vehicles';
      case NavPage.drivers:
        return 'Drivers';
      case NavPage.documents:
        return 'Documents & Expiry';
      case NavPage.maintenance:
        return 'Maintenance';
    }
  }

  IconData _getVehicleTypeIcon(String type) {
    switch (type.toLowerCase()) {
      case 'car':
        return Icons.directions_car_rounded;
      case 'suv':
        return Icons.airport_shuttle_rounded;
      case 'truck':
        return Icons.local_shipping_rounded;
      case 'motorcycle':
        return Icons.two_wheeler_rounded;
      case 'van':
        return Icons.directions_bus_filled_rounded;
      case 'bus':
        return Icons.directions_bus_rounded;
      default:
        return Icons.directions_car_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final docAlertsCount =
        (_summary?.expiredDocuments ?? 0) +
        (_summary?.expiringSoonDocuments ?? 0);

    return LayoutBuilder(
      builder: (context, constraints) {
        final isDesktop = constraints.maxWidth >= 850;
        final currentPageName = _getCurrentPageTitle();

        return Scaffold(
          key: _scaffoldKey,
          backgroundColor: const Color(0xFFF8FAFC),
          drawer: isDesktop
              ? null
              : Drawer(
                  child: AppSidebar(
                    selectedPage: _currentPage,
                    onPageSelected: (page) =>
                        setState(() => _currentPage = page),
                    onRegisterVehiclePressed: () => _openVehicleFormDialog(),
                    isDrawer: true,
                    vehicleCount: _allVehicles.length,
                    documentAlertCount: docAlertsCount,
                  ),
                ),
          body: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (isDesktop)
                AppSidebar(
                  selectedPage: _currentPage,
                  onPageSelected: (page) => setState(() => _currentPage = page),
                  onRegisterVehiclePressed: () => _openVehicleFormDialog(),
                  vehicleCount: _allVehicles.length,
                  documentAlertCount: docAlertsCount,
                ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AppTopBar(
                      currentPageName: currentPageName,
                      showMenuButton: !isDesktop,
                      onMenuPressed: () =>
                          _scaffoldKey.currentState?.openDrawer(),
                      onRefresh: _loadAllFleetData,
                    ),
                    Expanded(
                      child: Padding(
                        padding: EdgeInsets.all(isDesktop ? 28.0 : 16.0),
                        child: _isLoading
                            ? const Center(
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  color: Color(0xFF2563EB),
                                ),
                              )
                            : _errorMessage != null && _allVehicles.isEmpty
                            ? _buildErrorState()
                            : _buildCurrentPageContent(),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildCurrentPageContent() {
    switch (_currentPage) {
      case NavPage.dashboard:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PageHeader(
              title: 'Stark Group Fleet Command Center',
              subtitle:
                  'Real-time overview of vehicles, document expiry tracking, drivers, and maintenance costs',
              actionLabel: 'Register Vehicle',
              onAction: () => _openVehicleFormDialog(),
            ),
            Expanded(
              child: DashboardOverviewView(
                vehicles: _allVehicles,
                summary: _summary,
                onViewAllVehicles: () =>
                    setState(() => _currentPage = NavPage.vehicles),
                onRegisterVehicle: () => _openVehicleFormDialog(),
                onOpenDocuments: () =>
                    setState(() => _currentPage = NavPage.documents),
                onOpenMaintenance: () =>
                    setState(() => _currentPage = NavPage.maintenance),
                onOpenDrivers: () =>
                    setState(() => _currentPage = NavPage.drivers),
                onViewDetails: (v) => _openViewDetailsDialog(v),
              ),
            ),
          ],
        );

      case NavPage.drivers:
        return DriversView(onDriversChanged: _refreshSummaryAndLists);

      case NavPage.documents:
        return DocumentsView(
          vehicles: _allVehicles,
          onDocumentsChanged: _refreshSummaryAndLists,
        );

      case NavPage.maintenance:
        return MaintenanceView(
          vehicles: _allVehicles,
          onMaintenanceChanged: _refreshSummaryAndLists,
        );

      case NavPage.vehicles:
        return _buildVehiclesPage();
    }
  }

  Widget _buildVehiclesPage() {
    final totalCount = _summary?.totalVehicles ?? _allVehicles.length;
    final activeCount =
        _summary?.activeVehicles ??
        _allVehicles.where((v) => v.status == 'ACTIVE').length;
    final maintCount =
        _summary?.maintenanceVehicles ??
        _allVehicles.where((v) => v.status == 'MAINTENANCE').length;
    final inactiveCount =
        _summary?.inactiveVehicles ??
        _allVehicles.where((v) => v.status == 'INACTIVE').length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PageHeader(
          title: 'Vehicle Fleet',
          subtitle:
              'Server-side search, filtering, sorting, pagination, driver assignment, documents & maintenance',
          actionLabel: 'Register Vehicle',
          onAction: () => _openVehicleFormDialog(),
        ),

        // Metrics Strip
        LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 900;
            final cards = [
              StatCard(
                label: 'Total Fleet',
                value: '$totalCount',
                icon: Icons.directions_car_filled_rounded,
                color: const Color(0xFF2563EB),
              ),
              StatCard(
                label: 'Active',
                value: '$activeCount',
                icon: Icons.check_circle_rounded,
                color: const Color(0xFF10B981),
              ),
              StatCard(
                label: 'Maintenance',
                value: '$maintCount',
                icon: Icons.build_circle_rounded,
                color: const Color(0xFFF59E0B),
              ),
              StatCard(
                label: 'Inactive',
                value: '$inactiveCount',
                icon: Icons.pause_circle_rounded,
                color: const Color(0xFF64748B),
              ),
            ];
            if (isWide) {
              return Row(
                children: [
                  Expanded(child: cards[0]),
                  const SizedBox(width: 14),
                  Expanded(child: cards[1]),
                  const SizedBox(width: 14),
                  Expanded(child: cards[2]),
                  const SizedBox(width: 14),
                  Expanded(child: cards[3]),
                ],
              );
            }
            return Wrap(spacing: 12, runSpacing: 12, children: cards);
          },
        ),
        const SizedBox(height: 16),

        // Search, Filter & Server-Side Sort Bar
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 10,
                runSpacing: 10,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  SizedBox(
                    width: 300,
                    child: TextField(
                      controller: _searchController,
                      style: const TextStyle(
                        fontSize: 13.5,
                        color: Color(0xFF0F172A),
                      ),
                      decoration: InputDecoration(
                        hintText:
                            'Search vehicle number, brand, company, driver...',
                        hintStyle: const TextStyle(
                          fontSize: 13,
                          color: Color(0xFF94A3B8),
                        ),
                        prefixIcon: const Icon(
                          Icons.search_rounded,
                          size: 20,
                          color: Color(0xFF64748B),
                        ),
                        suffixIcon: _searchQuery.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear_rounded, size: 16),
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() {
                                    _searchQuery = '';
                                    _pageIndex = 0;
                                  });
                                  _fetchPagedVehiclesOnly();
                                },
                              )
                            : null,
                        filled: true,
                        fillColor: const Color(0xFFF8FAFC),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(
                            color: Color(0xFFE2E8F0),
                          ),
                        ),
                      ),
                      onChanged: (val) {
                        _searchDebounce?.cancel();
                        _searchDebounce = Timer(
                          const Duration(milliseconds: 300),
                          () {
                            setState(() {
                              _searchQuery = val.trim();
                              _pageIndex = 0;
                            });
                            _fetchPagedVehiclesOnly();
                          },
                        );
                      },
                    ),
                  ),
                  _buildFilterDropdown(
                    label: 'Type',
                    value: _selectedTypeFilter,
                    items: ['All', ...AppConstants.vehicleTypes]
                        .map(
                          (t) => DropdownMenuItem(
                            value: t,
                            child: Text(t == 'All' ? 'Type: All' : t),
                          ),
                        )
                        .toList(),
                    onChanged: (val) {
                      if (val != null) {
                        setState(() {
                          _selectedTypeFilter = val;
                          _pageIndex = 0;
                        });
                        _fetchPagedVehiclesOnly();
                      }
                    },
                  ),
                  _buildFilterDropdown(
                    label: 'Status',
                    value: _selectedStatusFilter,
                    items: ['All', ...AppConstants.vehicleStatuses]
                        .map(
                          (s) => DropdownMenuItem(
                            value: s,
                            child: Text(
                              s == 'All'
                                  ? 'Status: All'
                                  : AppConstants.vehicleStatusLabel(s),
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (val) {
                      if (val != null) {
                        setState(() {
                          _selectedStatusFilter = val;
                          _pageIndex = 0;
                        });
                        _fetchPagedVehiclesOnly();
                      }
                    },
                  ),
                  _buildFilterDropdown(
                    label: 'Docs',
                    value: _selectedExpiryFilter,
                    items: const [
                      DropdownMenuItem(value: 'All', child: Text('Docs: All')),
                      DropdownMenuItem(
                        value: 'EXPIRED',
                        child: Text('Has Expired Docs'),
                      ),
                      DropdownMenuItem(
                        value: 'EXPIRING_SOON',
                        child: Text('Expiring Soon'),
                      ),
                    ],
                    onChanged: (val) {
                      if (val != null) {
                        setState(() {
                          _selectedExpiryFilter = val;
                          _pageIndex = 0;
                        });
                        _fetchPagedVehiclesOnly();
                      }
                    },
                  ),
                  _buildFilterDropdown(
                    label: 'Sort',
                    value: _sortBy,
                    items: const [
                      DropdownMenuItem(
                        value: 'id',
                        child: Text('Sort: Default'),
                      ),
                      DropdownMenuItem(
                        value: 'vehicleNumber',
                        child: Text('Sort: Vehicle No.'),
                      ),
                      DropdownMenuItem(
                        value: 'company',
                        child: Text('Sort: Company'),
                      ),
                      DropdownMenuItem(
                        value: 'brand',
                        child: Text('Sort: Brand'),
                      ),
                      DropdownMenuItem(
                        value: 'year',
                        child: Text('Sort: Year'),
                      ),
                      DropdownMenuItem(
                        value: 'status',
                        child: Text('Sort: Status'),
                      ),
                    ],
                    onChanged: (val) {
                      if (val != null) {
                        setState(() {
                          _sortBy = val;
                          _pageIndex = 0;
                        });
                        _fetchPagedVehiclesOnly();
                      }
                    },
                  ),
                  Tooltip(
                    message: _sortDir == 'asc'
                        ? 'Ascending (click to reverse)'
                        : 'Descending (click to reverse)',
                    child: InkWell(
                      onTap: () {
                        setState(() {
                          _sortDir = _sortDir == 'asc' ? 'desc' : 'asc';
                          _pageIndex = 0;
                        });
                        _fetchPagedVehiclesOnly();
                      },
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              _sortDir == 'asc'
                                  ? Icons.arrow_upward_rounded
                                  : Icons.arrow_downward_rounded,
                              size: 16,
                              color: const Color(0xFF2563EB),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              _sortDir.toUpperCase(),
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  if (_searchQuery.isNotEmpty ||
                      _selectedTypeFilter != 'All' ||
                      _selectedStatusFilter != 'All' ||
                      _selectedExpiryFilter != 'All')
                    IconButton(
                      icon: const Icon(
                        Icons.filter_alt_off_rounded,
                        size: 20,
                        color: Color(0xFFEF4444),
                      ),
                      tooltip: 'Reset filters',
                      onPressed: () {
                        _searchController.clear();
                        setState(() {
                          _searchQuery = '';
                          _selectedTypeFilter = 'All';
                          _selectedStatusFilter = 'All';
                          _selectedExpiryFilter = 'All';
                          _pageIndex = 0;
                        });
                        _fetchPagedVehiclesOnly();
                      },
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Main Table / Card View
        Expanded(
          child: _isTableLoading
              ? const Center(child: CircularProgressIndicator())
              : _buildTableView(_pagedVehicles),
        ),
      ],
    );
  }

  Widget _buildFilterDropdown({
    required String label,
    required String value,
    required List<DropdownMenuItem<String>> items,
    required ValueChanged<String?> onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          icon: const Icon(
            Icons.keyboard_arrow_down_rounded,
            color: Color(0xFF64748B),
            size: 18,
          ),
          style: const TextStyle(
            fontSize: 12.5,
            color: Color(0xFF0F172A),
            fontWeight: FontWeight.w500,
          ),
          items: items,
          onChanged: onChanged,
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Container(
        padding: const EdgeInsets.all(32),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.directions_car_outlined,
              size: 48,
              color: Color(0xFF94A3B8),
            ),
            const SizedBox(height: 16),
            const Text(
              'No matching vehicles found',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: Color(0xFF0F172A),
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Try adjusting your search query or reset filters.',
              style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
            ),
            const SizedBox(height: 18),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2563EB),
                foregroundColor: Colors.white,
              ),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Register Vehicle'),
              onPressed: () => _openVehicleFormDialog(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState() {
    final isAuthError =
        _errorMessage != null &&
        (_errorMessage!.toLowerCase().contains('session expired') ||
            _errorMessage!.toLowerCase().contains('unauthorized') ||
            _errorMessage!.toLowerCase().contains('authentication required'));

    return Center(
      child: Container(
        constraints: const BoxConstraints(maxWidth: 460),
        padding: const EdgeInsets.all(36),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isAuthError
                ? const Color(0xFFFDE68A)
                : const Color(0xFFFECACA),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isAuthError ? Icons.lock_clock_rounded : Icons.cloud_off_rounded,
              size: 44,
              color: isAuthError
                  ? const Color(0xFFD97706)
                  : const Color(0xFFDC2626),
            ),
            const SizedBox(height: 16),
            Text(
              isAuthError ? 'Session Expired' : 'Unable to connect to backend',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color(0xFF0F172A),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              isAuthError
                  ? 'Please sign in to access Stark Group fleet management.'
                  : (_errorMessage ??
                        'Check if the backend server is reachable.'),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13, color: Color(0xFF64748B)),
            ),
            const SizedBox(height: 22),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2563EB),
                foregroundColor: Colors.white,
              ),
              onPressed: isAuthError
                  ? () => Navigator.of(
                      context,
                    ).pushNamedAndRemoveUntil(AppRoutes.login, (route) => false)
                  : _loadAllFleetData,
              icon: Icon(
                isAuthError ? Icons.login_rounded : Icons.refresh_rounded,
                size: 18,
              ),
              label: Text(
                isAuthError ? 'Sign In to Continue' : 'Retry Connection',
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeaderCell(String title, {TextAlign align = TextAlign.left}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      child: Text(
        title,
        textAlign: align,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: Color(0xFF475569),
          letterSpacing: 0.6,
        ),
      ),
    );
  }

  Widget _buildTableView(List<Vehicle> vehicles) {
    if (vehicles.isEmpty) {
      return _buildEmptyState();
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 800) {
          return Column(
            children: [
              Expanded(child: _buildMobileCardList(vehicles)),
              _buildPaginationFooter(),
            ],
          );
        }

        final targetTableWidth = constraints.maxWidth > 1050
            ? constraints.maxWidth
            : 1050.0;

        return Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.vertical,
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: SizedBox(
                      width: targetTableWidth,
                      child: Table(
                        columnWidths: const {
                          0: FlexColumnWidth(1.5), // Vehicle No.
                          1: FlexColumnWidth(1.4), // Company & Type
                          2: FlexColumnWidth(1.3), // Brand & Model
                          3: FlexColumnWidth(1.4), // Driver
                          4: FlexColumnWidth(1.2), // Compliance Docs
                          5: FlexColumnWidth(1.2), // Status
                          6: FlexColumnWidth(1.4), // Actions
                        },
                        defaultVerticalAlignment:
                            TableCellVerticalAlignment.middle,
                        children: [
                          TableRow(
                            decoration: const BoxDecoration(
                              color: Color(0xFFF8FAFC),
                              border: Border(
                                bottom: BorderSide(
                                  color: Color(0xFFE2E8F0),
                                  width: 1.5,
                                ),
                              ),
                            ),
                            children: [
                              _buildHeaderCell('VEHICLE NO.'),
                              _buildHeaderCell('COMPANY / TYPE'),
                              _buildHeaderCell('MAKE & MODEL'),
                              _buildHeaderCell('ASSIGNED DRIVER'),
                              _buildHeaderCell('DOCUMENTS'),
                              _buildHeaderCell('STATUS'),
                              _buildHeaderCell(
                                'ACTIONS',
                                align: TextAlign.center,
                              ),
                            ],
                          ),
                          ...vehicles.asMap().entries.map((entry) {
                            final index = entry.key;
                            final v = entry.value;
                            final isEven = index % 2 == 0;

                            return TableRow(
                              decoration: BoxDecoration(
                                color: isEven
                                    ? Colors.white
                                    : const Color(0xFFFAFCFF),
                                border: const Border(
                                  bottom: BorderSide(color: Color(0xFFF1F5F9)),
                                ),
                              ),
                              children: [
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 12,
                                  ),
                                  child: Align(
                                    alignment: Alignment.centerLeft,
                                    child: RegistrationPlateBadge(
                                      plateNumber: v.vehicleNumber,
                                    ),
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 10,
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        v.company,
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          color: Color(0xFF0F172A),
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            _getVehicleTypeIcon(v.vehicleType),
                                            size: 13,
                                            color: const Color(0xFF64748B),
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            v.vehicleType,
                                            style: const TextStyle(
                                              fontSize: 11.5,
                                              color: Color(0xFF64748B),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 10,
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '${v.brand} ${v.model}',
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.bold,
                                          color: Color(0xFF0F172A),
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      Text(
                                        '${v.year}',
                                        style: const TextStyle(
                                          fontSize: 11.5,
                                          color: Color(0xFF64748B),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 10,
                                  ),
                                  child: InkWell(
                                    onTap: () => _quickAssignDriver(v),
                                    borderRadius: BorderRadius.circular(8),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: v.driverName != null
                                            ? const Color(0xFFEFF6FF)
                                            : const Color(0xFFF8FAFC),
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(
                                          color: v.driverName != null
                                              ? const Color(0xFFBFDBFE)
                                              : const Color(0xFFE2E8F0),
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            v.driverName != null
                                                ? Icons.person
                                                : Icons.person_add_alt,
                                            size: 14,
                                            color: v.driverName != null
                                                ? const Color(0xFF1D4ED8)
                                                : const Color(0xFF64748B),
                                          ),
                                          const SizedBox(width: 5),
                                          Flexible(
                                            child: Text(
                                              v.driverName ?? 'Assign Driver',
                                              style: TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w600,
                                                color: v.driverName != null
                                                    ? const Color(0xFF1E3A8A)
                                                    : const Color(0xFF64748B),
                                              ),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 10,
                                  ),
                                  child: InkWell(
                                    onTap: () => _openViewDetailsDialog(
                                      v,
                                      initialTab: 1,
                                    ),
                                    borderRadius: BorderRadius.circular(16),
                                    child: _buildDocAlertPill(v),
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 10,
                                  ),
                                  child: PopupMenuButton<String>(
                                    tooltip: 'Change Vehicle Status',
                                    onSelected: (status) =>
                                        _quickUpdateStatus(v, status),
                                    itemBuilder: (_) => AppConstants
                                        .vehicleStatuses
                                        .map(
                                          (s) => PopupMenuItem(
                                            value: s,
                                            child: Text(
                                              AppConstants.vehicleStatusLabel(
                                                s,
                                              ),
                                            ),
                                          ),
                                        )
                                        .toList(),
                                    child: Align(
                                      alignment: Alignment.centerLeft,
                                      child: StatusBadge(status: v.status),
                                    ),
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 10,
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      _buildTableActionButton(
                                        icon: Icons.visibility_outlined,
                                        tooltip:
                                            'Vehicle Hub (Docs, Maintenance, Driver)',
                                        iconColor: const Color(0xFF0F766E),
                                        bgColor: const Color(0xFFF0FDFA),
                                        borderColor: const Color(0xFFCCFBF1),
                                        onTap: () => _openViewDetailsDialog(v),
                                      ),
                                      const SizedBox(width: 6),
                                      _buildTableActionButton(
                                        icon: Icons.edit_outlined,
                                        tooltip: 'Edit Vehicle',
                                        iconColor: const Color(0xFF2563EB),
                                        bgColor: const Color(0xFFEFF6FF),
                                        borderColor: const Color(0xFFDBEAFE),
                                        onTap: () => _openVehicleFormDialog(v),
                                      ),
                                      const SizedBox(width: 6),
                                      _buildTableActionButton(
                                        icon: Icons.delete_outline_rounded,
                                        tooltip: 'Delete Vehicle',
                                        iconColor: const Color(0xFFDC2626),
                                        bgColor: const Color(0xFFFEF2F2),
                                        borderColor: const Color(0xFFFECACA),
                                        onTap: () =>
                                            _openDeleteConfirmDialog(v),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            );
                          }),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              _buildPaginationFooter(),
            ],
          ),
        );
      },
    );
  }

  Widget _buildDocAlertPill(Vehicle v) {
    if (v.expiredDocumentsCount > 0) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: const Color(0xFFFEF2F2),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFFECACA)),
        ),
        child: Text(
          '${v.expiredDocumentsCount} Expired',
          style: const TextStyle(
            color: Color(0xFFB91C1C),
            fontWeight: FontWeight.bold,
            fontSize: 11.5,
          ),
        ),
      );
    }
    if (v.expiringSoonDocumentsCount > 0) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: const Color(0xFFFFFBEB),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFFDE68A)),
        ),
        child: Text(
          '${v.expiringSoonDocumentsCount} Expiring',
          style: const TextStyle(
            color: Color(0xFFB45309),
            fontWeight: FontWeight.bold,
            fontSize: 11.5,
          ),
        ),
      );
    }
    if (v.documentCount > 0) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: const Color(0xFFECFDF5),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFA7F3D0)),
        ),
        child: Text(
          '${v.documentCount} Valid',
          style: const TextStyle(
            color: Color(0xFF047857),
            fontWeight: FontWeight.bold,
            fontSize: 11.5,
          ),
        ),
      );
    }
    return const Text(
      '+ Upload Docs',
      style: TextStyle(
        color: Color(0xFF2563EB),
        fontWeight: FontWeight.w600,
        fontSize: 11.5,
      ),
    );
  }

  Widget _buildPaginationFooter() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
      decoration: const BoxDecoration(
        color: Color(0xFFF8FAFC),
        border: Border(top: BorderSide(color: Color(0xFFE2E8F0))),
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 12,
        runSpacing: 8,
        children: [
          Text(
            'Total $_totalElements vehicles • Page ${_pageIndex + 1} of $_totalPages',
            style: const TextStyle(
              fontSize: 12,
              color: Color(0xFF64748B),
              fontWeight: FontWeight.w500,
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Rows:',
                style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
              ),
              const SizedBox(width: 6),
              DropdownButton<int>(
                value: _pageSize,
                underline: const SizedBox.shrink(),
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF0F172A),
                ),
                items: const [
                  DropdownMenuItem(value: 5, child: Text('5')),
                  DropdownMenuItem(value: 10, child: Text('10')),
                  DropdownMenuItem(value: 20, child: Text('20')),
                ],
                onChanged: (val) {
                  if (val != null) {
                    setState(() {
                      _pageSize = val;
                      _pageIndex = 0;
                    });
                    _fetchPagedVehiclesOnly();
                  }
                },
              ),
              const SizedBox(width: 10),
              IconButton(
                icon: const Icon(Icons.chevron_left_rounded),
                tooltip: 'Previous Page',
                onPressed: _pageIndex > 0
                    ? () {
                        setState(() => _pageIndex--);
                        _fetchPagedVehiclesOnly();
                      }
                    : null,
              ),
              IconButton(
                icon: const Icon(Icons.chevron_right_rounded),
                tooltip: 'Next Page',
                onPressed: _pageIndex + 1 < _totalPages
                    ? () {
                        setState(() => _pageIndex++);
                        _fetchPagedVehiclesOnly();
                      }
                    : null,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTableActionButton({
    required IconData icon,
    required String tooltip,
    required Color iconColor,
    required Color bgColor,
    required Color borderColor,
    required VoidCallback onTap,
  }) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(8),
          child: Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: borderColor, width: 1),
            ),
            child: Center(child: Icon(icon, size: 16, color: iconColor)),
          ),
        ),
      ),
    );
  }

  Widget _buildMobileCardList(List<Vehicle> list) {
    return ListView.separated(
      itemCount: list.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final v = list[index];
        return Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  RegistrationPlateBadge(plateNumber: v.vehicleNumber),
                  StatusBadge(status: v.status),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                '${v.brand} ${v.model} (${v.year})',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${v.company} • Driver: ${v.driverName ?? 'Unassigned'}',
                style: const TextStyle(
                  fontSize: 12.5,
                  color: Color(0xFF64748B),
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  _buildDocAlertPill(v),
                  if (v.maintenanceCount > 0)
                    Text(
                      '${v.maintenanceCount} services (\$${v.totalMaintenanceCost.toStringAsFixed(0)})',
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: Color(0xFF475569),
                      ),
                    ),
                ],
              ),
              const Divider(color: Color(0xFFF1F5F9), height: 22),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  _buildTableActionButton(
                    icon: Icons.visibility_outlined,
                    tooltip: 'Vehicle Hub',
                    iconColor: const Color(0xFF0F766E),
                    bgColor: const Color(0xFFF0FDFA),
                    borderColor: const Color(0xFFCCFBF1),
                    onTap: () => _openViewDetailsDialog(v),
                  ),
                  const SizedBox(width: 8),
                  _buildTableActionButton(
                    icon: Icons.edit_outlined,
                    tooltip: 'Edit Vehicle',
                    iconColor: const Color(0xFF2563EB),
                    bgColor: const Color(0xFFEFF6FF),
                    borderColor: const Color(0xFFDBEAFE),
                    onTap: () => _openVehicleFormDialog(v),
                  ),
                  const SizedBox(width: 8),
                  _buildTableActionButton(
                    icon: Icons.delete_outline_rounded,
                    tooltip: 'Delete Vehicle',
                    iconColor: const Color(0xFFDC2626),
                    bgColor: const Color(0xFFFEF2F2),
                    borderColor: const Color(0xFFFECACA),
                    onTap: () => _openDeleteConfirmDialog(v),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
