import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../diary/gear_screen.dart';
import '../diary/trips_screen.dart';
import '../diary/waterbodies_screen.dart';
import '../home/home_screen.dart';
import '../profile/profile_screen.dart';

/// Головний каркас із навігацією між вкладками.
/// Обрана вкладка — ефемерний стан (StatefulWidget + setState).
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _selectedIndex = 0;

  static const _pages = [
    HomeScreen(),
    TripsScreen(),
    WaterbodiesScreen(),
    GearScreen(),
    ProfileScreen(),
  ];

  static const _items = [
    (Icons.home_outlined, Icons.home, 'Home'),
    (Icons.directions_boat_outlined, Icons.directions_boat, 'Trips'),
    (Icons.water_outlined, Icons.water, 'Waters'),
    (Icons.backpack_outlined, Icons.backpack, 'Gear'),
    (Icons.person_outline, Icons.person, 'Profile'),
  ];

  void _select(int index) => setState(() => _selectedIndex = index);

  @override
  Widget build(BuildContext context) {
    final narrow = MediaQuery.sizeOf(context).width < 700;
    if (narrow) {
      return Scaffold(
        body: SafeArea(child: _pages[_selectedIndex]),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _selectedIndex,
          onDestinationSelected: _select,
          destinations: [
            for (final (icon, selected, label) in _items)
              NavigationDestination(
                  icon: Icon(icon), selectedIcon: Icon(selected), label: label),
          ],
        ),
      );
    }
    return Scaffold(
      body: Row(
        // Сторінки займають усю висоту, навіть якщо вміст коротший за екран.
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          NavigationRail(
            backgroundColor: Colors.white,
            selectedIndex: _selectedIndex,
            onDestinationSelected: _select,
            leading: Padding(
              padding: const EdgeInsets.symmetric(vertical: 24.0),
              child: Column(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppTheme.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.phishing, color: AppTheme.primary, size: 28),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Fishing\nDiary',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.primary,
                      height: 1.1,
                    ),
                  ),
                ],
              ),
            ),
            labelType: NavigationRailLabelType.all,
            selectedLabelTextStyle: const TextStyle(
              color: AppTheme.primary,
              fontWeight: FontWeight.w600,
            ),
            unselectedLabelTextStyle: const TextStyle(color: AppTheme.textMuted),
            selectedIconTheme: const IconThemeData(color: AppTheme.primary),
            unselectedIconTheme: const IconThemeData(color: AppTheme.textMuted),
            destinations: [
              for (final (icon, selected, label) in _items)
                NavigationRailDestination(
                  icon: Icon(icon),
                  selectedIcon: Icon(selected),
                  label: Text(label),
                ),
            ],
          ),
          const VerticalDivider(thickness: 1, width: 1, color: AppTheme.border),
          Expanded(child: _pages[_selectedIndex]),
        ],
      ),
    );
  }
}
