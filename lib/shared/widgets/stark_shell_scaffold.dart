import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:vms_frontend/core/theme/app_theme.dart';
import 'package:vms_frontend/core/theme/theme_controller.dart';
import 'package:vms_frontend/shared/widgets/motion_kit.dart';
import 'package:vms_frontend/shared/widgets/status_badge.dart';

/// Shared application shell providing a collapsible midnight-navy navigation
/// rail (`248px <-> 76px`), responsive `<1024px` drawer, sticky frosted glass
/// top header bar, clickable breadcrumbs, live status indicator, rotating
/// refresh control, and Light/Dark theme switcher.
class StarkShellScaffold extends StatefulWidget {
  const StarkShellScaffold({
    super.key,
    required this.selectedTabIndex,
    required this.headerTitle,
    required this.body,
    required this.onTabSelected,
    this.userEmail,
    this.onSignOut,
    this.onBack,
    this.backLabel,
    this.onRefresh,
    this.isRefreshing = false,
  });

  final int selectedTabIndex;
  final String headerTitle;
  final Widget body;
  final ValueChanged<int> onTabSelected;
  final String? userEmail;
  final VoidCallback? onSignOut;
  final VoidCallback? onBack;
  final String? backLabel;
  final Future<void> Function()? onRefresh;
  final bool isRefreshing;

  @override
  State<StarkShellScaffold> createState() => _StarkShellScaffoldState();
}

class _StarkShellScaffoldState extends State<StarkShellScaffold> {
  /// Remembers desktop sidebar collapse state across route pushes/pops.
  static final ValueNotifier<bool> _collapsedNotifier = ValueNotifier(false);
  bool _localRefreshing = false;

