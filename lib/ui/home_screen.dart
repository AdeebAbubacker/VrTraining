import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../state/app_state.dart';
import 'screens/dashboard_screen.dart';
import 'screens/download_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/sync_screen.dart';
import 'widgets/license_bar.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _index = 0;
  bool _prevBlocked = true;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final width = MediaQuery.of(context).size.width;
    final isDesktop = width >= 600;

    final pages = [
      const DashboardScreen(),
      const DownloadScreen(),
      const SyncScreen(),
      const SettingsScreen(),
    ];

    final blocked = state.licenseState?.blocked == true;
    final showBlocker = blocked && _index != 3;
    if (_prevBlocked && !blocked && !state.licenseLoading) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() => _index = 0);
      });
    }
    _prevBlocked = blocked || state.licenseLoading;

    return SafeArea(
      child: Scaffold(
        body: Stack(
          children: [
            Column(
              children: [
                LicenseBar(text: state.licenseStatusLabel()),
                Expanded(
                  child: Row(
                    children: [
                      if (isDesktop)
                        NavigationRail(
                          selectedIndex: _index,
                          onDestinationSelected: (value) {
                            setState(() => _index = value);
                          },
                          labelType: NavigationRailLabelType.all,
                          destinations: const [
                            NavigationRailDestination(
                              icon: Icon(Icons.dashboard_outlined),
                              selectedIcon: Icon(Icons.dashboard),
                              label: Text('Home'),
                            ),
                            NavigationRailDestination(
                              icon: Icon(Icons.cloud_download_outlined),
                              selectedIcon: Icon(Icons.cloud_download),
                              label: Text('Download'),
                            ),
                            NavigationRailDestination(
                              icon: Icon(Icons.sync_outlined),
                              selectedIcon: Icon(Icons.sync),
                              label: Text('Sync'),
                            ),
                            NavigationRailDestination(
                              icon: Icon(Icons.settings_outlined),
                              selectedIcon: Icon(Icons.settings),
                              label: Text('Settings'),
                            ),
                          ],
                        ),
                      Expanded(child: pages[_index]),
                    ],
                  ),
                ),
              ],
            ),
            if (showBlocker)
              Container(
                color: Colors.black.withValues(alpha: 0.6),
                child: Center(
                  child: Card(
                    margin: const EdgeInsets.all(24),
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.lock_outline, size: 48),
                          const SizedBox(height: 12),
                          Text(
                            state.licenseState?.blockReason ??
                                'License check failed.',
                            style: Theme.of(context).textTheme.titleLarge,
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 12),
                          FilledButton(
                            onPressed: () async {
                              await state.refreshLicense();
                            },
                            child: const Text('Retry License Check'),
                          ),
                          const SizedBox(height: 8),
                          OutlinedButton(
                            onPressed: () {
                              setState(() => _index = 3);
                            },
                            child: const Text('Open Settings'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
        bottomNavigationBar: isDesktop
            ? null
            : BottomNavigationBar(
                selectedItemColor: Colors.black,
                unselectedItemColor: Colors.black54,
                type: BottomNavigationBarType.fixed,
                showSelectedLabels: true,
                showUnselectedLabels: true,
                currentIndex: _index,
                onTap: (value) => setState(() => _index = value),
                items: const [
                  BottomNavigationBarItem(
                    icon: Icon(Icons.dashboard_outlined, color: Colors.black),
                    activeIcon: Icon(Icons.dashboard, color: Colors.black),
                    label: 'Home',
                  ),
                  BottomNavigationBarItem(
                    icon: Icon(
                      Icons.cloud_download_outlined,
                      color: Colors.black,
                    ),
                    activeIcon: Icon(Icons.cloud_download, color: Colors.black),
                    label: 'Download',
                  ),
                  BottomNavigationBarItem(
                    icon: Icon(Icons.sync_outlined, color: Colors.black),
                    activeIcon: Icon(Icons.sync, color: Colors.black),
                    label: 'Sync',
                  ),
                  BottomNavigationBarItem(
                    icon: Icon(Icons.settings_outlined, color: Colors.black),
                    activeIcon: Icon(Icons.settings, color: Colors.black),
                    label: 'Settings',
                  ),
                ],
              ),
      ),
    );
  }
}
