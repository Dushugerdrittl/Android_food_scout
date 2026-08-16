import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/hive_boxes.dart';
import '../../services/cache/offline_cache_database.dart';

/// Root scaffold hosting the four tab branches via a StatefulNavigationShell.
///
/// Implemented as a StatelessWidget: the NavigationBar state lives in the
/// navigation shell provided by the router, so tab switching and branch
/// preservation (including per-tab scroll positions) are handled by
/// GoRouter's state restoration, not local widget state.
class ShellScreen extends StatelessWidget {
  const ShellScreen({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: navigationShell.currentIndex,
        onDestinationSelected: (index) {
          _persistTab(index);
          // Re-tapping the active tab resets it to its initial branch.
          navigationShell.goBranch(
            index,
            initialLocation: index == navigationShell.currentIndex,
          );
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.qr_code_scanner_rounded),
            label: 'Scan',
          ),
          NavigationDestination(
            icon: Icon(Icons.history_outlined),
            selectedIcon: Icon(Icons.history_rounded),
            label: 'History',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Profile',
          ),
        ],
      ),
    );
  }

  /// Persists the active bottom-navigation tab so the app reopens on the
  /// screen the user last viewed.
  void _persistTab(int index) {
    final db = OfflineCacheDatabase.instance;
    if (db.isInitialized) {
      db.settings.put(SettingsKeys.lastTabIndex, index);
    }
  }
}
