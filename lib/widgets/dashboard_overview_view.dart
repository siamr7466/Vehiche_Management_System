import 'package:flutter/material.dart';
import '../constants/app_constants.dart';
import '../constants/app_theme.dart';
import '../models/dashboard_summary.dart';
import '../models/vehicle.dart';
import 'expiry_badge.dart';
import 'registration_plate_badge.dart';
import 'stat_card.dart';
import 'status_badge.dart';

/// Content view for the "Dashboard" tab:
/// Shows Total Vehicles, Active Vehicles, Under Maintenance, Document Expiry, Driver & Maintenance statistics.
class DashboardOverviewView extends StatelessWidget {
  final List<Vehicle> vehicles;
  final DashboardSummary? summary;
  final VoidCallback onViewAllVehicles;
  final VoidCallback onRegisterVehicle;
  final VoidCallback? onOpenDocuments;
  final VoidCallback? onOpenMaintenance;
  final VoidCallback? onOpenDrivers;
  final void Function(Vehicle vehicle) onViewDetails;

  const DashboardOverviewView({
    super.key,
    required this.vehicles,
    this.summary,
    required this.onViewAllVehicles,
    required this.onRegisterVehicle,
    this.onOpenDocuments,
    this.onOpenMaintenance,
    this.onOpenDrivers,
    required this.onViewDetails,
  });

