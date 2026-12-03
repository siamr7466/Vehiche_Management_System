import 'package:flutter/material.dart';

/// Displays document or license expiry indicator with clear EXPIRED / EXPIRING_SOON / VALID states.
class ExpiryBadge extends StatelessWidget {
  final String expiryStatus; // EXPIRED, EXPIRING_SOON, VALID, NONE
  final int? daysUntilExpiry;

  const ExpiryBadge({
    super.key,
    required this.expiryStatus,
    this.daysUntilExpiry,
  });

  @override
  Widget build(BuildContext context) {
    final clean = expiryStatus.trim().toUpperCase();
    final Color textColor;
    final Color bgColor;
    final Color borderColor;
    final IconData icon;
    final String label;

    if (clean == 'EXPIRED') {
      textColor = const Color(0xFFB91C1C);
      bgColor = const Color(0xFFFEF2F2);
      borderColor = const Color(0xFFFECACA);
      icon = Icons.error_outline_rounded;
      if (daysUntilExpiry != null && daysUntilExpiry! < 0) {
        label = 'Expired ${daysUntilExpiry!.abs()}d ago';
      } else {
        label = 'Expired';
      }
    } else if (clean == 'EXPIRING_SOON') {
      textColor = const Color(0xFFB45309);
      bgColor = const Color(0xFFFFFBEB);
      borderColor = const Color(0xFFFDE68A);
      icon = Icons.warning_amber_rounded;
      if (daysUntilExpiry != null) {
        label = daysUntilExpiry == 0 ? 'Expires Today' : 'Expiring in ${daysUntilExpiry}d';
      } else {
        label = 'Expiring Soon';
      }
    } else if (clean == 'VALID') {
      textColor = const Color(0xFF047857);
      bgColor = const Color(0xFFECFDF5);
      borderColor = const Color(0xFFA7F3D0);
      icon = Icons.verified_outlined;
      label = daysUntilExpiry != null ? 'Valid (${daysUntilExpiry}d)' : 'Valid';
    } else {
      textColor = const Color(0xFF64748B);
      bgColor = const Color(0xFFF8FAFC);
      borderColor = const Color(0xFFE2E8F0);
      icon = Icons.remove_circle_outline;
      label = 'No Expiry';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: borderColor, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13.5, color: textColor),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              color: textColor,
              fontWeight: FontWeight.bold,
              fontSize: 11.5,
            ),
          ),
        ],
      ),
    );
  }
}
