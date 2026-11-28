import 'package:flutter/material.dart';
import 'package:vms_frontend/core/theme/app_theme.dart';
import 'package:vms_frontend/core/utils/formatters.dart';
import 'package:vms_frontend/features/dashboard/dashboard_summary.dart';
import 'package:vms_frontend/features/vehicles/vehicle.dart';
import 'package:vms_frontend/features/vehicles/vehicle_document.dart';
import 'package:vms_frontend/shared/widgets/modern_motion.dart';
import 'package:vms_frontend/shared/widgets/status_badge.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({
    super.key,
    required this.summary,
    required this.onNavigateToVehicles,
    required this.onNavigateToDrivers,
    required this.onOpenVehicle,
    required this.onCreateVehicle,
    required this.onCreateDriver,
    required this.onRefresh,
    this.onManageMaintenance,
  });

  final DashboardSummary summary;
  final void Function({
    VehicleStatus? status,
    VehicleExpiryStatus? expiryStatus,
  })
  onNavigateToVehicles;
  final VoidCallback onNavigateToDrivers;
  final ValueChanged<String> onOpenVehicle;
  final VoidCallback onCreateVehicle;
  final VoidCallback onCreateDriver;
  final Future<void> Function() onRefresh;
  final VoidCallback? onManageMaintenance;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  bool _isRefreshing = false;

  Future<void> _handleRefresh() async {
    setState(() => _isRefreshing = true);
    try {
      await widget.onRefresh();
    } finally {
      if (mounted) setState(() => _isRefreshing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.summary;
    final width = MediaQuery.sizeOf(context).width;
    final padding = width < 600 ? 16.0 : 28.0;
    final operationalRate = s.totalVehicles == 0
        ? 0.0
        : (s.activeVehicles / s.totalVehicles) * 100;

    return ListView(
      padding: EdgeInsets.all(padding),
      children: [
        AnimatedEntrance(
          delayMs: 0,
          child: _DashboardHeader(
            onRefresh: _handleRefresh,
            isRefreshing: _isRefreshing,
            onCreateVehicle: widget.onCreateVehicle,
            onCreateDriver: widget.onCreateDriver,
          ),
        ),
        const SizedBox(height: 20),

        // Row 1: Fleet Status KPI Cards (clickable -> filtered Vehicle List)
        AnimatedEntrance(
          delayMs: 50,
          child: _FleetKpiRow(
            summary: s,
            operationalRate: operationalRate,
            onTapStatus: (status) => widget.onNavigateToVehicles(status: status),
            onTapAll: () => widget.onNavigateToVehicles(),
          ),
        ),
        const SizedBox(height: 16),

        // Row 2: Compliance, Drivers & Maintenance KPIs
        AnimatedEntrance(
          delayMs: 100,
          child: _ComplianceAndMaintenanceRow(
            summary: s,
            onTapExpired: () => widget.onNavigateToVehicles(
              expiryStatus: VehicleExpiryStatus.expired,
            ),
            onTapExpiringSoon: () => widget.onNavigateToVehicles(
              expiryStatus: VehicleExpiryStatus.expiringSoon,
            ),
            onTapDrivers: widget.onNavigateToDrivers,
            onTapMaintenanceVehicles: () => widget.onNavigateToVehicles(
              status: VehicleStatus.maintenance,
            ),
          ),
        ),
        const SizedBox(height: 24),

        // Row 3: Status Donut Chart & Vehicle Type Breakdown
        AnimatedEntrance(
          delayMs: 150,
          child: width >= 960
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 5,
                      child: _StatusDistributionCard(
                        summary: s,
                        operationalRate: operationalRate,
                        onTapStatus: (status) =>
                            widget.onNavigateToVehicles(status: status),
                      ),
                    ),
                    const SizedBox(width: 20),
                    Expanded(
                      flex: 6,
                      child: _VehicleTypeBreakdownCard(
                        totalCount: s.totalVehicles,
                        typeEntries: s.vehiclesByType,
                      ),
                    ),
                  ],
                )
              : Column(
                  children: [
                    _StatusDistributionCard(
                      summary: s,
                      operationalRate: operationalRate,
                      onTapStatus: (status) =>
                          widget.onNavigateToVehicles(status: status),
                    ),
                    const SizedBox(height: 20),
                    _VehicleTypeBreakdownCard(
                      totalCount: s.totalVehicles,
                      typeEntries: s.vehiclesByType,
                    ),
                  ],
                ),
        ),
        const SizedBox(height: 24),

        // Row 4: Document Expiry Attention & Recent Maintenance
        AnimatedEntrance(
          delayMs: 200,
          child: width >= 960
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 6,
                      child: _AttentionDocumentsCard(
                        expiringSoonDays: s.expiringSoonDays,
                        documents: s.attentionDocuments,
                        onOpenVehicle: widget.onOpenVehicle,
                        onViewExpired: () => widget.onNavigateToVehicles(
                          expiryStatus: VehicleExpiryStatus.expired,
                        ),
                      ),
                    ),
                    const SizedBox(width: 20),
                    Expanded(
                      flex: 5,
                      child: _RecentMaintenanceCard(
                        summary: s,
                        onOpenVehicle: widget.onOpenVehicle,
                        onManageMaintenance: widget.onManageMaintenance,
                      ),
                    ),
                  ],
                )
              : Column(
                  children: [
                    _AttentionDocumentsCard(
                      expiringSoonDays: s.expiringSoonDays,
                      documents: s.attentionDocuments,
                      onOpenVehicle: widget.onOpenVehicle,
                      onViewExpired: () => widget.onNavigateToVehicles(
                        expiryStatus: VehicleExpiryStatus.expired,
                      ),
                    ),
                    const SizedBox(height: 20),
                    _RecentMaintenanceCard(
                      summary: s,
                      onOpenVehicle: widget.onOpenVehicle,
                      onManageMaintenance: widget.onManageMaintenance,
                    ),
                  ],
                ),
        ),
        const SizedBox(height: 24),

        // Row 5: Operating Companies & Quick Actions
        AnimatedEntrance(
          delayMs: 250,
          child: width >= 960
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 6,
                      child: _CompanyAllocationCard(
                        totalCount: s.totalVehicles,
                        companies: s.vehiclesByCompany,
                      ),
                    ),
                    const SizedBox(width: 20),
                    Expanded(
                      flex: 5,
                      child: _QuickActionCard(
                        totalCount: s.totalVehicles,
                        totalDrivers: s.totalDrivers,
                        onNavigateToVehicles: () => widget.onNavigateToVehicles(),
                        onNavigateToDrivers: widget.onNavigateToDrivers,
                        onCreateVehicle: widget.onCreateVehicle,
                        onManageMaintenance: widget.onManageMaintenance,
                      ),
                    ),
                  ],
                )
              : Column(
                  children: [
                    _CompanyAllocationCard(
                      totalCount: s.totalVehicles,
                      companies: s.vehiclesByCompany,
                    ),
                    const SizedBox(height: 20),
                    _QuickActionCard(
                      totalCount: s.totalVehicles,
                      totalDrivers: s.totalDrivers,
                      onNavigateToVehicles: () => widget.onNavigateToVehicles(),
                      onNavigateToDrivers: widget.onNavigateToDrivers,
                      onCreateVehicle: widget.onCreateVehicle,
                      onManageMaintenance: widget.onManageMaintenance,
                    ),
                  ],
                ),
        ),
      ],
    );
  }
}

