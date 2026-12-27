import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

import 'home_dashboard.dart';
import 'wardrobe_screen.dart';
import 'outfit_screen.dart';
import 'calendar_screen.dart';
import 'profile_screen.dart';

class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  int _selectedIndex = 0;

  void _navigateToTab(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,

      body: IndexedStack(
        index: _selectedIndex,
        children: [
          HomeDashboard(
            onNavigateToWardrobe: () => _navigateToTab(1),
            onNavigateToStyle: () => _navigateToTab(2),
          ),

          const WardrobeScreen(),

          const OutfitScreen(),

          const CalendarScreen(),

          ProfileScreen(
            onNavigateToWardrobe: () => _navigateToTab(1),
            onNavigateToPlanner: () => _navigateToTab(3),
          ),
        ],
      ),

      // WARDROBEWISE BOTTOM NAVIGATION
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: AppTheme.primaryDark,
          border: const Border(
            top: BorderSide(color: AppTheme.gold, width: 1.2),
          ),
          boxShadow: [
            BoxShadow(
              color: AppTheme.primaryDark.withValues(alpha: 0.20),
              blurRadius: 12,
              offset: const Offset(0, -3),
            ),
          ],
        ),

        child: BottomNavigationBar(
          currentIndex: _selectedIndex,
          onTap: _navigateToTab,
          type: BottomNavigationBarType.fixed,
          backgroundColor: AppTheme.primaryDark,
          selectedItemColor: Colors.white,
          unselectedItemColor: const Color(0xFFD8D5C9),
          selectedFontSize: 11,
          unselectedFontSize: 10,
          elevation: 0,
          selectedLabelStyle: const TextStyle(fontWeight: FontWeight.bold),

          items: [
            BottomNavigationBarItem(
              icon: const Icon(Icons.home_outlined),
              activeIcon: _activeIcon(Icons.home),
              label: 'Home',
            ),

            BottomNavigationBarItem(
              icon: const Icon(Icons.checkroom_outlined),
              activeIcon: _activeIcon(Icons.checkroom),
              label: 'Wardrobe',
            ),

            BottomNavigationBarItem(
              icon: const Icon(Icons.auto_awesome_outlined),
              activeIcon: _activeIcon(Icons.auto_awesome),
              label: 'Style',
            ),

            BottomNavigationBarItem(
              icon: const Icon(Icons.calendar_month_outlined),
              activeIcon: _activeIcon(Icons.calendar_month),
              label: 'Planner',
            ),

            BottomNavigationBarItem(
              icon: const Icon(Icons.person_outline),
              activeIcon: _activeIcon(Icons.person),
              label: 'Profile',
            ),
          ],
        ),
      ),
    );
  }

  // SELECTED NAVIGATION ICON
  Widget _activeIcon(IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 6),
      decoration: BoxDecoration(
        color: AppTheme.burgundy,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Icon(icon, color: Colors.white, size: 23),
    );
  }
}
