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
                style: const TextStyle(
                  color: AppTheme.ink,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              backgroundColor: Colors.white,
              surfaceTintColor: Colors.transparent,
              elevation: 0,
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
            SizedBox(
              width: 220,
              child: Material(
                color: AppTheme.starkNavy,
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
    return Container(
      height: 56,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: AppTheme.border)),
      ),
      child: Row(
        children: [
          Text(
            currentTabTitle,
            style: const TextStyle(
              color: AppTheme.ink,
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
          const Spacer(),
          if (onSignOut != null)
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
              child: const CircleAvatar(
                radius: 16,
                backgroundColor: AppTheme.starkBlueLight,
                child: Icon(
                  Icons.person_rounded,
                  size: 18,
                  color: AppTheme.starkBlue,
                ),
              ),
            )
          else
            const CircleAvatar(
              radius: 16,
              backgroundColor: AppTheme.starkBlueLight,
              child: Icon(
                Icons.person_rounded,
                size: 18,
                color: AppTheme.starkBlue,
              ),
            ),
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
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 28),
          child: InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: () => onTabSelected(0),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: AppTheme.starkNavy,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: AppTheme.starkBlueLight.withValues(alpha: 0.35),
                    ),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(7),
                    child: Image.asset(
                      'assets/images/stark_logo.jpg',
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) =>
                          const Center(
                            child: Text(
                              'S',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'STARK',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.5,
                        height: 1.1,
                      ),
                    ),
                    Text(
                      'VMS',
                      style: TextStyle(
                        color: AppTheme.sidebarMuted,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        _SidebarNavItem(
          icon: Icons.dashboard_outlined,
          label: 'Dashboard',
          isSelected: selectedTabIndex == 0,
          onTap: () => onTabSelected(0),
        ),
        const SizedBox(height: 6),
        _SidebarNavItem(
          icon: Icons.directions_car_outlined,
          label: 'Vehicles',
          isSelected: selectedTabIndex == 1,
          onTap: () => onTabSelected(1),
        ),
        const SizedBox(height: 6),
        _SidebarNavItem(
          icon: Icons.badge_outlined,
          label: 'Drivers',
          isSelected: selectedTabIndex == 2,
          onTap: () => onTabSelected(2),
        ),
        const Spacer(),
        if (onBack != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
            child: Material(
              color: Colors.transparent,
              child: ListTile(
                leading: const Icon(
                  Icons.arrow_back_rounded,
                  color: AppTheme.sidebarMuted,
                  size: 20,
                ),
                title: Text(
                  backLabel ?? 'Back',
                  style: const TextStyle(
                    color: AppTheme.sidebarMuted,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(6),
                ),
                onTap: onBack,
              ),
            ),
          )
        else if (onSignOut != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
            child: Material(
              color: Colors.transparent,
              child: ListTile(
                leading: const Icon(
                  Icons.logout_rounded,
                  color: AppTheme.sidebarMuted,
                  size: 20,
                ),
                title: const Text(
                  'Sign out',
                  style: TextStyle(
                    color: AppTheme.sidebarMuted,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(6),
                ),
                onTap: onSignOut,
              ),
            ),
          ),
      ],
    );
  }
}

class _SidebarNavItem extends StatelessWidget {
  const _SidebarNavItem({
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12),
      child: Material(
        color: isSelected ? AppTheme.starkBlue : Colors.transparent,
        borderRadius: BorderRadius.circular(6),
        child: ListTile(
          dense: true,
          leading: Icon(
            icon,
            color: isSelected ? Colors.white : AppTheme.sidebarMuted,
            size: 20,
          ),
          title: Text(
            label,
            style: TextStyle(
              color: isSelected ? Colors.white : AppTheme.sidebarMuted,
              fontSize: 13,
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
            ),
          ),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
          hoverColor: isSelected
              ? AppTheme.starkBlue
              : Colors.white.withValues(alpha: 0.08),
          onTap: onTap,
        ),
      ),
    );
  }
}