class _DashboardHeader extends StatelessWidget {
  const _DashboardHeader({
    required this.onRefresh,
    required this.isRefreshing,
    required this.onCreateVehicle,
    required this.onCreateDriver,
  });

  final Future<void> Function() onRefresh;
  final bool isRefreshing;
  final VoidCallback onCreateVehicle;
  final VoidCallback onCreateDriver;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Dashboard',
              style: AppTheme.displayStyle(
                fontSize: 24,
                fontWeight: FontWeight.w700,
                color: AppTheme.ink,
                letterSpacing: -0.4,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Fleet operations, document compliance, driver assignments, and maintenance telemetry.',
              style: TextStyle(color: AppTheme.mutedInk, fontSize: 13),
            ),
          ],
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton.outlined(
              tooltip: 'Refresh metrics',
              onPressed: isRefreshing ? null : onRefresh,
              icon: isRefreshing
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.refresh_rounded, size: 18),
              style: IconButton.styleFrom(
                side: const BorderSide(color: AppTheme.border),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppTheme.controlRadius),
                ),
              ),
            ),
            const SizedBox(width: 8),
            OutlinedButton.icon(
              onPressed: onCreateDriver,
              icon: const Icon(Icons.person_add_outlined, size: 16),
              label: const Text('New Driver'),
            ),
            const SizedBox(width: 8),
            FilledButton.icon(
              onPressed: onCreateVehicle,
              icon: const Icon(Icons.add, size: 16),
              label: const Text('New Vehicle'),
            ),
          ],
        ),
      ],
    );
  }
}

