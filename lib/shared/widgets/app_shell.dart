import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class AppShell extends StatelessWidget {
  const AppShell({required this.child, super.key});
  final Widget child;
  static const _items = [
    (Icons.home_outlined, Icons.home_rounded, 'Home', '/home'),
    (
      Icons.menu_book_outlined,
      Icons.menu_book_rounded,
      'Subjects',
      '/subjects'
    ),
    (
      Icons.restart_alt_outlined,
      Icons.restart_alt_rounded,
      'Revision',
      '/revision'
    ),
    (
      Icons.bar_chart_outlined,
      Icons.bar_chart_rounded,
      'Analytics',
      '/analytics'
    ),
    (Icons.person_outline_rounded, Icons.person_rounded, 'Profile', '/profile'),
  ];
  @override
  Widget build(BuildContext context) {
    final location = GoRouterState.of(context).uri.path;
    final selected = _items.indexWhere((item) => location.startsWith(item.$4));
    final index = selected < 0 ? 0 : selected;
    return LayoutBuilder(builder: (context, constraints) {
      if (constraints.maxWidth >= 720) {
        return Scaffold(
            body: Row(children: [
          NavigationRail(
              selectedIndex: index,
              onDestinationSelected: (value) => context.go(_items[value].$4),
              labelType: NavigationRailLabelType.all,
              destinations: [
                for (final item in _items)
                  NavigationRailDestination(
                      icon: Icon(item.$1),
                      selectedIcon: Icon(item.$2),
                      label: Text(item.$3))
              ]),
          const VerticalDivider(width: 1),
          Expanded(
              child: SafeArea(
                  child: Center(
                      child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 1100),
                          child: child))))
        ]));
      }
      return Scaffold(
          body: SafeArea(child: child),
          bottomNavigationBar: NavigationBar(
              selectedIndex: index,
              onDestinationSelected: (value) => context.go(_items[value].$4),
              destinations: [
                for (final item in _items)
                  NavigationDestination(
                      icon: Icon(item.$1),
                      selectedIcon: Icon(item.$2),
                      label: item.$3)
              ]));
    });
  }
}
