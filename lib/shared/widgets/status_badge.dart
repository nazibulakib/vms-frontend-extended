import 'package:flutter/material.dart';
import 'package:vms_frontend/core/theme/design_tokens.dart';
import 'package:vms_frontend/features/drivers/driver.dart';
import 'package:vms_frontend/features/vehicles/vehicle.dart';
import 'package:vms_frontend/features/vehicles/vehicle_document.dart';
import 'package:vms_frontend/shared/widgets/motion_kit.dart';

/// Semantic pill badge with 10% fill, 25% tinted border, high-contrast label,
/// optional status dot, and subtle slow pulse on critical/live states.
class StatusPill extends StatelessWidget {
  const StatusPill({
    super.key,
    required this.label,
    required this.backgroundColor,
    required this.textColor,
    this.borderColor,
    this.icon,
    this.showDot = false,
    this.pulse = false,
    this.monoLabel = false,
  });

  final String label;
  final Color backgroundColor;
  final Color textColor;
  final Color? borderColor;
  final IconData? icon;
  final bool showDot;
  final bool pulse;
  final bool monoLabel;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4.5),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(StarkTokens.radiusPill),
        border: Border.all(
          color: borderColor ?? textColor.withValues(alpha: 0.25),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showDot) ...[
            PulsingStatusDot(color: textColor, size: 6.0, pulse: pulse),
            const SizedBox(width: 6),
          ] else if (icon != null) ...[
            Icon(icon, size: 12.5, color: textColor),
            const SizedBox(width: 5),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: monoLabel
                  ? StarkTokens.monoStyle(
                      color: textColor,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.1,
                    )
                  : TextStyle(
                      color: textColor,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.1,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class VehicleStatusBadge extends StatelessWidget {
  const VehicleStatusBadge({super.key, required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final p = context.stark;
    final parsed = VehicleStatusInfo.fromApi(status);
    switch (parsed) {
      case VehicleStatus.active:
        return StatusPill(
          label: parsed.label,
          backgroundColor: p.successBg,
          textColor: p.success,
          borderColor: p.successBorder,
          showDot: true,
        );
      case VehicleStatus.maintenance:
        return StatusPill(
          label: parsed.label,
          backgroundColor: p.warningBg,
          textColor: p.warning,
          borderColor: p.warningBorder,
          icon: Icons.build_rounded,
        );
      case VehicleStatus.inactive:
        return StatusPill(
          label: parsed.label,
          backgroundColor: p.neutralBg,
          textColor: p.neutral,
          borderColor: p.neutralBorder,
          showDot: true,
        );
    }
  }
}

class DriverStatusBadge extends StatelessWidget {
  const DriverStatusBadge({super.key, required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final p = context.stark;
    final parsed = DriverStatusInfo.fromApi(status);
    switch (parsed) {
      case DriverStatus.active:
        return StatusPill(
          label: parsed.label,
          backgroundColor: p.successBg,
          textColor: p.success,
          borderColor: p.successBorder,
          showDot: true,
        );
      case DriverStatus.inactive:
        return StatusPill(
          label: parsed.label,
          backgroundColor: p.neutralBg,
          textColor: p.neutral,
          borderColor: p.neutralBorder,
          showDot: true,
        );
    }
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
    final p = context.stark;
    switch (status) {
      case DocumentExpiryStatus.expired:
        final overdue = daysUntilExpiry != null && daysUntilExpiry! < 0
            ? 'Expired ${daysUntilExpiry!.abs()}d ago'
            : 'Expired';
        return StatusPill(
          label: overdue,
          backgroundColor: p.dangerBg,
          textColor: p.danger,
          borderColor: p.dangerBorder,
          showDot: true,
          pulse: true,
          monoLabel: true,
        );
      case DocumentExpiryStatus.expiringSoon:
        final label = daysUntilExpiry != null
            ? (daysUntilExpiry == 0
                  ? 'Expires today'
                  : 'Expires in ${daysUntilExpiry}d')
            : 'Expiring soon';
        return StatusPill(
          label: label,
          backgroundColor: p.warningBg,
          textColor: p.warning,
          borderColor: p.warningBorder,
          icon: Icons.schedule_rounded,
          monoLabel: true,
        );
      case DocumentExpiryStatus.valid:
        return StatusPill(
          label: 'Valid',
          backgroundColor: p.successBg,
          textColor: p.success,
          borderColor: p.successBorder,
          icon: Icons.verified_outlined,
        );
      case DocumentExpiryStatus.noExpiry:
        return StatusPill(
          label: 'No expiry',
          backgroundColor: p.neutralBg,
          textColor: p.neutral,
          borderColor: p.neutralBorder,
        );
    }
  }
}

class VehicleExpiryBadge extends StatelessWidget {
  const VehicleExpiryBadge({
    super.key,
    required this.expiryStatus,
    this.expiredCount = 0,
    this.expiringSoonCount = 0,
  });

  final String? expiryStatus;
  final int expiredCount;
  final int expiringSoonCount;

  @override
  Widget build(BuildContext context) {
    final p = context.stark;
    final parsed = VehicleExpiryStatusInfo.fromApi(expiryStatus);
    switch (parsed) {
      case VehicleExpiryStatus.expired:
        return StatusPill(
          label: expiredCount > 0 ? '$expiredCount Expired' : 'Expired',
          backgroundColor: p.dangerBg,
          textColor: p.danger,
          borderColor: p.dangerBorder,
          showDot: true,
          pulse: true,
          monoLabel: expiredCount > 0,
        );
      case VehicleExpiryStatus.expiringSoon:
        return StatusPill(
          label: expiringSoonCount > 0
              ? '$expiringSoonCount Expiring'
              : 'Expiring soon',
          backgroundColor: p.warningBg,
          textColor: p.warning,
          borderColor: p.warningBorder,
          icon: Icons.schedule_rounded,
          monoLabel: expiringSoonCount > 0,
        );
      case VehicleExpiryStatus.valid:
        return StatusPill(
          label: 'Compliant',
          backgroundColor: p.successBg,
          textColor: p.success,
          borderColor: p.successBorder,
          icon: Icons.check_circle_outline_rounded,
        );
      case VehicleExpiryStatus.none:
        return StatusPill(
          label: 'No docs',
          backgroundColor: p.neutralBg,
          textColor: p.neutral,
          borderColor: p.neutralBorder,
        );
    }
  }
}