class _FleetKpiRow extends StatelessWidget {
  const _FleetKpiRow({
    required this.summary,
    required this.operationalRate,
    required this.onTapStatus,
    required this.onTapAll,
  });

  final DashboardSummary summary;
  final double operationalRate;
  final ValueChanged<VehicleStatus> onTapStatus;
  final VoidCallback onTapAll;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final cardWidth = constraints.maxWidth < 640
            ? (constraints.maxWidth - 12) / 2
            : (constraints.maxWidth - 36) / 4;

        final assignedRatio = summary.totalVehicles == 0
            ? 0.0
            : summary.assignedVehicles / summary.totalVehicles;

        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            _KpiMetricCard(
              width: cardWidth,
              title: 'Total Fleet',
              targetValue: summary.totalVehicles.toDouble(),
              formatter: (v) => '${v.round()}',
              subtitle: '${summary.assignedVehicles} assigned to drivers',
              icon: Icons.directions_car_filled_outlined,
              color: AppTheme.starkBlue,
              bgColor: AppTheme.starkBlueLight,
              progress: assignedRatio,
              onTap: onTapAll,
            ),
            _KpiMetricCard(
              width: cardWidth,
              title: 'Active',
              targetValue: summary.activeVehicles.toDouble(),
              formatter: (v) => '${v.round()}',
              subtitle: '${operationalRate.toStringAsFixed(1)}% of fleet',
              icon: Icons.check_circle_outline_rounded,
              color: AppTheme.statusConnectedText,
              bgColor: AppTheme.statusConnectedBg,
              progress: summary.totalVehicles == 0
                  ? 0.0
                  : summary.activeVehicles / summary.totalVehicles,
              onTap: () => onTapStatus(VehicleStatus.active),
            ),
            _KpiMetricCard(
              width: cardWidth,
              title: 'In Maintenance',
              targetValue: summary.maintenanceVehicles.toDouble(),
              formatter: (v) => '${v.round()}',
              subtitle: 'View maintenance queue',
              icon: Icons.build_circle_outlined,
              color: AppTheme.statusWarningText,
              bgColor: AppTheme.statusWarningBg,
              progress: summary.totalVehicles == 0
                  ? 0.0
                  : summary.maintenanceVehicles / summary.totalVehicles,
              onTap: () => onTapStatus(VehicleStatus.maintenance),
            ),
            _KpiMetricCard(
              width: cardWidth,
              title: 'Inactive',
              targetValue: summary.inactiveVehicles.toDouble(),
              formatter: (v) => '${v.round()}',
              subtitle: 'Reserve / offline',
              icon: Icons.pause_circle_outline_rounded,
              color: AppTheme.statusDisabledText,
              bgColor: AppTheme.statusDisabledBg,
              progress: summary.totalVehicles == 0
                  ? 0.0
                  : summary.inactiveVehicles / summary.totalVehicles,
              onTap: () => onTapStatus(VehicleStatus.inactive),
            ),
          ],
        );
      },
    );
  }
}

class _ComplianceAndMaintenanceRow extends StatelessWidget {
  const _ComplianceAndMaintenanceRow({
    required this.summary,
    required this.onTapExpired,
    required this.onTapExpiringSoon,
    required this.onTapDrivers,
    required this.onTapMaintenanceVehicles,
  });

  final DashboardSummary summary;
  final VoidCallback onTapExpired;
  final VoidCallback onTapExpiringSoon;
  final VoidCallback onTapDrivers;
  final VoidCallback onTapMaintenanceVehicles;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final cardWidth = constraints.maxWidth < 640
            ? (constraints.maxWidth - 12) / 2
            : (constraints.maxWidth - 36) / 4;

