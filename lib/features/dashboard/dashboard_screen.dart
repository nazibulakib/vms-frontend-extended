import 'package:flutter/material.dart';
import 'package:vms_frontend/core/theme/app_theme.dart';
import 'package:vms_frontend/core/utils/formatters.dart';
import 'package:vms_frontend/features/dashboard/dashboard_summary.dart';
import 'package:vms_frontend/features/vehicles/vehicle.dart';
import 'package:vms_frontend/features/vehicles/vehicle_document.dart';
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
        _DashboardHeader(
          onRefresh: _handleRefresh,
          isRefreshing: _isRefreshing,
          onCreateVehicle: widget.onCreateVehicle,
          onCreateDriver: widget.onCreateDriver,
        ),
        const SizedBox(height: 20),

        // Row 1: Fleet Status KPI Cards (clickable -> filtered Vehicle List)
        _FleetKpiRow(
          summary: s,
          operationalRate: operationalRate,
          onTapStatus: (status) => widget.onNavigateToVehicles(status: status),
          onTapAll: () => widget.onNavigateToVehicles(),
        ),
        const SizedBox(height: 16),

        // Row 2: Compliance, Drivers & Maintenance KPIs
        _ComplianceAndMaintenanceRow(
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
        const SizedBox(height: 24),

        // Row 3: Status Donut Chart & Vehicle Type Breakdown
        if (width >= 960)
          Row(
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
        else ...[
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
        const SizedBox(height: 24),

        // Row 4: Document Expiry Attention & Recent Maintenance
        if (width >= 960)
          Row(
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
        else ...[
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
        const SizedBox(height: 24),

        // Row 5: Operating Companies & Quick Actions
        if (width >= 960)
          Row(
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
        else ...[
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
        const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Dashboard',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: AppTheme.ink,
                letterSpacing: -0.3,
              ),
            ),
            SizedBox(height: 4),
            Text(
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
                  borderRadius: BorderRadius.circular(6),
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

        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            _KpiMetricCard(
              width: cardWidth,
              title: 'Total Fleet',
              value: '${summary.totalVehicles}',
              subtitle: '${summary.assignedVehicles} assigned to drivers',
              icon: Icons.directions_car_filled_outlined,
              color: AppTheme.starkBlue,
              bgColor: AppTheme.starkBlueLight,
              progress: 1.0,
              onTap: onTapAll,
            ),
            _KpiMetricCard(
              width: cardWidth,
              title: 'Active',
              value: '${summary.activeVehicles}',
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
              value: '${summary.maintenanceVehicles}',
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
              value: '${summary.inactiveVehicles}',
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

        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            _KpiMetricCard(
              width: cardWidth,
              title: 'Expired Docs',
              value: '${summary.expiredDocumentsCount}',
              subtitle:
                  '${summary.vehiclesWithExpiredDocsCount} vehicle(s) affected',
              icon: Icons.warning_amber_rounded,
              color: AppTheme.statusDisconnectedText,
              bgColor: AppTheme.statusDisconnectedBg,
              progress: summary.expiredDocumentsCount > 0 ? 1.0 : 0.0,
              onTap: onTapExpired,
            ),
            _KpiMetricCard(
              width: cardWidth,
              title: 'Expiring ≤${summary.expiringSoonDays}d',
              value: '${summary.expiringSoonDocumentsCount}',
              subtitle:
                  '${summary.vehiclesWithExpiringSoonDocsCount} vehicle(s) due soon',
              icon: Icons.schedule_rounded,
              color: AppTheme.statusWarningText,
              bgColor: AppTheme.statusWarningBg,
              progress: summary.expiringSoonDocumentsCount > 0 ? 1.0 : 0.0,
              onTap: onTapExpiringSoon,
            ),
            _KpiMetricCard(
              width: cardWidth,
              title: 'Drivers',
              value: '${summary.totalDrivers}',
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
              value: Formatters.currency(summary.totalMaintenanceCost),
              subtitle:
                  '${summary.totalMaintenanceRecords} total • ${Formatters.currency(summary.maintenanceCostLast30Days)} (30d)',
              icon: Icons.payments_outlined,
              color: AppTheme.starkNavy,
              bgColor: AppTheme.starkBlueLight,
              progress: 1.0,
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
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.bgColor,
    required this.progress,
    this.onTap,
  });

  final double width;
  final String title;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color color;
  final Color bgColor;
  final double progress;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          width: width,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppTheme.border),
            boxShadow: AppTheme.cardShadow,
          ),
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
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: bgColor,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Icon(icon, color: color, size: 17),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 22,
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
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: LinearProgressIndicator(
                  value: progress.clamp(0.0, 1.0),
                  backgroundColor: AppTheme.border,
                  valueColor: AlwaysStoppedAnimation<Color>(color),
                  minHeight: 4,
                ),
              ),
            ],
          ),
        ),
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
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppTheme.border),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(
                Icons.pie_chart_outline_rounded,
                size: 18,
                color: AppTheme.starkBlue,
              ),
              SizedBox(width: 8),
              Text(
                'Status Distribution',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.ink,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              SizedBox(
                width: 130,
                height: 130,
                child: CustomPaint(
                  painter: _StatusDonutPainter(
                    total: summary.totalVehicles,
                    active: summary.activeVehicles,
                    maintenance: summary.maintenanceVehicles,
                    inactive: summary.inactiveVehicles,
                  ),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${operationalRate.toStringAsFixed(0)}%',
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.ink,
                          ),
                        ),
                        const Text(
                          'Ready',
                          style: TextStyle(
                            fontSize: 10,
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
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(4),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 4),
        child: Row(
          children: [
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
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
    );
  }
}

class _StatusDonutPainter extends CustomPainter {
  const _StatusDonutPainter({
    required this.total,
    required this.active,
    required this.maintenance,
    required this.inactive,
  });

  final int total;
  final int active;
  final int maintenance;
  final int inactive;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - 24) / 2;
    const strokeWidth = 12.0;

    final bgPaint = Paint()
      ..color = AppTheme.border
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawCircle(center, radius, bgPaint);

    if (total == 0) return;

    double startAngle = -1.5707963;
    void drawSegment(int count, Color color) {
      if (count <= 0) return;
      final sweepAngle = (count / total) * 6.2831853;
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
      old.inactive != inactive;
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
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppTheme.border),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(
                Icons.category_outlined,
                size: 18,
                color: AppTheme.starkBlue,
              ),
              SizedBox(width: 8),
              Text(
                'Fleet by Vehicle Type',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.ink,
                ),
              ),
            ],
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
                padding: const EdgeInsets.only(bottom: 12),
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
                              fontSize: 12,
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
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(3),
                      child: LinearProgressIndicator(
                        value: pct.clamp(0.0, 1.0),
                        backgroundColor: AppTheme.border,
                        valueColor: const AlwaysStoppedAnimation<Color>(
                          AppTheme.starkBlue,
                        ),
                        minHeight: 5,
                      ),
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
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppTheme.border),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.assignment_late_outlined,
                size: 18,
                color: AppTheme.statusWarningText,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Document Expiry Watchlist (≤${expiringSoonDays}d)',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.ink,
                  ),
                ),
              ),
              TextButton(
                onPressed: onViewExpired,
                child: const Text('Filter list'),
              ),
            ],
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
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  onTap: () => onOpenVehicle(doc.vehicleId),
                  title: Text(
                    '${doc.vehicleNumber} • ${doc.documentType.label}',
                    style: const TextStyle(
                      color: AppTheme.ink,
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                  subtitle: Text(
                    '${doc.originalFilename} • Expires ${Formatters.displayDate(doc.expiryDate)}',
                    style: const TextStyle(
                      color: AppTheme.mutedInk,
                      fontSize: 11,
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
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppTheme.border),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.history_rounded,
                size: 18,
                color: AppTheme.starkBlue,
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Recent Maintenance',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.ink,
                  ),
                ),
              ),
              Text(
                '${summary.maintenanceCountLast30Days} in 30d',
                style: const TextStyle(
                  color: AppTheme.mutedInk,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (onManageMaintenance != null) ...[
                const SizedBox(width: 8),
                TextButton.icon(
                  onPressed: onManageMaintenance,
                  icon: const Icon(Icons.build_outlined, size: 14),
                  label: const Text('Log / Edit'),
                ),
              ],
            ],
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
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  onTap: () => onOpenVehicle(rec.vehicleId),
                  title: Text(
                    '${rec.vehicleNumber} • ${rec.maintenanceType}',
                    style: const TextStyle(
                      color: AppTheme.ink,
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                  subtitle: Text(
                    '${Formatters.displayDate(rec.serviceDate)} • ${rec.vendor}',
                    style: const TextStyle(
                      color: AppTheme.mutedInk,
                      fontSize: 11,
                    ),
                  ),
                  trailing: Text(
                    Formatters.currency(rec.cost),
                    style: const TextStyle(
                      color: AppTheme.ink,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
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
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppTheme.border),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.business_rounded, size: 18, color: AppTheme.starkBlue),
              SizedBox(width: 8),
              Text(
                'Operating Companies',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.ink,
                ),
              ),
            ],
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
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  children: [
                    Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: AppTheme.starkBlueLight,
                        borderRadius: BorderRadius.circular(6),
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
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.ink,
                      ),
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
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppTheme.border),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.flash_on_rounded, size: 18, color: AppTheme.starkBlue),
              SizedBox(width: 8),
              Text(
                'Quick Actions',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.ink,
                ),
              ),
            ],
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
