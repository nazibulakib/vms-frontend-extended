import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:vms_frontend/core/theme/app_theme.dart';
import 'package:vms_frontend/core/utils/formatters.dart';
import 'package:vms_frontend/features/dashboard/dashboard_summary.dart';
import 'package:vms_frontend/features/vehicles/vehicle.dart';
import 'package:vms_frontend/features/vehicles/vehicle_document.dart';
import 'package:vms_frontend/shared/widgets/motion_kit.dart';
import 'package:vms_frontend/shared/widgets/status_badge.dart';

class DashboardScreen extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final p = context.stark;
    final total = summary.totalVehicles;
    final activePct = total == 0 ? 0.0 : summary.activeVehicles / total;
    final maintPct = total == 0 ? 0.0 : summary.maintenanceVehicles / total;
    final assignedPct = total == 0 ? 0.0 : summary.assignedVehicles / total;
    final expiredPct = total == 0
        ? 0.0
        : summary.vehiclesWithExpiredDocsCount / total;
    final expiringPct = total == 0
        ? 0.0
        : summary.vehiclesWithExpiringSoonDocsCount / total;
    final cost30Share = summary.totalMaintenanceCost <= 0
        ? 0.0
        : (summary.maintenanceCostLast30Days / summary.totalMaintenanceCost)
              .clamp(0.0, 1.0);

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final isCompact = width < 640;
        final isTabletOrUp = width >= 640;
        final isDesktop = width >= 1100;
        final twoColumnPanels = width >= 920;
        final padding = isCompact ? 16.0 : 28.0;
        final cols = isDesktop ? 4 : (isTabletOrUp ? 2 : 1);
        final cardWidth = (width - (padding * 2) - ((cols - 1) * 16)) / cols;

        final kpis = <_KpiSpec>[
          _KpiSpec(
            title: 'Total Fleet',
            numericValue: total.toDouble(),
            formatter: (v) => '${v.round()}',
            subtitle:
                '${summary.assignedVehicles} assigned • ${summary.unassignedVehicles} idle',
            icon: Icons.directions_car_filled_rounded,
            accentColor: p.primary,
            accentBg: p.primarySoft,
            summaryPill: '${(assignedPct * 100).round()}% assigned',
            onTap: () => onNavigateToVehicles(),
          ),
          _KpiSpec(
            title: 'Active Fleet',
            numericValue: summary.activeVehicles.toDouble(),
            formatter: (v) => '${v.round()}',
            subtitle: '${(activePct * 100).round()}% operational availability',
            icon: Icons.verified_rounded,
            accentColor: p.success,
            accentBg: p.successBg,
            progressRatio: activePct,
            onTap: () => onNavigateToVehicles(status: VehicleStatus.active),
          ),
          _KpiSpec(
            title: 'In Maintenance',
            numericValue: summary.maintenanceVehicles.toDouble(),
            formatter: (v) => '${v.round()}',
            subtitle: summary.maintenanceVehicles == 0
                ? 'No units in workshop'
                : '${(maintPct * 100).round()}% undergoing service',
            icon: Icons.build_circle_outlined,
            accentColor: p.warning,
            accentBg: p.warningBg,
            progressRatio: maintPct,
            onTap: () =>
                onNavigateToVehicles(status: VehicleStatus.maintenance),
          ),
          _KpiSpec(
            title: 'Drivers',
            numericValue: summary.totalDrivers.toDouble(),
            formatter: (v) => '${v.round()}',
            subtitle:
                '${summary.activeDrivers} active • ${summary.assignedDrivers} on duty',
            icon: Icons.badge_rounded,
            accentColor: p.info,
            accentBg: p.infoBg,
            summaryPill: '${summary.activeDrivers} active roster',
            onTap: onNavigateToDrivers,
          ),
          _KpiSpec(
            title: 'Expired Docs',
            numericValue: summary.expiredDocumentsCount.toDouble(),
            formatter: (v) => '${v.round()}',
            subtitle:
                '${summary.vehiclesWithExpiredDocsCount} vehicle${summary.vehiclesWithExpiredDocsCount == 1 ? '' : 's'} impacted',
            icon: Icons.gpp_bad_rounded,
            accentColor: summary.expiredDocumentsCount > 0
                ? p.danger
                : p.success,
            accentBg: summary.expiredDocumentsCount > 0
                ? p.dangerBg
                : p.successBg,
            progressRatio: expiredPct,
            onTap: () =>
                onNavigateToVehicles(expiryStatus: VehicleExpiryStatus.expired),
          ),
          _KpiSpec(
            title: 'Expiring ≤${summary.expiringSoonDays}d',
            numericValue: summary.expiringSoonDocumentsCount.toDouble(),
            formatter: (v) => '${v.round()}',
            subtitle:
                '${summary.vehiclesWithExpiringSoonDocsCount} vehicle${summary.vehiclesWithExpiringSoonDocsCount == 1 ? '' : 's'} due soon',
            icon: Icons.schedule_rounded,
            accentColor: summary.expiringSoonDocumentsCount > 0
                ? p.warning
                : p.success,
            accentBg: summary.expiringSoonDocumentsCount > 0
                ? p.warningBg
                : p.successBg,
            progressRatio: expiringPct,
            onTap: () => onNavigateToVehicles(
              expiryStatus: VehicleExpiryStatus.expiringSoon,
            ),
          ),
          _KpiSpec(
            title: '30d Service Cost',
            numericValue: summary.maintenanceCostLast30Days,
            formatter: Formatters.currency,
            subtitle:
                '${summary.maintenanceCountLast30Days} service log${summary.maintenanceCountLast30Days == 1 ? '' : 's'} • ${(cost30Share * 100).round()}% share',
            icon: Icons.trending_up_rounded,
            accentColor: p.info,
            accentBg: p.infoBg,
            progressRatio: cost30Share,
            isCompactCurrency: true,
            onTap: onManageMaintenance,
          ),
          _KpiSpec(
            title: 'Maintenance Spend',
            numericValue: summary.totalMaintenanceCost,
            formatter: Formatters.currency,
            subtitle:
                '${summary.totalMaintenanceRecords} total maintenance record${summary.totalMaintenanceRecords == 1 ? '' : 's'}',
            icon: Icons.account_balance_wallet_outlined,
            accentColor: p.primary,
            accentBg: p.primarySoft,
            summaryPill: 'Lifetime ledger',
            isCompactCurrency: true,
            onTap: onManageMaintenance,
          ),
        ];

        return RefreshIndicator(
          onRefresh: onRefresh,
          child: ListView(
            padding: EdgeInsets.all(padding),
            children: [
              StaggeredEntrance(
                delayMs: 0,
                child: ResponsivePageHeader(
                  title: 'Dashboard',
                  subtitle:
                      'Live overview of Stark Group vehicle availability, document compliance, and maintenance spend.',
                  actions: [
                    OutlinedButton.icon(
                      onPressed: onCreateDriver,
                      icon: const Icon(Icons.badge_outlined, size: 16),
                      label: const Text('New Driver'),
                    ),
                    FilledButton.icon(
                      onPressed: onCreateVehicle,
                      icon: const Icon(Icons.add_rounded, size: 17),
                      label: const Text('New Vehicle'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Primary + Compliance Bento KPI Grid
              StaggeredEntrance(
                delayMs: 50,
                child: Wrap(
                  spacing: 16,
                  runSpacing: 16,
                  children: [
                    for (final spec in kpis)
                      SizedBox(
                        width: cols == 1
                            ? width - (padding * 2)
                            : cardWidth.clamp(210.0, width),
                        child: _KpiBentoCard(spec: spec),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Paired Row 1: Interactive Donut + Vehicle Type Breakdown
              StaggeredEntrance(
                delayMs: 110,
                child: _PairedBentoRow(
                  twoColumns: twoColumnPanels,
                  leftFlex: 5,
                  rightFlex: 7,
                  left: _StatusDistributionCard(
                    summary: summary,
                    onSelectStatus: (status) =>
                        onNavigateToVehicles(status: status),
                  ),
                  right: _VehicleTypeBreakdownCard(
                    totalCount: summary.totalVehicles,
                    typeEntries: summary.vehiclesByType,
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Paired Row 2: Expiry Watchlist + Recent Maintenance
              StaggeredEntrance(
                delayMs: 160,
                child: _PairedBentoRow(
                  twoColumns: twoColumnPanels,
                  left: _AttentionDocumentsCard(
                    expiringSoonDays: summary.expiringSoonDays,
                    documents: summary.attentionDocuments,
                    onOpenVehicle: onOpenVehicle,
                    onViewExpired: () => onNavigateToVehicles(
                      expiryStatus: VehicleExpiryStatus.expired,
                    ),
                  ),
                  right: _RecentMaintenanceCard(
                    summary: summary,
                    onOpenVehicle: onOpenVehicle,
                    onManageMaintenance: onManageMaintenance,
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Paired Row 3: Operating Companies + Deduplicated Quick Filter Shortcuts
              StaggeredEntrance(
                delayMs: 210,
                child: _PairedBentoRow(
                  twoColumns: twoColumnPanels,
                  leftFlex: 5,
                  rightFlex: 7,
                  left: _CompanyAllocationCard(
                    totalCount: summary.totalVehicles,
                    companies: summary.vehiclesByCompany,
                  ),
                  right: _QuickFilterShortcutsCard(
                    summary: summary,
                    twoColumnTiles: width >= 540,
                    onNavigateToVehicles: onNavigateToVehicles,
                    onNavigateToDrivers: onNavigateToDrivers,
                    onManageMaintenance: onManageMaintenance,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _PairedBentoRow extends StatelessWidget {
  const _PairedBentoRow({
    required this.twoColumns,
    required this.left,
    required this.right,
    this.leftFlex = 1,
    this.rightFlex = 1,
  });

  final bool twoColumns;
  final Widget left;
  final Widget right;
  final int leftFlex;
  final int rightFlex;

  @override
  Widget build(BuildContext context) {
    if (!twoColumns) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [left, const SizedBox(height: 16), right],
      );
    }

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(flex: leftFlex, child: left),
          const SizedBox(width: 16),
          Expanded(flex: rightFlex, child: right),
        ],
      ),
    );
  }
}

class _KpiSpec {
  const _KpiSpec({
    required this.title,
    required this.numericValue,
    required this.formatter,
    required this.subtitle,
    required this.icon,
    required this.accentColor,
    required this.accentBg,
    this.progressRatio,
    this.summaryPill,
    this.isCompactCurrency = false,
    this.onTap,
  });

  final String title;
  final double numericValue;
  final String Function(double) formatter;
  final String subtitle;
  final IconData icon;
  final Color accentColor;
  final Color accentBg;
  final double? progressRatio;
  final String? summaryPill;
  final bool isCompactCurrency;
  final VoidCallback? onTap;
}

class _KpiBentoCard extends StatefulWidget {
  const _KpiBentoCard({required this.spec});

  final _KpiSpec spec;

  @override
  State<_KpiBentoCard> createState() => _KpiBentoCardState();
}

class _KpiBentoCardState extends State<_KpiBentoCard> {
  final ValueNotifier<bool> _hovered = ValueNotifier(false);

  @override
  void dispose() {
    _hovered.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.stark;
    final spec = widget.spec;
    final reduceMotion = MotionConfig.animationsDisabled(context);

    return MouseRegion(
      onEnter: (_) => _hovered.value = true,
      onExit: (_) => _hovered.value = false,
      child: InteractiveSurface(
        onTap: spec.onTap,
        padding: const EdgeInsets.all(18),
        hoverBorderColor: spec.accentColor.withValues(alpha: 0.45),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: spec.accentBg,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: spec.accentColor.withValues(alpha: 0.22),
                    ),
                  ),
                  child: Icon(spec.icon, size: 19, color: spec.accentColor),
                ),
                const Spacer(),
                if (spec.onTap != null)
                  ValueListenableBuilder<bool>(
                    valueListenable: _hovered,
                    builder: (context, hovered, _) {
                      return AnimatedContainer(
                        duration: reduceMotion
                            ? Duration.zero
                            : StarkTokens.microDuration,
                        curve: StarkTokens.easeOut,
                        transform: Matrix4.identity()
                          ..translateByDouble(
                            hovered ? 2.0 : 0.0,
                            hovered ? -2.0 : 0.0,
                            0.0,
                            1.0,
                          ),
                        child: Icon(
                          Icons.north_east_rounded,
                          size: 16,
                          color: hovered ? spec.accentColor : p.subtleInk,
                        ),
                      );
                    },
                  ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              spec.title,
              style: TextStyle(
                color: p.mutedInk,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            AnimatedMetricCounter(
              value: spec.numericValue,
              builder: (context, animatedValue) {
                return FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    spec.formatter(animatedValue),
                    maxLines: 1,
                    style: StarkTokens.displayStyle(
                      color: p.ink,
                      fontSize: spec.isCompactCurrency ? 22 : 28,
                      fontWeight: FontWeight.w700,
                      tabularFigures: true,
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 4),
            Text(
              spec.subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: p.subtleInk,
                fontSize: 11.5,
                fontWeight: FontWeight.w500,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(height: 14),
            if (spec.progressRatio != null)
              AnimatedProgressFill(
                progress: spec.progressRatio!,
                color: spec.accentColor,
                minHeight: 4,
              )
            else ...[
              Divider(color: p.borderSubtle, height: 1),
              const SizedBox(height: 10),
              if (spec.summaryPill != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: p.surfaceNested,
                    borderRadius: BorderRadius.circular(StarkTokens.radiusPill),
                    border: Border.all(color: p.border),
                  ),
                  child: Text(
                    spec.summaryPill!,
                    style: TextStyle(
                      color: p.mutedInk,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _DonutSegment {
  const _DonutSegment({
    required this.label,
    required this.shortLabel,
    required this.count,
    required this.color,
    required this.status,
  });

  final String label;
  final String shortLabel;
  final int count;
  final Color color;
  final VehicleStatus status;
}

class _StatusDistributionCard extends StatefulWidget {
  const _StatusDistributionCard({
    required this.summary,
    required this.onSelectStatus,
  });

  final DashboardSummary summary;
  final ValueChanged<VehicleStatus> onSelectStatus;

  @override
  State<_StatusDistributionCard> createState() =>
      _StatusDistributionCardState();
}

class _StatusDistributionCardState extends State<_StatusDistributionCard> {
  final ValueNotifier<int?> _hoveredIndex = ValueNotifier(null);

  @override
  void dispose() {
    _hoveredIndex.dispose();
    super.dispose();
  }

  int? _hitTestSegment(
    Offset localPos,
    Size canvasSize,
    List<_DonutSegment> segments,
    int total,
  ) {
    if (total == 0) return null;
    final center = Offset(canvasSize.width / 2, canvasSize.height / 2);
    final delta = localPos - center;
    final radius = (math.min(canvasSize.width, canvasSize.height) / 2) - 16;
    final dist = delta.distance;
    if (dist < radius - 18 || dist > radius + 18) return null;

    double angle = math.atan2(delta.dy, delta.dx);
    // Shift from -pi/2 top start into 0..2*pi clockwise range
    angle -= -math.pi / 2;
    while (angle < 0) {
      angle += math.pi * 2;
    }
    while (angle >= math.pi * 2) {
      angle -= math.pi * 2;
    }

    double cursor = 0.0;
    for (var i = 0; i < segments.length; i++) {
      final seg = segments[i];
      if (seg.count <= 0) continue;
      final sweep = (seg.count / total) * math.pi * 2;
      if (angle >= cursor && angle <= cursor + sweep) {
        return i;
      }
      cursor += sweep;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final p = context.stark;
    final s = widget.summary;
    final total = s.totalVehicles;
    final segments = <_DonutSegment>[
      _DonutSegment(
        label: 'Active',
        shortLabel: 'ACTIVE',
        count: s.activeVehicles,
        color: p.success,
        status: VehicleStatus.active,
      ),
      _DonutSegment(
        label: 'In Maintenance',
        shortLabel: 'SERVICE',
        count: s.maintenanceVehicles,
        color: p.warning,
        status: VehicleStatus.maintenance,
      ),
      _DonutSegment(
        label: 'Inactive',
        shortLabel: 'INACTIVE',
        count: s.inactiveVehicles,
        color: p.neutral,
        status: VehicleStatus.inactive,
      ),
    ];

    const chartSize = Size(164, 164);

    return StarkSurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionCardHeader(
            icon: Icons.pie_chart_outline_rounded,
            title: 'Fleet Status Mix',
            subtitle: 'Interactive live availability split',
          ),
          const SizedBox(height: 18),
          ValueListenableBuilder<int?>(
            valueListenable: _hoveredIndex,
            builder: (context, hoveredIdx, _) {
              final hoveredSeg =
                  hoveredIdx != null &&
                      hoveredIdx >= 0 &&
                      hoveredIdx < segments.length
                  ? segments[hoveredIdx]
                  : null;
              final pct = hoveredSeg != null && total > 0
                  ? ((hoveredSeg.count / total) * 100).round()
                  : null;

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      // Interactive Donut with RepaintBoundary
                      Stack(
                        alignment: Alignment.center,
                        clipBehavior: Clip.none,
                        children: [
                          MouseRegion(
                            cursor: hoveredSeg != null
                                ? SystemMouseCursors.click
                                : MouseCursor.defer,
                            onHover: (event) {
                              final hit = _hitTestSegment(
                                event.localPosition,
                                chartSize,
                                segments,
                                total,
                              );
                              if (_hoveredIndex.value != hit) {
                                _hoveredIndex.value = hit;
                              }
                            },
                            onExit: (_) => _hoveredIndex.value = null,
                            child: GestureDetector(
                              onTapUp: (details) {
                                final hit = _hitTestSegment(
                                  details.localPosition,
                                  chartSize,
                                  segments,
                                  total,
                                );
                                if (hit != null) {
                                  widget.onSelectStatus(segments[hit].status);
                                }
                              },
                              child: SizedBox(
                                width: chartSize.width,
                                height: chartSize.height,
                                child: RepaintBoundary(
                                  child: TweenAnimationBuilder<double>(
                                    tween: Tween<double>(
                                      begin: MotionConfig.animationsDisabled(
                                            context,
                                          )
                                          ? 1.0
                                          : 0.0,
                                      end: 1.0,
                                    ),
                                    duration: StarkTokens.chartDuration,
                                    curve: StarkTokens.easeOut,
                                    builder: (context, sweep, _) {
                                      return CustomPaint(
                                        painter: _StatusDonutPainter(
                                          segments: segments,
                                          total: total,
                                          sweepFraction: sweep,
                                          hoveredIndex: hoveredIdx,
                                          trackColor: p.borderSubtle,
                                        ),
                                        child: Center(
                                          child: AnimatedSwitcher(
                                            duration: StarkTokens.microDuration,
                                            child: Column(
                                              key: ValueKey(hoveredIdx),
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Text(
                                                  hoveredSeg != null
                                                      ? '${hoveredSeg.count}'
                                                      : '$total',
                                                  style:
                                                      StarkTokens.displayStyle(
                                                        color:
                                                            hoveredSeg?.color ??
                                                            p.ink,
                                                        fontSize: 24,
                                                        fontWeight:
                                                            FontWeight.w700,
                                                        tabularFigures: true,
                                                      ),
                                                ),
                                                Text(
                                                  hoveredSeg != null
                                                      ? '${hoveredSeg.shortLabel} • $pct%'
                                                      : 'VEHICLES',
                                                  style: TextStyle(
                                                    color:
                                                        hoveredSeg?.color ??
                                                        p.subtleInk,
                                                    fontSize: 9.5,
                                                    fontWeight: FontWeight.w700,
                                                    letterSpacing: 0.7,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                              ),
                            ),
                          ),
                          if (hoveredSeg != null)
                            Positioned(
                              top: -10,
                              child: IgnorePointer(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: p.surfaceElevated,
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: hoveredSeg.color.withValues(
                                        alpha: 0.4,
                                      ),
                                    ),
                                    boxShadow: p.cardShadows,
                                  ),
                                  child: Text(
                                    '${hoveredSeg.label}: ${hoveredSeg.count} ($pct%)',
                                    style: TextStyle(
                                      color: p.ink,
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(width: 18),
                      Expanded(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            for (var i = 0; i < segments.length; i++)
                              Padding(
                                padding: EdgeInsets.only(
                                  bottom: i == segments.length - 1 ? 0 : 8,
                                ),
                                child: _InteractiveLegendRow(
                                  segment: segments[i],
                                  total: total,
                                  isHovered: hoveredIdx == i,
                                  dimmed: hoveredIdx != null && hoveredIdx != i,
                                  onHoverChanged: (hovering) {
                                    _hoveredIndex.value = hovering ? i : null;
                                  },
                                  onTap: () =>
                                      widget.onSelectStatus(segments[i].status),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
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

class _InteractiveLegendRow extends StatelessWidget {
  const _InteractiveLegendRow({
    required this.segment,
    required this.total,
    required this.isHovered,
    required this.dimmed,
    required this.onHoverChanged,
    required this.onTap,
  });

  final _DonutSegment segment;
  final int total;
  final bool isHovered;
  final bool dimmed;
  final ValueChanged<bool> onHoverChanged;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.stark;
    final pct = total == 0 ? 0 : ((segment.count / total) * 100).round();

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => onHoverChanged(true),
      onExit: (_) => onHoverChanged(false),
      child: AnimatedOpacity(
        opacity: dimmed ? 0.45 : 1.0,
        duration: StarkTokens.microDuration,
        child: Material(
          color: isHovered ? segment.color.withValues(alpha: 0.1) : p.surfaceNested,
          borderRadius: BorderRadius.circular(10),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: isHovered
                      ? segment.color.withValues(alpha: 0.4)
                      : p.borderSubtle,
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: segment.color,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      segment.label,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: p.ink,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Text(
                    '${segment.count} ($pct%)',
                    style: StarkTokens.monoStyle(
                      color: isHovered ? segment.color : p.mutedInk,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _StatusDonutPainter extends CustomPainter {
  const _StatusDonutPainter({
    required this.segments,
    required this.total,
    required this.sweepFraction,
    required this.hoveredIndex,
    required this.trackColor,
  });

  final List<_DonutSegment> segments;
  final int total;
  final double sweepFraction;
  final int? hoveredIndex;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) / 2) - 16;

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 17;
    canvas.drawCircle(center, radius, trackPaint);

    if (total <= 0 || sweepFraction <= 0.005) return;

    final nonZeroCount = segments.where((s) => s.count > 0).length;
    final gapAngle = (nonZeroCount > 1 ? 0.045 : 0.0) * sweepFraction;
    double startAngle = -math.pi / 2;

    for (var i = 0; i < segments.length; i++) {
      final seg = segments[i];
      if (seg.count <= 0) continue;
      final isHovered = hoveredIndex == i;
      final isDimmed = hoveredIndex != null && !isHovered;

      final rawSweep = (seg.count / total) * math.pi * 2 * sweepFraction;
      final drawSweep = math.max(0.0, rawSweep - gapAngle);
      if (drawSweep <= 0) {
        startAngle += rawSweep;
        continue;
      }
      final paint = Paint()
        ..color = isDimmed ? seg.color.withValues(alpha: 0.28) : seg.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = isHovered ? 22.0 : 17.0
        ..strokeCap = StrokeCap.round;

      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle + (gapAngle / 2),
        drawSweep,
        false,
        paint,
      );
      startAngle += rawSweep;
    }
  }

  @override
  bool shouldRepaint(covariant _StatusDonutPainter old) =>
      old.total != total ||
      old.sweepFraction != sweepFraction ||
      old.hoveredIndex != hoveredIndex ||
      old.trackColor != trackColor ||
      old.segments.length != segments.length;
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
    final p = context.stark;
    return StarkSurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionCardHeader(
            icon: Icons.category_outlined,
            title: 'Fleet by Vehicle Type',
            subtitle: 'Asset distribution across classes',
          ),
          const SizedBox(height: 18),
          if (typeEntries.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 28),
              child: Center(
                child: Text(
                  'No vehicle types registered yet.',
                  style: TextStyle(color: p.mutedInk, fontSize: 13),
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
                        Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: p.primarySoft,
                            borderRadius: BorderRadius.circular(7),
                          ),
                          child: Icon(
                            _iconForType(entry.label),
                            size: 15,
                            color: p.primary,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            entry.label,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: p.ink,
                            ),
                          ),
                        ),
                        Text(
                          '${entry.count} unit${entry.count == 1 ? '' : 's'} (${(pct * 100).toStringAsFixed(0)}%)',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: p.mutedInk,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 7),
                    AnimatedProgressFill(
                      progress: pct,
                      color: p.primary,
                      minHeight: 5,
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
    final p = context.stark;
    return StarkSurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionCardHeader(
            icon: Icons.assignment_late_outlined,
            iconColor: p.warning,
            iconBgColor: p.warningBg,
            title: 'Document Expiry Watchlist (≤${expiringSoonDays}d)',
            subtitle: 'Immediate compliance renewals',
            trailing: TextButton(
              onPressed: onViewExpired,
              child: const Text('Filter list'),
            ),
          ),
          const SizedBox(height: 14),
          if (documents.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 28),
              child: Center(
                child: Column(
                  children: [
                    Icon(
                      Icons.verified_outlined,
                      size: 26,
                      color: p.success,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'All tracked documents are currently valid.',
                      style: TextStyle(color: p.mutedInk, fontSize: 13),
                    ),
                  ],
                ),
              ),
            )
          else
            ...documents.map((doc) {
              final isCritical =
                  doc.expiryStatus == DocumentExpiryStatus.expired;
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: InteractiveSurface(
                  onTap: () => onOpenVehicle(doc.vehicleId),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  borderRadius: StarkTokens.radiusNested,
                  backgroundColor: isCritical
                      ? p.dangerBg.withValues(alpha: 0.45)
                      : p.surfaceNested,
                  borderColor: isCritical ? p.dangerBorder : p.borderSubtle,
                  liftOnHover: false,
                  elevated: false,
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text.rich(
                              TextSpan(
                                children: [
                                  TextSpan(
                                    text: doc.vehicleNumber,
                                    style: StarkTokens.monoStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                      color: p.primary,
                                    ),
                                  ),
                                  TextSpan(
                                    text: ' • ${doc.documentType.label}',
                                    style: TextStyle(
                                      color: p.ink,
                                      fontWeight: FontWeight.w600,
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '${doc.originalFilename} • Expires ${Formatters.displayDate(doc.expiryDate)}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: p.mutedInk,
                                fontSize: 11.5,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      DocumentExpiryBadge(
                        status: doc.expiryStatus,
                        daysUntilExpiry: doc.daysUntilExpiry,
                      ),
                    ],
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
    final p = context.stark;
    return StarkSurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionCardHeader(
            icon: Icons.history_rounded,
            title: 'Recent Maintenance',
            subtitle: '${summary.maintenanceCountLast30Days} service(s) in 30d',
            trailing: onManageMaintenance != null
                ? TextButton.icon(
                    onPressed: onManageMaintenance,
                    icon: const Icon(Icons.build_outlined, size: 14),
                    label: const Text('Log / Edit'),
                  )
                : null,
          ),
          const SizedBox(height: 14),
          if (summary.recentMaintenance.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 28),
              child: Center(
                child: Column(
                  children: [
                    Icon(
                      Icons.build_circle_outlined,
                      size: 26,
                      color: p.subtleInk,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'No maintenance records logged yet.',
                      style: TextStyle(color: p.mutedInk, fontSize: 13),
                    ),
                  ],
                ),
              ),
            )
          else
            ...summary.recentMaintenance.map((rec) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: InteractiveSurface(
                  onTap: () => onOpenVehicle(rec.vehicleId),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  borderRadius: StarkTokens.radiusNested,
                  backgroundColor: p.surfaceNested,
                  borderColor: p.borderSubtle,
                  liftOnHover: false,
                  elevated: false,
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text.rich(
                              TextSpan(
                                children: [
                                  TextSpan(
                                    text: rec.vehicleNumber,
                                    style: StarkTokens.monoStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                      color: p.primary,
                                    ),
                                  ),
                                  TextSpan(
                                    text: ' • ${rec.maintenanceType}',
                                    style: TextStyle(
                                      color: p.ink,
                                      fontWeight: FontWeight.w600,
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '${Formatters.displayDate(rec.serviceDate)} • ${rec.vendor}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: p.mutedInk,
                                fontSize: 11.5,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        Formatters.currency(rec.cost),
                        style: StarkTokens.displayStyle(
                          color: p.ink,
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                          tabularFigures: true,
                        ),
                      ),
                    ],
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
    final p = context.stark;
    return StarkSurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionCardHeader(
            icon: Icons.business_rounded,
            title: 'Operating Companies',
            subtitle: 'Fleet allocation by entity',
          ),
          const SizedBox(height: 18),
          if (companies.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 28),
              child: Center(
                child: Text(
                  'No company data registered.',
                  style: TextStyle(color: p.mutedInk, fontSize: 13),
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
                          width: 30,
                          height: 30,
                          decoration: BoxDecoration(
                            color: p.primarySoft,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: p.primaryBorder),
                          ),
                          child: Icon(
                            Icons.apartment_rounded,
                            size: 15,
                            color: p.primary,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                entry.label,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: p.ink,
                                ),
                              ),
                              Text(
                                '${entry.count} vehicle${entry.count == 1 ? '' : 's'} allocated',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: p.mutedInk,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          '${(pct * 100).toStringAsFixed(0)}%',
                          style: StarkTokens.displayStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: p.ink,
                            tabularFigures: true,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    AnimatedProgressFill(
                      progress: pct,
                      color: context.isDarkMode ? p.primary : p.brandNavy,
                      minHeight: 5,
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

class _QuickFilterShortcutsCard extends StatelessWidget {
  const _QuickFilterShortcutsCard({
    required this.summary,
    required this.twoColumnTiles,
    required this.onNavigateToVehicles,
    required this.onNavigateToDrivers,
    this.onManageMaintenance,
  });

  final DashboardSummary summary;
  final bool twoColumnTiles;
  final void Function({
    VehicleStatus? status,
    VehicleExpiryStatus? expiryStatus,
  })
  onNavigateToVehicles;
  final VoidCallback onNavigateToDrivers;
  final VoidCallback? onManageMaintenance;

  @override
  Widget build(BuildContext context) {
    final p = context.stark;
    final alertCount =
        summary.expiredDocumentsCount + summary.expiringSoonDocumentsCount;

    final tile1 = _ShortcutTile(
      icon: Icons.directions_car_outlined,
      title: 'View All Vehicles',
      subtitle: '${summary.totalVehicles} fleet units',
      color: p.primary,
      bgColor: p.primarySoft,
      onTap: () => onNavigateToVehicles(),
    );
    final tile2 = _ShortcutTile(
      icon: Icons.notification_important_outlined,
      title: 'View Expiring Docs',
      subtitle: '$alertCount compliance alerts',
      color: alertCount > 0 ? p.warning : p.success,
      bgColor: alertCount > 0 ? p.warningBg : p.successBg,
      onTap: () => onNavigateToVehicles(
        expiryStatus: summary.expiredDocumentsCount > 0
            ? VehicleExpiryStatus.expired
            : VehicleExpiryStatus.expiringSoon,
      ),
    );
    final tile3 = _ShortcutTile(
      icon: Icons.badge_outlined,
      title: 'Driver Roster',
      subtitle: '${summary.totalDrivers} licensed drivers',
      color: p.info,
      bgColor: p.infoBg,
      onTap: onNavigateToDrivers,
    );
    final tile4 = onManageMaintenance != null
        ? _ShortcutTile(
            icon: Icons.build_outlined,
            title: 'Log Maintenance',
            subtitle: '${summary.totalMaintenanceRecords} service entries',
            color: p.warning,
            bgColor: p.warningBg,
            onTap: onManageMaintenance!,
          )
        : _ShortcutTile(
            icon: Icons.verified_outlined,
            title: 'Active Fleet',
            subtitle: '${summary.activeVehicles} active vehicles',
            color: p.success,
            bgColor: p.successBg,
            onTap: () => onNavigateToVehicles(status: VehicleStatus.active),
          );

    return StarkSurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionCardHeader(
            icon: Icons.bolt_rounded,
            title: 'Quick Filter Shortcuts',
            subtitle: 'Jump straight to operational views',
          ),
          const SizedBox(height: 16),
          if (twoColumnTiles)
            Column(
              children: [
                Row(
                  children: [
                    Expanded(child: tile1),
                    const SizedBox(width: 12),
                    Expanded(child: tile2),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(child: tile3),
                    const SizedBox(width: 12),
                    Expanded(child: tile4),
                  ],
                ),
              ],
            )
          else
            Column(
              children: [
                tile1,
                const SizedBox(height: 10),
                tile2,
                const SizedBox(height: 10),
                tile3,
                const SizedBox(height: 10),
                tile4,
              ],
            ),
        ],
      ),
    );
  }
}

class _ShortcutTile extends StatelessWidget {
  const _ShortcutTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.bgColor,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final Color bgColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.stark;
    return InteractiveSurface(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      borderRadius: StarkTokens.radiusNested,
      backgroundColor: p.surfaceNested,
      borderColor: p.borderSubtle,
      hoverBorderColor: color.withValues(alpha: 0.4),
      elevated: false,
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(icon, size: 17, color: color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: p.ink,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: p.subtleInk,
                    fontSize: 11.5,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded, size: 18, color: p.subtleInk),
        ],
      ),
    );
  }
}