        final expiredFleetRatio = summary.totalVehicles == 0
            ? 0.0
            : summary.vehiclesWithExpiredDocsCount / summary.totalVehicles;
        final expiringFleetRatio = summary.totalVehicles == 0
            ? 0.0
            : summary.vehiclesWithExpiringSoonDocsCount / summary.totalVehicles;
        final recentSpendRatio = summary.totalMaintenanceCost <= 0
            ? 0.0
            : (summary.maintenanceCostLast30Days / summary.totalMaintenanceCost)
                  .clamp(0.0, 1.0);

        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            _KpiMetricCard(
              width: cardWidth,
              title: 'Expired Docs',
              targetValue: summary.expiredDocumentsCount.toDouble(),
              formatter: (v) => '${v.round()}',
              subtitle:
                  '${summary.vehiclesWithExpiredDocsCount} vehicle(s) affected',
              icon: Icons.warning_amber_rounded,
              color: AppTheme.statusDisconnectedText,
              bgColor: AppTheme.statusDisconnectedBg,
              progress: expiredFleetRatio,
              onTap: onTapExpired,
            ),
            _KpiMetricCard(
              width: cardWidth,
              title: 'Expiring ≤${summary.expiringSoonDays}d',
              targetValue: summary.expiringSoonDocumentsCount.toDouble(),
              formatter: (v) => '${v.round()}',
              subtitle:
                  '${summary.vehiclesWithExpiringSoonDocsCount} vehicle(s) due soon',
              icon: Icons.schedule_rounded,
              color: AppTheme.statusWarningText,
              bgColor: AppTheme.statusWarningBg,
              progress: expiringFleetRatio,
              onTap: onTapExpiringSoon,
            ),
            _KpiMetricCard(
              width: cardWidth,
              title: 'Drivers',
              targetValue: summary.totalDrivers.toDouble(),
              formatter: (v) => '${v.round()}',
              subtitle:
                  '${summary.activeDrivers} active • ${summary.assignedDrivers} assigned',
              icon: Icons.badge_outlined,
              color: AppTheme.starkBlue,
              bgColor: AppTheme.starkBlueLight,
              progress: summary.totalDrivers == 0
                  ? 0.0
                  : summary.activeDrivers / summary.totalDrivers,
              onTap: onTapDrivers,
            ),
            _KpiMetricCard(
              width: cardWidth,
              title: 'Maintenance Spend',
              targetValue: summary.totalMaintenanceCost,
              formatter: Formatters.currency,
              subtitle:
                  '${summary.totalMaintenanceRecords} total • ${Formatters.currency(summary.maintenanceCostLast30Days)} (30d)',
              icon: Icons.payments_outlined,
              color: AppTheme.starkNavy,
              bgColor: AppTheme.starkBlueLight,
              progress: recentSpendRatio,
              onTap: onTapMaintenanceVehicles,
            ),
          ],
        );
      },
    );
  }
}

class _KpiMetricCard extends StatelessWidget {
  const _KpiMetricCard({
    required this.width,
    required this.title,
    required this.targetValue,
    required this.formatter,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.bgColor,
    required this.progress,
    this.onTap,
  });

  final double width;
  final String title;
  final double targetValue;
  final String Function(double value) formatter;
  final String subtitle;
  final IconData icon;
  final Color color;
  final Color bgColor;
  final double progress;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InteractiveHoverCard(
      width: width,
      padding: const EdgeInsets.all(16),
      hoverBorderColor: color.withValues(alpha: 0.4),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    color: AppTheme.mutedInk,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: bgColor,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: color, size: 17),
              ),
            ],
          ),
          const SizedBox(height: 10),
          AnimatedMetricValue(
            target: targetValue,
            formatter: formatter,
            style: AppTheme.displayStyle(
              fontSize: 23,
              fontWeight: FontWeight.w800,
              color: AppTheme.ink,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          AnimatedProgressFill(
            progress: progress,
            color: color,
            minHeight: 5,
          ),
        ],
      ),
    );
  }
}

class _StatusDistributionCard extends StatelessWidget {
  const _StatusDistributionCard({
    required this.summary,
    required this.operationalRate,
    required this.onTapStatus,
  });

