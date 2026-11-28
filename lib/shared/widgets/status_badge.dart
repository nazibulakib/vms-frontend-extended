import 'package:flutter/material.dart';
import 'package:vms_frontend/core/theme/app_theme.dart';
import 'package:vms_frontend/features/drivers/driver.dart';
import 'package:vms_frontend/features/vehicles/vehicle.dart';
import 'package:vms_frontend/features/vehicles/vehicle_document.dart';

class StatusPill extends StatelessWidget {
  const StatusPill({
    super.key,
    required this.label,
    required this.backgroundColor,
    required this.textColor,
    this.borderColor,
    this.icon,
    this.semanticsLabel,
  });

  final String label;
  final Color backgroundColor;
  final Color textColor;
  final Color? borderColor;
  final IconData? icon;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: semanticsLabel ?? 'Status: $label',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: borderColor ?? textColor.withValues(alpha: 0.16),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 12.5, color: textColor),
              const SizedBox(width: 4),
            ],
            Text(
              label,
              style: TextStyle(
                color: textColor,
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.1,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class VehicleStatusBadge extends StatelessWidget {
  const VehicleStatusBadge({super.key, required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final parsed = VehicleStatusInfo.fromApi(status);
    final (bg, text, icon) = switch (parsed) {
      VehicleStatus.active => (
        AppTheme.statusConnectedBg,
        AppTheme.statusConnectedText,
        Icons.check_circle_outline_rounded,
      ),
      VehicleStatus.maintenance => (
        AppTheme.statusWarningBg,
        AppTheme.statusWarningText,
        Icons.build_circle_outlined,
      ),
      VehicleStatus.inactive => (
        AppTheme.statusDisabledBg,
        AppTheme.statusDisabledText,
        Icons.pause_circle_outline_rounded,
      ),
    };
    return StatusPill(
      label: parsed.label,
      backgroundColor: bg,
      textColor: text,
      icon: icon,
      semanticsLabel: 'Vehicle status: ${parsed.label}',
    );
  }
}

class DriverStatusBadge extends StatelessWidget {
  const DriverStatusBadge({super.key, required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final parsed = DriverStatusInfo.fromApi(status);
    final (bg, text, icon) = switch (parsed) {
      DriverStatus.active => (
        AppTheme.statusConnectedBg,
        AppTheme.statusConnectedText,
        Icons.check_circle_outline_rounded,
      ),
      DriverStatus.inactive => (
        AppTheme.statusDisabledBg,
        AppTheme.statusDisabledText,
        Icons.pause_circle_outline_rounded,
      ),
    };
    return StatusPill(
      label: parsed.label,
      backgroundColor: bg,
      textColor: text,
      icon: icon,
      semanticsLabel: 'Driver status: ${parsed.label}',
    );
  }
}

class DocumentExpiryBadge extends StatelessWidget {
  const DocumentExpiryBadge({
    super.key,
    required this.status,
    this.daysUntilExpiry,
  });

  final DocumentExpiryStatus status;
  final int? daysUntilExpiry;

  @override
  Widget build(BuildContext context) {
    final (label, bg, text, border, icon) = switch (status) {
      DocumentExpiryStatus.expired => (
        daysUntilExpiry != null && daysUntilExpiry! < 0
            ? 'Expired (${daysUntilExpiry!.abs()}d ago)'
            : 'Expired',
        AppTheme.statusDisconnectedBg,
        AppTheme.statusDisconnectedText,
        AppTheme.statusDisconnectedBorder,
        Icons.error_outline_rounded,
      ),
      DocumentExpiryStatus.expiringSoon => (
        daysUntilExpiry != null
            ? (daysUntilExpiry == 0
                  ? 'Expires today'
                  : 'Expiring in ${daysUntilExpiry}d')
            : 'Expiring soon',
        AppTheme.statusWarningBg,
        AppTheme.statusWarningText,
        AppTheme.statusWarningBorder,
        Icons.schedule_rounded,
      ),
      DocumentExpiryStatus.valid => (
        'Valid',
        AppTheme.statusConnectedBg,
        AppTheme.statusConnectedText,
        null,
        Icons.verified_outlined,
      ),
      DocumentExpiryStatus.noExpiry => (
        'No expiry',
        AppTheme.statusDisabledBg,
        AppTheme.statusDisabledText,
        null,
        Icons.all_inclusive_rounded,
      ),
    };

    return StatusPill(
      label: label,
      backgroundColor: bg,
      textColor: text,
      borderColor: border,
      icon: icon,
      semanticsLabel: 'Document expiry: $label',
    );
  }
}

class VehicleExpiryBadge extends StatelessWidget {
  const VehicleExpiryBadge({
    super.key,
    required this.expiryStatus,
    this.expiredCount = 0,
    this.expiringSoonCount = 0,
  });

  final VehicleExpiryStatus expiryStatus;
  final int expiredCount;
  final int expiringSoonCount;

  @override
  Widget build(BuildContext context) {
    final (label, bg, text, border, icon) = switch (expiryStatus) {
      VehicleExpiryStatus.expired => (
        expiredCount > 0 ? '$expiredCount Expired' : 'Expired',
        AppTheme.statusDisconnectedBg,
        AppTheme.statusDisconnectedText,
        AppTheme.statusDisconnectedBorder,
        Icons.warning_amber_rounded,
      ),
      VehicleExpiryStatus.expiringSoon => (
        expiringSoonCount > 0 ? '$expiringSoonCount Expiring' : 'Expiring soon',
        AppTheme.statusWarningBg,
        AppTheme.statusWarningText,
        AppTheme.statusWarningBorder,
        Icons.schedule_rounded,
      ),
      VehicleExpiryStatus.valid => (
        'Compliant',
        AppTheme.statusConnectedBg,
        AppTheme.statusConnectedText,
        null,
        Icons.verified_outlined,
      ),
      VehicleExpiryStatus.none => (
        'No docs',
        AppTheme.statusDisabledBg,
        AppTheme.statusDisabledText,
        null,
        Icons.folder_off_outlined,
      ),
    };

    return StatusPill(
      label: label,
      backgroundColor: bg,
      textColor: text,
      borderColor: border,
      icon: icon,
      semanticsLabel: 'Compliance: $label',
    );
  }
}