  Future<void> _handleRefresh() async {
    final cb = widget.onRefresh;
    if (cb == null || _localRefreshing || widget.isRefreshing) return;
    setState(() => _localRefreshing = true);
    try {
      await cb();
    } finally {
      if (mounted) setState(() => _localRefreshing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.stark;
    final screenWidth = MediaQuery.sizeOf(context).width;
    final isDesktop = screenWidth >= StarkTokens.drawerBreakpoint;
    final showOperationalPill = screenWidth >= 680;
    final showUserEmail = screenWidth >= 560;
    final showThemeToggle = screenWidth >= 360;

    return Scaffold(
      backgroundColor: p.canvas,
      drawer: isDesktop
          ? null
          : Drawer(
              width: StarkTokens.sidebarExpandedWidth,
              backgroundColor: p.sidebarBg,
              surfaceTintColor: Colors.transparent,
              shape: const RoundedRectangleBorder(),
              child: SafeArea(
                child: _StarkSidebar(
                  selectedTabIndex: widget.selectedTabIndex,
                  isCollapsed: false,
                  showCollapseButton: false,
                  onToggleCollapsed: () {},
                  onTabSelected: (index) {
                    Navigator.of(context).pop();
                    widget.onTabSelected(index);
                  },
                ),
              ),
            ),
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (isDesktop)
            ValueListenableBuilder<bool>(
              valueListenable: _collapsedNotifier,
              builder: (context, isCollapsed, _) {
                return _StarkSidebar(
                  selectedTabIndex: widget.selectedTabIndex,
                  isCollapsed: isCollapsed,
                  showCollapseButton: true,
                  onToggleCollapsed: () =>
                      _collapsedNotifier.value = !isCollapsed,
                  onTabSelected: widget.onTabSelected,
                );
              },
            ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _GlassTopHeaderBar(
                  isDesktop: isDesktop,
                  headerTitle: widget.headerTitle,
                  onBack: widget.onBack,
                  backLabel: widget.backLabel,
                  onNavigateRoot: widget.onBack ?? () => widget.onTabSelected(0),
                  showOperationalPill: showOperationalPill,
                  showUserEmail: showUserEmail,
                  showThemeToggle: showThemeToggle,
                  userEmail: widget.userEmail,
                  onSignOut: widget.onSignOut,
                  onRefresh: widget.onRefresh != null ? _handleRefresh : null,
                  isRefreshing: widget.isRefreshing || _localRefreshing,
                ),
                Expanded(child: widget.body),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StarkSidebar extends StatelessWidget {
  const _StarkSidebar({
    required this.selectedTabIndex,
    required this.isCollapsed,
    required this.showCollapseButton,
    required this.onToggleCollapsed,
    required this.onTabSelected,
  });

  final int selectedTabIndex;
  final bool isCollapsed;
  final bool showCollapseButton;
  final VoidCallback onToggleCollapsed;
  final ValueChanged<int> onTabSelected;

  @override
  Widget build(BuildContext context) {
    final p = context.stark;
    final reduceMotion = MotionConfig.animationsDisabled(context);
    final width = isCollapsed
        ? StarkTokens.sidebarCollapsedWidth
        : StarkTokens.sidebarExpandedWidth;

    return AnimatedContainer(
      duration: reduceMotion ? Duration.zero : StarkTokens.standardDuration,
      curve: StarkTokens.easeInOut,
      width: width,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: p.sidebarBg,
        border: Border(right: BorderSide(color: p.sidebarBorder)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x28020612),
            blurRadius: 20,
            offset: Offset(2, 0),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Brand Lockup
          InkWell(
            onTap: () => onTabSelected(0),
            child: Container(
              height: StarkTokens.topHeaderHeight,
              padding: EdgeInsets.symmetric(horizontal: isCollapsed ? 0 : 18),
              decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: p.sidebarBorder)),
              ),
              child: Row(
                mainAxisAlignment: isCollapsed
                    ? MainAxisAlignment.center
                    : MainAxisAlignment.start,
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: p.brandNavyLight,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: p.primary.withValues(alpha: 0.45),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: p.primary.withValues(alpha: 0.28),
                          blurRadius: 12,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Image.asset(
                      'assets/images/stark_logo.jpg',
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => const Icon(
                        Icons.directions_car_filled_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                  ),
                  if (!isCollapsed) ...[
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'STARK',
                            maxLines: 1,
                            overflow: TextOverflow.clip,
                            style: StarkTokens.displayStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.8,
                              height: 1.05,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'FLEET OPS',
                            maxLines: 1,
                            overflow: TextOverflow.clip,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.56),
                              fontSize: 9.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.2,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),

          // Section Label
          if (!isCollapsed)
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 22, 18, 8),
              child: Text(
                'WORKSPACE',
                style: StarkTokens.sectionEyebrowStyle(
                  Colors.white.withValues(alpha: 0.42),
                ),
              ),
            )
          else
            const SizedBox(height: 18),

          // Nav Items
          Padding(
            padding: EdgeInsets.symmetric(horizontal: isCollapsed ? 12 : 12),
            child: Column(
              children: [
                _SidebarNavItem(
                  icon: Icons.dashboard_rounded,
                  label: 'Overview',
                  isSelected: selectedTabIndex == 0,
                  isCollapsed: isCollapsed,
                  onTap: () => onTabSelected(0),
                ),
                const SizedBox(height: 4),
                _SidebarNavItem(
                  icon: Icons.directions_car_filled_rounded,
                  label: 'Vehicles',
                  isSelected: selectedTabIndex == 1,
                  isCollapsed: isCollapsed,
                  onTap: () => onTabSelected(1),
                ),
                const SizedBox(height: 4),
                _SidebarNavItem(
                  icon: Icons.badge_rounded,
                  label: 'Drivers',
                  isSelected: selectedTabIndex == 2,
                  isCollapsed: isCollapsed,
                  onTap: () => onTabSelected(2),
                ),
              ],
            ),
          ),

          const Spacer(),

          // Collapse Rail Footer
          if (showCollapseButton)
            Padding(
              padding: EdgeInsets.fromLTRB(
                isCollapsed ? 12 : 12,
                8,
                isCollapsed ? 12 : 12,
                14,
              ),
              child: _SidebarCollapseButton(
                isCollapsed: isCollapsed,
                onTap: onToggleCollapsed,
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: Text(
                'Stark Group Fleet',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.42),
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _SidebarNavItem extends StatefulWidget {
  const _SidebarNavItem({
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.isCollapsed,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool isSelected;
  final bool isCollapsed;
  final VoidCallback onTap;

  @override
  State<_SidebarNavItem> createState() => _SidebarNavItemState();
}

class _SidebarNavItemState extends State<_SidebarNavItem> {
  final ValueNotifier<bool> _hovered = ValueNotifier(false);

  @override
  void dispose() {
    _hovered.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.stark;
    final reduceMotion = MotionConfig.animationsDisabled(context);

    final item = MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => _hovered.value = true,
      onExit: (_) => _hovered.value = false,
      child: ValueListenableBuilder<bool>(
        valueListenable: _hovered,
        builder: (context, hovered, _) {
          final bg = widget.isSelected
              ? p.primary.withValues(alpha: 0.18)
              : hovered
              ? Colors.white.withValues(alpha: 0.06)
              : Colors.transparent;
          final border = widget.isSelected
              ? p.primary.withValues(alpha: 0.35)
              : Colors.transparent;
          final fg = widget.isSelected
              ? Colors.white
              : hovered
              ? Colors.white.withValues(alpha: 0.92)
              : Colors.white.withValues(alpha: 0.68);

          return AnimatedContainer(
            duration: reduceMotion ? Duration.zero : StarkTokens.microDuration,
            curve: StarkTokens.easeOut,
            height: 44,
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: border),
            ),
            child: Material(
              type: MaterialType.transparency,
              borderRadius: BorderRadius.circular(10),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: widget.onTap,
                borderRadius: BorderRadius.circular(10),
                child: Row(
                  mainAxisAlignment: widget.isCollapsed
                      ? MainAxisAlignment.center
                      : MainAxisAlignment.start,
                  children: [
                    if (!widget.isCollapsed)
                      AnimatedContainer(
                        duration: reduceMotion
                            ? Duration.zero
                            : StarkTokens.microDuration,
                        width: 3,
                        height: widget.isSelected ? 20 : 0,
                        margin: const EdgeInsets.only(right: 11),
                        decoration: BoxDecoration(
                          color: p.primaryHover,
                          borderRadius: const BorderRadius.horizontal(
                            right: Radius.circular(3),
                          ),
                        ),
                      ),
                    Icon(
                      widget.icon,
                      size: 19,
                      color: widget.isSelected ? p.primaryHover : fg,
                    ),
                    if (!widget.isCollapsed) ...[
                      const SizedBox(width: 11),
                      Expanded(
                        child: Text(
                          widget.label,
                          maxLines: 1,
                          overflow: TextOverflow.clip,
                          style: TextStyle(
                            color: fg,
                            fontSize: 13.5,
                            fontWeight: widget.isSelected
                                ? FontWeight.w600
                                : FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );

    if (!widget.isCollapsed) return item;
    return Tooltip(message: widget.label, waitDuration: const Duration(milliseconds: 250), child: item);
  }
}

class _SidebarCollapseButton extends StatefulWidget {
  const _SidebarCollapseButton({
    required this.isCollapsed,
    required this.onTap,
  });

  final bool isCollapsed;
  final VoidCallback onTap;

  @override
  State<_SidebarCollapseButton> createState() => _SidebarCollapseButtonState();
}

class _SidebarCollapseButtonState extends State<_SidebarCollapseButton> {
  final ValueNotifier<bool> _hovered = ValueNotifier(false);

  @override
  void dispose() {
    _hovered.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.stark;
    final btn = MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => _hovered.value = true,
      onExit: (_) => _hovered.value = false,
      child: ValueListenableBuilder<bool>(
        valueListenable: _hovered,
        builder: (context, hovered, _) {
          return Material(
            color: hovered
                ? Colors.white.withValues(alpha: 0.08)
                : p.sidebarSurface.withValues(alpha: 0.65),
            borderRadius: BorderRadius.circular(10),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: widget.onTap,
              child: Container(
                height: 38,
                padding: EdgeInsets.symmetric(
                  horizontal: widget.isCollapsed ? 0 : 12,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: p.sidebarBorder),
                ),
                child: Row(
                  mainAxisAlignment: widget.isCollapsed
                      ? MainAxisAlignment.center
                      : MainAxisAlignment.start,
                  children: [
                    Icon(
                      widget.isCollapsed
                          ? Icons.keyboard_double_arrow_right_rounded
                          : Icons.keyboard_double_arrow_left_rounded,
                      size: 17,
                      color: Colors.white.withValues(alpha: 0.72),
                    ),
                    if (!widget.isCollapsed) ...[
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Collapse sidebar',
                          maxLines: 1,
                          overflow: TextOverflow.clip,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.72),
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );

    if (!widget.isCollapsed) return btn;
    return Tooltip(message: 'Expand sidebar', child: btn);
  }
}

class _GlassTopHeaderBar extends StatelessWidget {
  const _GlassTopHeaderBar({
    required this.isDesktop,
    required this.headerTitle,
    required this.onBack,
    required this.backLabel,
    required this.onNavigateRoot,
    required this.showOperationalPill,
    required this.showUserEmail,
    required this.showThemeToggle,
    required this.userEmail,
    required this.onSignOut,
    required this.onRefresh,
    required this.isRefreshing,
  });

  final bool isDesktop;
  final String headerTitle;
  final VoidCallback? onBack;
  final String? backLabel;
  final VoidCallback? onNavigateRoot;
  final bool showOperationalPill;
  final bool showUserEmail;
  final bool showThemeToggle;
  final String? userEmail;
  final VoidCallback? onSignOut;
  final Future<void> Function()? onRefresh;
  final bool isRefreshing;

  @override
  Widget build(BuildContext context) {
    final p = context.stark;
    final themeController = ThemeScope.maybeOf(context);
    final segments = headerTitle
        .split(' / ')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();

    return RepaintBoundary(
      child: ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
          child: Container(
            height: StarkTokens.topHeaderHeight,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: p.glassHeader,
              border: Border(bottom: BorderSide(color: p.border)),
            ),
            child: Row(
              children: [
                if (!isDesktop) ...[
                  Builder(
                    builder: (scaffoldContext) => IconButton(
                      tooltip: 'Open navigation menu',
                      icon: Icon(Icons.menu_rounded, color: p.ink),
                      onPressed: () =>
                          Scaffold.of(scaffoldContext).openDrawer(),
                    ),
                  ),
                  const SizedBox(width: 4),
                ],
                if (onBack != null) ...[
                  TextButton.icon(
                    onPressed: onBack,
                    icon: const Icon(Icons.arrow_back_rounded, size: 16),
                    label: Text(backLabel ?? 'Back'),
                    style: TextButton.styleFrom(
                      foregroundColor: p.ink,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                    ),
                  ),
                  Container(
                    width: 1,
                    height: 18,
                    margin: const EdgeInsets.symmetric(horizontal: 8),
                    color: p.border,
                  ),
                ],
                Expanded(
                  child: _BreadcrumbTrail(
                    segments: segments,
                    onRootTap: segments.length > 1 ? onNavigateRoot : null,
                  ),
                ),
                if (showOperationalPill) ...[
                  StatusPill(
                    label: 'Operational',
                    backgroundColor: p.successBg,
                    textColor: p.success,
                    borderColor: p.successBorder,
                    showDot: true,
                    pulse: true,
                  ),
                  const SizedBox(width: 10),
                ],
                if (onRefresh != null) ...[
                  _RefreshingIconButton(
                    isRefreshing: isRefreshing,
                    onPressed: onRefresh!,
                  ),
                  const SizedBox(width: 6),
                ],
                if (showThemeToggle && themeController != null) ...[
                  _ThemeSwitchButton(controller: themeController),
                  const SizedBox(width: 8),
                ],
                if (onSignOut != null)
                  _ProfileMenuButton(
                    userEmail: userEmail ?? 'Fleet Operator',
                    showEmail: showUserEmail,
                    themeController: themeController,
                    onSignOut: onSignOut!,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BreadcrumbTrail extends StatelessWidget {
  const _BreadcrumbTrail({required this.segments, this.onRootTap});

  final List<String> segments;
  final VoidCallback? onRootTap;

  @override
  Widget build(BuildContext context) {
    final p = context.stark;
    if (segments.isEmpty) return const SizedBox.shrink();

    if (segments.length == 1) {
      return Text(
        segments.first,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: StarkTokens.displayStyle(
          color: p.ink,
          fontSize: 15,
          fontWeight: FontWeight.w700,
        ),
      );
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < segments.length; i++) ...[
            if (i > 0)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Icon(
                  Icons.chevron_right_rounded,
                  size: 16,
                  color: p.subtleInk,
                ),
              ),
            if (i == 0 && onRootTap != null)
              InkWell(
                onTap: onRootTap,
                borderRadius: BorderRadius.circular(6),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 4,
                  ),
                  child: Text(
                    segments[i],
                    style: TextStyle(
                      color: p.mutedInk,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              )
            else
              Text(
                segments[i],
                style: StarkTokens.displayStyle(
                  color: i == segments.length - 1 ? p.ink : p.mutedInk,
                  fontSize: i == segments.length - 1 ? 14.5 : 13.5,
                  fontWeight: i == segments.length - 1
                      ? FontWeight.w700
                      : FontWeight.w600,
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _RefreshingIconButton extends StatefulWidget {
  const _RefreshingIconButton({
    required this.isRefreshing,
    required this.onPressed,
  });

  final bool isRefreshing;
  final Future<void> Function() onPressed;

  @override
  State<_RefreshingIconButton> createState() => _RefreshingIconButtonState();
}

class _RefreshingIconButtonState extends State<_RefreshingIconButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _spinController;

  @override
  void initState() {
    super.initState();
    _spinController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    if (widget.isRefreshing && MotionConfig.shouldAnimateContinuously) {
      _spinController.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant _RefreshingIconButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isRefreshing &&
        !oldWidget.isRefreshing &&
        MotionConfig.shouldAnimateContinuously &&
        !MotionConfig.animationsDisabled(context)) {
      _spinController.repeat();
    } else if (!widget.isRefreshing && _spinController.isAnimating) {
      _spinController.stop();
      _spinController.value = 0;
    }
  }

  @override
  void dispose() {
    _spinController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.stark;
    return IconButton(
      tooltip: 'Refresh view',
      onPressed: widget.isRefreshing ? null : () => unawaited(widget.onPressed()),
      style: IconButton.styleFrom(
        backgroundColor: p.surfaceNested,
        side: BorderSide(color: p.border),
        foregroundColor: p.mutedInk,
        fixedSize: const Size(36, 36),
      ),
      icon: RotationTransition(
        turns: _spinController,
        child: Icon(Icons.refresh_rounded, size: 17, color: p.ink),
      ),
    );
  }
}

class _ThemeSwitchButton extends StatelessWidget {
  const _ThemeSwitchButton({required this.controller});

  final ThemeController controller;

  @override
  Widget build(BuildContext context) {
    final p = context.stark;
    final isDark = context.isDarkMode;

    return IconButton(
      tooltip: isDark ? 'Switch to Light Mode' : 'Switch to Dark Mode',
      onPressed: controller.toggle,
      style: IconButton.styleFrom(
        backgroundColor: p.surfaceNested,
        side: BorderSide(color: p.border),
        fixedSize: const Size(36, 36),
      ),
      icon: AnimatedSwitcher(
        duration: StarkTokens.microDuration,
        transitionBuilder: (child, anim) => ScaleTransition(
          scale: anim,
          child: FadeTransition(opacity: anim, child: child),
        ),
        child: Icon(
          isDark ? Icons.light_mode_rounded : Icons.dark_mode_outlined,
          key: ValueKey(isDark),
          size: 17,
          color: isDark ? p.warning : p.ink,
        ),
      ),
    );
  }
}

class _ProfileMenuButton extends StatelessWidget {
  const _ProfileMenuButton({
    required this.userEmail,
    required this.showEmail,
    required this.themeController,
    required this.onSignOut,
  });

  final String userEmail;
  final bool showEmail;
  final ThemeController? themeController;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) {
    final p = context.stark;
    final initial = userEmail.trim().isNotEmpty
        ? userEmail.trim()[0].toUpperCase()
        : 'S';

    return PopupMenuButton<String>(
      tooltip: 'Account menu',
      offset: const Offset(0, 44),
      onSelected: (value) {
        if (value == 'theme') {
          themeController?.toggle();
        } else if (value == 'signout') {
          onSignOut();
        }
      },
      itemBuilder: (context) => [
        PopupMenuItem<String>(
          enabled: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Signed in as',
                style: TextStyle(
                  color: p.subtleInk,
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                userEmail,
                style: TextStyle(
                  color: p.ink,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        const PopupMenuDivider(),
        if (themeController != null)
          PopupMenuItem<String>(
            value: 'theme',
            child: Row(
              children: [
                Icon(
                  context.isDarkMode
                      ? Icons.light_mode_rounded
                      : Icons.dark_mode_outlined,
                  size: 17,
                  color: p.ink,
                ),
                const SizedBox(width: 10),
                Text(
                  context.isDarkMode ? 'Light Theme' : 'Dark OLED Theme',
                  style: TextStyle(color: p.ink, fontSize: 13),
                ),
              ],
            ),
          ),
        PopupMenuItem<String>(
          value: 'signout',
          child: Row(
            children: [
              Icon(Icons.logout_rounded, size: 17, color: p.danger),
              const SizedBox(width: 10),
              Text(
                'Sign Out',
                style: TextStyle(
                  color: p.danger,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
      child: Container(
        height: 36,
        padding: EdgeInsets.symmetric(horizontal: showEmail ? 10 : 6),
        decoration: BoxDecoration(
          color: p.surfaceNested,
          borderRadius: BorderRadius.circular(StarkTokens.radiusPill),
          border: Border.all(color: p.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                color: p.primary,
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Text(
                  initial,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            if (showEmail) ...[
              const SizedBox(width: 8),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 165),
                child: Text(
                  userEmail,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: p.ink,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
            const SizedBox(width: 4),
            Icon(Icons.keyboard_arrow_down_rounded, size: 16, color: p.mutedInk),
          ],
        ),
      ),
    );
  }
}