  final DashboardSummary summary;
  final double operationalRate;
  final ValueChanged<VehicleStatus> onTapStatus;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
        border: Border.all(color: AppTheme.border),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionCardHeader(
            icon: Icons.pie_chart_outline_rounded,
            title: 'Status Distribution',
          ),
          const SizedBox(height: 20),
          TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0, end: 1),
            duration: const Duration(milliseconds: 700),
            curve: Curves.easeOutCubic,
            builder: (context, progress, _) {
              final animatedPct = operationalRate * progress;
              return Row(
                children: [
                  SizedBox(
                    width: 136,
                    height: 136,
                    child: CustomPaint(
                      painter: _StatusDonutPainter(
                        total: summary.totalVehicles,
                        active: summary.activeVehicles,
                        maintenance: summary.maintenanceVehicles,
                        inactive: summary.inactiveVehicles,
                        sweepFraction: progress,
                      ),
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '${animatedPct.toStringAsFixed(0)}%',
                              style: AppTheme.displayStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.ink,
                              ),
                            ),
                            const Text(
                              'Ready',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.mutedInk,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 24),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _StatusLegendItem(
                          label: 'Active',
                          count: summary.activeVehicles,
                          total: summary.totalVehicles,
                          color: AppTheme.statusConnectedText,
                          onTap: () => onTapStatus(VehicleStatus.active),
                        ),
                        const SizedBox(height: 10),
                        _StatusLegendItem(
                          label: 'Maintenance',
                          count: summary.maintenanceVehicles,
                          total: summary.totalVehicles,
                          color: AppTheme.statusWarningText,
                          onTap: () => onTapStatus(VehicleStatus.maintenance),
                        ),
                        const SizedBox(height: 10),
                        _StatusLegendItem(
                          label: 'Inactive',
                          count: summary.inactiveVehicles,
                          total: summary.totalVehicles,
                          color: AppTheme.statusDisabledText,
                          onTap: () => onTapStatus(VehicleStatus.inactive),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _StatusLegendItem extends StatelessWidget {
  const _StatusLegendItem({
    required this.label,
    required this.count,
    required this.total,
    required this.color,
    required this.onTap,
  });

  final String label;
  final int count;
  final int total;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final pct = total == 0 ? 0.0 : (count / total) * 100;
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        hoverColor: AppTheme.surfaceAlt,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 8),
          child: Row(
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: AppTheme.ink,
                  ),
                ),
              ),
              Text(
                '$count (${pct.toStringAsFixed(0)}%)',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.mutedInk,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusDonutPainter extends CustomPainter {
  const _StatusDonutPainter({
    required this.total,
    required this.active,
    required this.maintenance,
    required this.inactive,
    required this.sweepFraction,
  });

  final int total;
  final int active;
  final int maintenance;
  final int inactive;
  final double sweepFraction;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - 24) / 2;
    const strokeWidth = 13.0;

    final bgPaint = Paint()
      ..color = AppTheme.border
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawCircle(center, radius, bgPaint);

    if (total == 0 || sweepFraction <= 0) return;

    double startAngle = -1.5707963;
    void drawSegment(int count, Color color) {
      if (count <= 0) return;
      final sweepAngle = (count / total) * 6.2831853 * sweepFraction;
      final paint = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.butt;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        sweepAngle,
        false,
        paint,
      );
      startAngle += sweepAngle;
    }

    drawSegment(active, AppTheme.statusConnectedText);
    drawSegment(maintenance, AppTheme.statusWarningText);
    drawSegment(inactive, AppTheme.statusDisabledText);
  }

  @override
  bool shouldRepaint(covariant _StatusDonutPainter old) =>
      old.total != total ||
      old.active != active ||
      old.maintenance != maintenance ||
      old.inactive != inactive ||
      old.sweepFraction != sweepFraction;
}

class _VehicleTypeBreakdownCard extends StatelessWidget {
  const _VehicleTypeBreakdownCard({
    required this.totalCount,
    required this.typeEntries,
  });

  final int totalCount;
  final List<BreakdownItem> typeEntries;

