import 'package:flutter/material.dart';
import 'package:vms_frontend/core/theme/app_theme.dart';

class StarkShellScaffold extends StatelessWidget {
  const StarkShellScaffold({
    super.key,
    required this.selectedTabIndex,
    required this.headerTitle,
    required this.body,
    required this.onTabSelected,
    this.onSignOut,
    this.backLabel,
    this.onBack,
  });

  final int selectedTabIndex;
  final String headerTitle;
  final Widget body;
  final ValueChanged<int> onTabSelected;
  final VoidCallback? onSignOut;
  final String? backLabel;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final isDesktop = MediaQuery.sizeOf(context).width >= 860;

    return Scaffold(
      backgroundColor: AppTheme.canvas,
      appBar: isDesktop
          ? null
          : AppBar(
              leading: onBack != null
                  ? IconButton(
                      tooltip: backLabel ?? 'Back',
                      onPressed: onBack,
                      icon: const Icon(Icons.arrow_back_rounded, size: 20),
                    )
                  : null,
              title: Text(
                headerTitle,
                style: AppTheme.displayStyle(
                  color: AppTheme.ink,
                  fontSize: 17.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              backgroundColor: Colors.white,
              surfaceTintColor: Colors.transparent,
              elevation: 0,
              bottom: const PreferredSize(
                preferredSize: Size.fromHeight(1),
                child: Divider(color: AppTheme.borderSubtle, height: 1),
              ),
              actions: [
                if (onSignOut != null)
                  IconButton(
                    tooltip: 'Sign out',
                    onPressed: onSignOut,
                    icon: const Icon(Icons.logout_rounded, size: 20),
                  ),
              ],
            ),
      drawer: isDesktop || onBack != null
          ? null
          : Drawer(
              backgroundColor: AppTheme.starkNavy,
              child: SafeArea(
                child: _SidebarContent(
                  selectedTabIndex: selectedTabIndex,
                  onTabSelected: (index) {
                    Navigator.pop(context);
                    onTabSelected(index);
                  },
                  onSignOut: onSignOut == null
                      ? null
                      : () {
                          Navigator.pop(context);
                          onSignOut!();
                        },
                  backLabel: backLabel,
                  onBack: onBack,
                ),
              ),
            ),
      body: Row(
        children: [
          if (isDesktop)
            Container(
              width: 232,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [AppTheme.starkNavy, AppTheme.starkNavyDark],
                ),
              ),
              child: Material(
                color: Colors.transparent,
                child: SafeArea(
                  child: _SidebarContent(
                    selectedTabIndex: selectedTabIndex,
                    onTabSelected: onTabSelected,
                    onSignOut: onSignOut,
                    backLabel: backLabel,
                    onBack: onBack,
                  ),
                ),
              ),
            ),
          Expanded(
            child: Column(
              children: [
                if (isDesktop)
                  _TopHeaderBar(
                    currentTabTitle: headerTitle,
                    onSignOut: onSignOut,
                  ),
                Expanded(child: body),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TopHeaderBar extends StatelessWidget {
  const _TopHeaderBar({required this.currentTabTitle, this.onSignOut});

  final String currentTabTitle;
  final VoidCallback? onSignOut;

  @override
  Widget build(BuildContext context) {
    final segments = <String>[
      'Stark Fleet',
      ...currentTabTitle
          .split('/')
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty),
    ];

    return Container(
      height: 60,
      padding: const EdgeInsets.symmetric(horizontal: 26),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: AppTheme.border)),
        boxShadow: [
          BoxShadow(
            color: Color(0x05091E42),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          const Icon(
            Icons.grid_view_rounded,
            size: 16,
            color: AppTheme.starkBlue,
          ),
          const SizedBox(width: 10),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            switchInCurve: Curves.easeOutCubic,
            child: Row(
              key: ValueKey(currentTabTitle),
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < segments.length; i++) ...[
                  if (i > 0)
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 6),
                      child: Icon(
                        Icons.chevron_right_rounded,
                        size: 16,
                        color: AppTheme.subtleInk,
                      ),
                    ),
                  Text(
                    segments[i],
                    style: i == segments.length - 1
                        ? AppTheme.displayStyle(
                            color: AppTheme.ink,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            letterSpacing: -0.1,
                          )
                        : const TextStyle(
                            color: AppTheme.subtleInk,
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                  ),
                ],
              ],
            ),
          ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5.5),
            decoration: BoxDecoration(
              color: AppTheme.starkBlueSoft,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: AppTheme.starkBlueLight),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 7,
                  height: 7,
                  decoration: const BoxDecoration(
                    color: AppTheme.statusConnectedText,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                const Text(
                  'Fleet Operations',
                  style: TextStyle(
                    color: AppTheme.starkBlueDark,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          if (onSignOut != null) ...[
            const SizedBox(width: 12),
            PopupMenuButton<String>(
              tooltip: 'Account',
              onSelected: (value) {
                if (value == 'logout') onSignOut!();
              },
              itemBuilder: (context) => [
                const PopupMenuItem(
                  value: 'logout',
                  child: Row(
                    children: [
                      Icon(
                        Icons.logout_rounded,
                        size: 18,
                        color: AppTheme.mutedInk,
                      ),
                      SizedBox(width: 8),
                      Text('Sign out'),
                    ],
                  ),
                ),
              ],
              child: Container(
                padding: const EdgeInsets.fromLTRB(4, 4, 8, 4),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceAlt,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: AppTheme.border),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircleAvatar(
                      radius: 14,
                      backgroundColor: AppTheme.starkBlueLight,
                      child: Icon(
                        Icons.person_rounded,
                        size: 16,
                        color: AppTheme.starkBlue,
                      ),
                    ),
                    SizedBox(width: 4),
                    Icon(
                      Icons.expand_more_rounded,
                      size: 16,
                      color: AppTheme.mutedInk,
                    ),
                  ],
                ),
              ),
            ),
          ] else ...[
            const SizedBox(width: 12),
            const CircleAvatar(
              radius: 17,
              backgroundColor: AppTheme.starkBlueLight,
              child: Icon(
                Icons.person_rounded,
                size: 18,
                color: AppTheme.starkBlue,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SidebarContent extends StatelessWidget {
  const _SidebarContent({
    required this.selectedTabIndex,
    required this.onTabSelected,
    this.onSignOut,
    this.backLabel,
    this.onBack,
  });

  final int selectedTabIndex;
  final ValueChanged<int> onTabSelected;
  final VoidCallback? onSignOut;
  final String? backLabel;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 22, 20, 18),
          child: InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: () => onTabSelected(0),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppTheme.starkNavy,
                      borderRadius: BorderRadius.circular(11),
                      border: Border.all(
                        color: AppTheme.starkBlueLight.withValues(alpha: 0.35),
                      ),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x400052CC),
                          blurRadius: 12,
                          offset: Offset(0, 4),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.asset(
                        'assets/images/stark_logo.jpg',
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) => Center(
                          child: Text(
                            'S',
                            style: AppTheme.displayStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'STARK',
                        style: AppTheme.displayStyle(
                          color: Colors.white,
                          fontSize: 16.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 2.0,
                          height: 1.1,
                        ),
                      ),
                      const SizedBox(height: 1),
                      const Text(
                        'VMS PORTAL',
                        style: TextStyle(
                          color: AppTheme.sidebarMuted,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.3,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Divider(
            color: Colors.white.withValues(alpha: 0.1),
            height: 1,
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(22, 18, 22, 10),
          child: Text(
            'WORKSPACE',
            style: TextStyle(
              color: AppTheme.sidebarMuted.withValues(alpha: 0.65),
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.4,
            ),
          ),
        ),
        _SidebarNavItem(
          icon: Icons.dashboard_outlined,
          activeIcon: Icons.dashboard_rounded,
          label: 'Dashboard',
          isSelected: selectedTabIndex == 0,
          onTap: () => onTabSelected(0),
        ),
        const SizedBox(height: 6),
        _SidebarNavItem(
          icon: Icons.directions_car_outlined,
          activeIcon: Icons.directions_car_rounded,
          label: 'Vehicles',
          isSelected: selectedTabIndex == 1,
          onTap: () => onTabSelected(1),
        ),
        const SizedBox(height: 6),
        _SidebarNavItem(
          icon: Icons.badge_outlined,
          activeIcon: Icons.badge_rounded,
          label: 'Drivers',
          isSelected: selectedTabIndex == 2,
          onTap: () => onTabSelected(2),
        ),
        const Spacer(),
        if (onBack != null || onSignOut != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 16),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
              ),
              child: Material(
                color: Colors.transparent,
                child: ListTile(
                  dense: true,
                  leading: Icon(
                    onBack != null
                        ? Icons.arrow_back_rounded
                        : Icons.logout_rounded,
                    color: AppTheme.sidebarMuted,
                    size: 19,
                  ),
                  title: Text(
                    onBack != null ? (backLabel ?? 'Back') : 'Sign out',
                    style: const TextStyle(
                      color: AppTheme.sidebarMuted,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  hoverColor: Colors.white.withValues(alpha: 0.08),
                  onTap: onBack ?? onSignOut,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _SidebarNavItem extends StatefulWidget {
  const _SidebarNavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  State<_SidebarNavItem> createState() => _SidebarNavItemState();
}

class _SidebarNavItemState extends State<_SidebarNavItem> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final bgColor = widget.isSelected
        ? AppTheme.starkBlue
        : _hovered
        ? Colors.white.withValues(alpha: 0.08)
        : Colors.transparent;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          decoration: BoxDecoration(
            color: widget.isSelected ? null : bgColor,
            gradient: widget.isSelected
                ? const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [AppTheme.starkBlue, AppTheme.starkBlueDark],
                  )
                : null,
            borderRadius: BorderRadius.circular(10),
            boxShadow: widget.isSelected
                ? const [
                    BoxShadow(
                      color: Color(0x400052CC),
                      blurRadius: 12,
                      offset: Offset(0, 4),
                    ),
                  ]
                : null,
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: widget.onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
              child: Row(
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutCubic,
                    width: 3,
                    height: widget.isSelected ? 18 : 0,
                    margin: const EdgeInsets.only(right: 10),
                    decoration: BoxDecoration(
                      color: AppTheme.starkBlueLight,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  Icon(
                    widget.isSelected ? widget.activeIcon : widget.icon,
                    color: widget.isSelected
                        ? Colors.white
                        : _hovered
                        ? Colors.white.withValues(alpha: 0.94)
                        : AppTheme.sidebarMuted,
                    size: 19,
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Text(
                      widget.label,
                      style: TextStyle(
                        color: widget.isSelected
                            ? Colors.white
                            : _hovered
                            ? Colors.white.withValues(alpha: 0.96)
                            : AppTheme.sidebarMuted,
                        fontSize: 13.5,
                        fontWeight: widget.isSelected
                            ? FontWeight.w600
                            : FontWeight.w500,
                        letterSpacing: 0.05,
                      ),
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