  @override
  Widget build(BuildContext context) {
    final totalVehicles = summary?.totalVehicles ?? vehicles.length;
    final activeCount =
        summary?.activeVehicles ??
        vehicles.where((v) => v.status == 'ACTIVE').length;
    final maintenanceCount =
        summary?.maintenanceVehicles ??
        vehicles.where((v) => v.status == 'MAINTENANCE').length;
    final inactiveCount =
        summary?.inactiveVehicles ??
        vehicles.where((v) => v.status == 'INACTIVE').length;

    final expiredDocs =
        summary?.expiredDocuments ??
        vehicles.fold<int>(0, (sum, v) => sum + v.expiredDocumentsCount);
    final expiringSoonDocs =
        summary?.expiringSoonDocuments ??
        vehicles.fold<int>(0, (sum, v) => sum + v.expiringSoonDocumentsCount);
    final totalDocs =
        summary?.totalDocuments ??
        vehicles.fold<int>(0, (sum, v) => sum + v.documentCount);

    final totalMaintCost =
        summary?.totalMaintenanceCost ??
        vehicles.fold<double>(0.0, (sum, v) => sum + v.totalMaintenanceCost);
    final maintLast30Days = summary?.maintenanceCostLast30Days ?? 0.0;
    final totalMaintRecords =
        summary?.totalMaintenanceRecords ??
        vehicles.fold<int>(0, (sum, v) => sum + v.maintenanceCount);

    final totalDrivers = summary?.totalDrivers ?? 0;
    final assignedVehicles =
        summary?.assignedVehicles ??
        vehicles.where((v) => v.driverId != null).length;

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 1. Primary Fleet KPIs
          Wrap(
            spacing: 14,
            runSpacing: 14,
            children: [
              StatCard(
                label: 'Total Fleet',
                value: '$totalVehicles',
                icon: Icons.directions_car_filled_rounded,
                color: const Color(0xFF2563EB),
                subtitle: '$assignedVehicles assigned to drivers',
              ),
              StatCard(
                label: 'Active Vehicles',
                value: '$activeCount',
                icon: Icons.check_circle_rounded,
                color: const Color(0xFF10B981),
                subtitle: totalVehicles > 0
                    ? '${((activeCount / totalVehicles) * 100).round()}% operational'
                    : '0% operational',
              ),
              StatCard(
                label: 'Under Maintenance',
                value: '$maintenanceCount',
                icon: Icons.build_circle_rounded,
                color: const Color(0xFFF59E0B),
                subtitle: '$inactiveCount inactive vehicles',
              ),
              StatCard(
                label: 'Document Alerts',
                value: '${expiredDocs + expiringSoonDocs}',
                icon: Icons.warning_amber_rounded,
                color: expiredDocs > 0
                    ? const Color(0xFFDC2626)
                    : const Color(0xFFD97706),
                subtitle:
                    '$expiredDocs expired • $expiringSoonDocs expiring soon ($totalDocs total)',
              ),
              StatCard(
                label: 'Maintenance Spend',
                value: '\$${totalMaintCost.toStringAsFixed(0)}',
                icon: Icons.payments_outlined,
                color: const Color(0xFF0F766E),
                subtitle:
                    '$totalMaintRecords logs • \$${maintLast30Days.toStringAsFixed(0)} last 30d',
              ),
              StatCard(
                label: 'Fleet Drivers',
                value: '$totalDrivers',
                icon: Icons.badge_rounded,
                color: const Color(0xFF4F46E5),
                subtitle: '${summary?.activeDrivers ?? 0} active drivers',
              ),
            ],
          ),
          const SizedBox(height: 22),

          // 2. Document Expiry Alerts & Maintenance Activity Split
          LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth > 860;

              final expiryCard = _buildDocumentAlertsCard(
                expiredDocs: expiredDocs,
                expiringSoonDocs: expiringSoonDocs,
              );
              final maintenanceCard = _buildRecentMaintenanceCard();

              if (isWide) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: expiryCard),
                    const SizedBox(width: 18),
                    Expanded(child: maintenanceCard),
                  ],
                );
              }
              return Column(
                children: [
                  expiryCard,
                  const SizedBox(height: 18),
                  maintenanceCard,
                ],
              );
            },
          ),
          const SizedBox(height: 22),

          // 3. Fleet Breakdown by Vehicle Type + Quick Actions
          LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth > 820;
              final typeCounts =
                  summary?.vehiclesByType ??
                  {
                    for (final t in AppConstants.vehicleTypes)
                      t: vehicles.where((v) => v.vehicleType == t).length,
                  };

              final breakdownCard = Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Fleet Distribution by Type',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                        TextButton(
                          onPressed: onViewAllVehicles,
                          child: const Text('Open Fleet Table →'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ...AppConstants.vehicleTypes.map(
                      (t) =>
                          _buildTypeRow(t, typeCounts[t] ?? 0, totalVehicles),
                    ),
                  ],
                ),
              );

              final quickActionCard = Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFFEFF6FF), Color(0xFFF8FAFC)],
                  ),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFBFDBFE)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Quick Fleet Actions',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1E3A8A),
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Jump straight to vehicle registration, driver assignments, document expiry renewals, or service logs.',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: Color(0xFF475569),
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 18),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF2563EB),
                            foregroundColor: Colors.white,
                          ),
                          icon: const Icon(Icons.add, size: 17),
                          label: const Text('Register Vehicle'),
                          onPressed: onRegisterVehicle,
                        ),
                        if (onOpenDrivers != null)
                          OutlinedButton.icon(
                            icon: const Icon(Icons.badge_outlined, size: 17),
                            label: const Text('Manage Drivers'),
                            onPressed: onOpenDrivers,
                          ),
                        if (onOpenDocuments != null)
                          OutlinedButton.icon(
                            icon: const Icon(
                              Icons.upload_file_outlined,
                              size: 17,
                            ),
                            label: const Text('Compliance Docs'),
                            onPressed: onOpenDocuments,
                          ),
                        if (onOpenMaintenance != null)
                          OutlinedButton.icon(
                            icon: const Icon(Icons.build_outlined, size: 17),
                            label: const Text('Service Logs'),
                            onPressed: onOpenMaintenance,
                          ),
                      ],
                    ),
                  ],
                ),
              );

              if (isWide) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 3, child: breakdownCard),
                    const SizedBox(width: 18),
                    Expanded(flex: 2, child: quickActionCard),
                  ],
                );
              }
              return Column(
                children: [
                  breakdownCard,
                  const SizedBox(height: 18),
                  quickActionCard,
                ],
              );
            },
          ),
          const SizedBox(height: 22),

          // 4. Recently Updated Vehicles
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 12,
                  children: [
                    const Text(
                      'Fleet Snapshot',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    OutlinedButton.icon(
                      icon: const Icon(Icons.table_chart_outlined, size: 16),
                      label: const Text('Open Full Fleet Table'),
                      onPressed: onViewAllVehicles,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: vehicles.take(5).length,
                  separatorBuilder: (_, _) =>
                      const Divider(height: 1, color: Color(0xFFF1F5F9)),
                  itemBuilder: (context, index) {
                    final v = vehicles[index];
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Row(
                        children: [
                          RegistrationPlateBadge(plateNumber: v.vehicleNumber),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${v.brand} ${v.model} (${v.year})',
                                  style: AppTypography.bodyMedium,
                                ),
                                Text(
                                  '${v.company} • Driver: ${v.driverName ?? 'Unassigned'}',
                                  style: AppTypography.caption,
                                ),
                              ],
                            ),
                          ),
                          StatusBadge(status: v.status),
                          const SizedBox(width: 8),
                          IconButton(
                            icon: const Icon(
                              Icons.visibility_outlined,
                              size: 18,
                              color: AppColors.actionView,
                            ),
                            tooltip: 'Inspect Vehicle',
                            onPressed: () => onViewDetails(v),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDocumentAlertsCard({
    required int expiredDocs,
    required int expiringSoonDocs,
  }) {
    final alerts = summary?.expiringAlerts ?? [];
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Document Expiry Watchlist',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF0F172A),
                ),
              ),
              if (onOpenDocuments != null)
                TextButton(
                  onPressed: onOpenDocuments,
                  child: const Text('View All Docs →'),
                ),
            ],
          ),
          Text(
            '$expiredDocs expired • $expiringSoonDocs expiring within 30 days',
            style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
          ),
          const SizedBox(height: 12),
          if (alerts.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Text(
                'All tracked vehicle documents are currently valid.',
                style: TextStyle(
                  fontSize: 13,
                  color: Color(0xFF047857),
                  fontWeight: FontWeight.w500,
                ),
              ),
            )
          else
            ...alerts
                .take(5)
                .map(
                  (doc) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 7),
                    child: Row(
                      children: [
                        RegistrationPlateBadge(plateNumber: doc.vehicleNumber),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                AppConstants.documentTypeLabel(
                                  doc.documentType,
                                ),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13,
                                  color: Color(0xFF0F172A),
                                ),
                              ),
                              Text(
                                'Expires: ${doc.expiryDate ?? 'N/A'}',
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  color: Color(0xFF64748B),
                                ),
                              ),
                            ],
                          ),
                        ),
                        ExpiryBadge(
                          expiryStatus: doc.expiryStatus,
                          daysUntilExpiry: doc.daysUntilExpiry,
                        ),
                      ],
                    ),
                  ),
                ),
        ],
      ),
    );
  }

  Widget _buildRecentMaintenanceCard() {
    final recent = summary?.recentMaintenance ?? [];
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Recent Maintenance Activity',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF0F172A),
                ),
              ),
              if (onOpenMaintenance != null)
                TextButton(
                  onPressed: onOpenMaintenance,
                  child: const Text('All Service Logs →'),
                ),
            ],
          ),
          const Text(
            'Latest workshop repairs and scheduled servicing',
            style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
          ),
          const SizedBox(height: 12),
          if (recent.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Text(
                'No maintenance records logged yet.',
                style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
              ),
            )
          else
            ...recent
                .take(5)
                .map(
                  (rec) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 7),
                    child: Row(
                      children: [
                        RegistrationPlateBadge(plateNumber: rec.vehicleNumber),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${rec.maintenanceType} • ${rec.workshopVendor}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13,
                                  color: Color(0xFF0F172A),
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(
                                rec.serviceDate,
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  color: Color(0xFF64748B),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          '\$${rec.cost.toStringAsFixed(2)}',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                            color: Color(0xFF047857),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
        ],
      ),
    );
  }

  Widget _buildTypeRow(String type, int count, int total) {
    final double fraction = total > 0 ? (count / total) : 0;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(type, style: AppTypography.body),
              Text(
                '$count vehicles',
                style: AppTypography.caption.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: fraction,
              minHeight: 6,
              backgroundColor: AppColors.border,
              valueColor: const AlwaysStoppedAnimation<Color>(
                Color(0xFF2563EB),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