  IconData _iconForType(String type) {
    final lower = type.toLowerCase();
    if (lower.contains('truck') || lower.contains('lorry')) {
      return Icons.local_shipping_rounded;
    }
    if (lower.contains('van') ||
        lower.contains('hiace') ||
        lower.contains('micro')) {
      return Icons.airport_shuttle_rounded;
    }
    if (lower.contains('bus')) return Icons.directions_bus_rounded;
    if (lower.contains('bike') || lower.contains('motor')) {
      return Icons.two_wheeler_rounded;
    }
    return Icons.directions_car_rounded;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
        border: Border.all(color: AppTheme.border),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionCardHeader(
            icon: Icons.category_outlined,
            title: 'Fleet by Vehicle Type',
          ),
          const SizedBox(height: 16),
          if (typeEntries.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(
                child: Text(
                  'No vehicle types registered yet.',
                  style: TextStyle(color: AppTheme.mutedInk, fontSize: 13),
                ),
              ),
            )
          else
            ...typeEntries.take(5).map((entry) {
              final pct = totalCount == 0 ? 0.0 : entry.count / totalCount;
              return Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          _iconForType(entry.label),
                          size: 16,
                          color: AppTheme.starkBlue,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            entry.label,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.ink,
                            ),
                          ),
                        ),
                        Text(
                          '${entry.count} unit${entry.count == 1 ? '' : 's'} (${(pct * 100).toStringAsFixed(0)}%)',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.mutedInk,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 7),
                    AnimatedProgressFill(
                      progress: pct,
                      color: AppTheme.starkBlue,
                      minHeight: 6,
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }
}

class _AttentionDocumentsCard extends StatelessWidget {
  const _AttentionDocumentsCard({
    required this.expiringSoonDays,
    required this.documents,
    required this.onOpenVehicle,
    required this.onViewExpired,
  });

