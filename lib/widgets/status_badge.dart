import 'package:flutter/material.dart';
import '../constants/app_constants.dart';

/// Modernized Status Badge Component supporting Vehicle statuses (ACTIVE, MAINTENANCE, INACTIVE),
/// Driver statuses, and Document Expiry states (EXPIRED, EXPIRING_SOON, VALID).
class StatusBadge extends StatelessWidget {
  final String status;

  const StatusBadge({super.key, required this.status});

  (String label, Color text, Color bg, Color border, Color dot)
  _resolveStyle() {
    final clean = status.trim().toUpperCase().replaceAll(' ', '_');
    switch (clean) {
      case 'ACTIVE':
      case 'VALID':
        return (
          clean == 'VALID' ? 'Valid' : 'Active',
          const Color(0xFF047857),
          const Color(0xFFECFDF5),
          const Color(0xFFA7F3D0),
          const Color(0xFF10B981),
        );
      case 'MAINTENANCE':
      case 'UNDER_MAINTENANCE':
      case 'EXPIRING_SOON':
      case 'ON_LEAVE':
        final label = switch (clean) {
          'EXPIRING_SOON' => 'Expiring Soon',
          'ON_LEAVE' => 'On Leave',
          _ => 'Maintenance',
        };
        return (
          label,
          const Color(0xFFB45309),
          const Color(0xFFFFFBEB),
          const Color(0xFFFDE68A),
          const Color(0xFFF59E0B),
        );
      case 'INACTIVE':
      case 'EXPIRED':
        return (
          clean == 'EXPIRED' ? 'Expired' : 'Inactive',
          const Color(0xFFB91C1C),
          const Color(0xFFFEF2F2),
          const Color(0xFFFECACA),
          const Color(0xFFEF4444),
        );
      default:
        return (
          AppConstants.vehicleStatusLabel(status),
          const Color(0xFF475569),
          const Color(0xFFF8FAFC),
          const Color(0xFFE2E8F0),
          const Color(0xFF94A3B8),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final (label, textColor, bgColor, borderColor, dotColor) = _resolveStyle();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: borderColor, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              color: dotColor,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: dotColor.withValues(alpha: 0.45),
                  blurRadius: 4,
                  spreadRadius: 1,
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: textColor,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}
