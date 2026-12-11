import 'package:flutter/material.dart';

class NavItem {
  const NavItem(this.label, this.icon, this.activeIcon, this.path);

  final String label;
  final IconData icon;
  final IconData activeIcon;
  final String path;
}

/// Exactly four tabs.
const List<NavItem> navItems = [
  NavItem('Dashboard', Icons.home_outlined, Icons.home_rounded, '/dashboard'),
  NavItem('Jobs', Icons.assignment_outlined, Icons.assignment_rounded, '/jobs'),
  NavItem('Customers', Icons.people_outline_rounded, Icons.people_rounded, '/customers'),
  NavItem('Settings', Icons.settings_outlined, Icons.settings_rounded, '/settings'),
];

/// Which tab a location belongs to (sub-pages included).
int navIndexForLocation(String location) {
  for (var i = navItems.length - 1; i >= 0; i--) {
    if (location.startsWith(navItems[i].path)) return i;
  }
  return 0;
}