  final int expiringSoonDays;
  final List<AttentionDocumentItem> documents;
  final ValueChanged<String> onOpenVehicle;
  final VoidCallback onViewExpired;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
        border: Border.all(color: AppTheme.border),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionCardHeader(
            icon: Icons.assignment_late_outlined,
            iconColor: AppTheme.statusWarningText,
            iconBgColor: AppTheme.statusWarningBg,
            title: 'Document Expiry Watchlist (≤${expiringSoonDays}d)',
            trailing: TextButton(
              onPressed: onViewExpired,
              child: const Text('Filter list'),
            ),
          ),
          const SizedBox(height: 10),
          if (documents.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Center(
                child: Text(
                  'All tracked documents are currently valid.',
                  style: TextStyle(color: AppTheme.mutedInk, fontSize: 13),
                ),
              ),
            )
          else
            ...documents.map((doc) {
              return Material(
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(8),
                child: ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  hoverColor: AppTheme.surfaceAlt,
                  dense: true,
                  onTap: () => onOpenVehicle(doc.vehicleId),
                  title: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: doc.vehicleNumber,
                          style: AppTheme.monoStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.starkBlue,
                          ),
                        ),
                        TextSpan(
                          text: ' • ${doc.documentType.label}',
                          style: const TextStyle(
                            color: AppTheme.ink,
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                  subtitle: Text(
                    '${doc.originalFilename} • Expires ${Formatters.displayDate(doc.expiryDate)}',
                    style: const TextStyle(
                      color: AppTheme.mutedInk,
                      fontSize: 11.5,
                    ),
                  ),
                  trailing: DocumentExpiryBadge(
                    status: doc.expiryStatus,
                    daysUntilExpiry: doc.daysUntilExpiry,
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}

class _RecentMaintenanceCard extends StatelessWidget {
  const _RecentMaintenanceCard({
    required this.summary,
    required this.onOpenVehicle,
    this.onManageMaintenance,
  });

  final DashboardSummary summary;
  final ValueChanged<String> onOpenVehicle;
  final VoidCallback? onManageMaintenance;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
        border: Border.all(color: AppTheme.border),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionCardHeader(
            icon: Icons.history_rounded,
            title: 'Recent Maintenance',
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${summary.maintenanceCountLast30Days} in 30d',
                  style: const TextStyle(
                    color: AppTheme.mutedInk,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (onManageMaintenance != null) ...[
                  const SizedBox(width: 6),
                  TextButton.icon(
                    onPressed: onManageMaintenance,
                    icon: const Icon(Icons.build_outlined, size: 14),
                    label: const Text('Log / Edit'),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 10),
          if (summary.recentMaintenance.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Center(
                child: Text(
                  'No maintenance records logged yet.',
                  style: TextStyle(color: AppTheme.mutedInk, fontSize: 13),
                ),
              ),
            )
          else
            ...summary.recentMaintenance.map((rec) {
              return Material(
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(8),
                child: ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  hoverColor: AppTheme.surfaceAlt,
                  dense: true,
                  onTap: () => onOpenVehicle(rec.vehicleId),
                  title: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: rec.vehicleNumber,
                          style: AppTheme.monoStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.starkBlue,
                          ),
                        ),
                        TextSpan(
                          text: ' • ${rec.maintenanceType}',
                          style: const TextStyle(
                            color: AppTheme.ink,
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                  subtitle: Text(
                    '${Formatters.displayDate(rec.serviceDate)} • ${rec.vendor}',
                    style: const TextStyle(
                      color: AppTheme.mutedInk,
                      fontSize: 11.5,
                    ),
                  ),
                  trailing: Text(
                    Formatters.currency(rec.cost),
                    style: AppTheme.displayStyle(
                      color: AppTheme.ink,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}

class _CompanyAllocationCard extends StatelessWidget {
  const _CompanyAllocationCard({
    required this.totalCount,
    required this.companies,
  });

  final int totalCount;
  final List<BreakdownItem> companies;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
        border: Border.all(color: AppTheme.border),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionCardHeader(
            icon: Icons.business_rounded,
            title: 'Operating Companies',
          ),
          const SizedBox(height: 16),
          if (companies.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(
                child: Text(
                  'No company data registered.',
                  style: TextStyle(color: AppTheme.mutedInk, fontSize: 13),
                ),
              ),
            )
          else
            ...companies.take(4).map((entry) {
              final pct = totalCount == 0 ? 0.0 : entry.count / totalCount;
              return Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: AppTheme.starkBlueLight,
                            borderRadius: BorderRadius.circular(7),
                          ),
                          child: const Center(
                            child: Icon(
                              Icons.apartment_rounded,
                              size: 15,
                              color: AppTheme.starkBlue,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                entry.label,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: AppTheme.ink,
                                ),
                              ),
                              Text(
                                '${entry.count} vehicles allocated',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: AppTheme.mutedInk,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          '${(pct * 100).toStringAsFixed(0)}%',
                          style: AppTheme.displayStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.ink,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 7),
                    AnimatedProgressFill(
                      progress: pct,
                      color: AppTheme.starkNavy,
                      minHeight: 4,
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }
}

class _QuickActionCard extends StatelessWidget {
  const _QuickActionCard({
    required this.totalCount,
    required this.totalDrivers,
    required this.onNavigateToVehicles,
    required this.onNavigateToDrivers,
    required this.onCreateVehicle,
    this.onManageMaintenance,
  });

  final int totalCount;
  final int totalDrivers;
  final VoidCallback onNavigateToVehicles;
  final VoidCallback onNavigateToDrivers;
  final VoidCallback onCreateVehicle;
  final VoidCallback? onManageMaintenance;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
        border: Border.all(color: AppTheme.border),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionCardHeader(
            icon: Icons.flash_on_rounded,
            title: 'Quick Actions',
          ),
          const SizedBox(height: 12),
          const Text(
            'Jump directly to filtered vehicle records, driver roster, or register a new asset.',
            style: TextStyle(
              color: AppTheme.mutedInk,
              fontSize: 13,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 18),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              OutlinedButton.icon(
                onPressed: onNavigateToVehicles,
                icon: const Icon(Icons.directions_car_outlined, size: 16),
                label: Text('Vehicles ($totalCount)'),
              ),
              OutlinedButton.icon(
                onPressed: onNavigateToDrivers,
                icon: const Icon(Icons.badge_outlined, size: 16),
                label: Text('Drivers ($totalDrivers)'),
              ),
              if (onManageMaintenance != null)
                OutlinedButton.icon(
                  onPressed: onManageMaintenance,
                  icon: const Icon(Icons.build_outlined, size: 16),
                  label: const Text('Maintenance'),
                ),
              FilledButton.icon(
                onPressed: onCreateVehicle,
                icon: const Icon(Icons.add, size: 16),
                label: const Text('Add Vehicle'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
