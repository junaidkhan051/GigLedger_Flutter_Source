import 'package:flutter/material.dart';
import '../core/theme/design_tokens.dart';
import '../widgets/common/app_widgets.dart';
import 'clients/client_list_screen.dart';
import 'dashboard/dashboard_screen.dart';
import 'invoices/invoices_screen.dart';
import 'profile/profile_screen.dart';
import 'projects/projects_screen.dart';
import 'reports/reports_screen.dart';
import 'settings/settings_screen.dart';
import 'time_tracking/time_tracking_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;

  static const _titles = [
    'Dashboard',
    'Clients',
    'Projects',
    'Time Tracker',
    'Invoices',
    'Reports',
    'Settings',
  ];

  void _switchTab(int index) {
    if (index >= 0 && index < _titles.length) {
      setState(() => _index = index);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      DashboardScreen(onSwitchTab: _switchTab),
      const ClientListScreen(),
      const ProjectsScreen(),
      const TimeTrackingScreen(),
      const InvoicesScreen(),
      const ReportsScreen(),
      const SettingsScreen(),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final isDesktop = constraints.maxWidth >= AppBreakpoints.tablet;

        final content = AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          switchInCurve: Curves.easeOut,
          child: Center(
            key: ValueKey(_index),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: AppSpacing.maxContentWidth,
              ),
              child: IndexedStack(index: _index, children: pages),
            ),
          ),
        );

        return Scaffold(
          body: SafeArea(
            child: isDesktop
                ? Row(
                    children: [
                      AppSidebar(
                        selectedIndex: _index,
                        onSelect: _switchTab,
                        onProfileTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const ProfileScreen()),
                        ),
                      ),
                      Expanded(
                        child: Column(
                          children: [
                            AppHeader(
                              title: _titles[_index],
                              isDesktop: true,
                              onSelectTab: _switchTab,
                              onOpenProfile: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const ProfileScreen(),
                                ),
                              ),
                              onOpenSettings: () => _switchTab(6),
                              onOpenReports: () => _switchTab(5),
                            ),
                            Expanded(child: content),
                          ],
                        ),
                      ),
                    ],
                  )
                : Column(
                    children: [
                      AppHeader(
                        title: _titles[_index],
                        isDesktop: false,
                        onSelectTab: _switchTab,
                        onOpenProfile: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const ProfileScreen(),
                          ),
                        ),
                        onOpenSettings: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const SettingsScreen(),
                          ),
                        ),
                        onOpenReports: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const ReportsScreen(),
                          ),
                        ),
                      ),
                      Expanded(child: content),
                    ],
                  ),
          ),
          bottomNavigationBar: isDesktop
              ? null
              : AppBottomNavigation(
                  selectedIndex: _index,
                  onSelect: _switchTab,
                ),
        );
      },
    );
  }
}
