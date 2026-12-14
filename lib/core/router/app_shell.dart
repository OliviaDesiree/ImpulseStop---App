import 'package:go_router/go_router.dart';
import 'package:impulse_stop/core/layout/breakpoints.dart';
import 'package:material_ui/material_ui.dart';

/// Top-level navigation chrome: a bottom bar on compact widths (phone-like,
/// ready for the mobile port) and a side rail on wider desktop/web windows.
class AppShell extends StatelessWidget {
  const AppShell({required this.navigationShell, super.key});

  final StatefulNavigationShell navigationShell;

  static const _destinations = [
    (icon: Icons.home_outlined, selected: Icons.home, label: 'Home'),
    (icon: Icons.history_outlined, selected: Icons.history, label: 'History'),
    (
      icon: Icons.settings_outlined,
      selected: Icons.settings,
      label: 'Settings',
    ),
  ];

  void _onSelect(int index) => navigationShell.goBranch(
    index,
    // Tapping the active tab again returns to its root.
    initialLocation: index == navigationShell.currentIndex,
  );

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final compact = width < Breakpoints.medium;
    final extended = width >= Breakpoints.expanded;

    // [navigationShell] keeps the same position in the tree at every width:
    // inside the Row's Expanded, with only the rail and the bottom bar
    // changing around it.
    //
    // It carries a GlobalKey, so moving it between two different parents
    // when the window crosses a breakpoint throws "Duplicate GlobalKey
    // detected in widget tree" and truncates the tree from that point down,
    // which breaks whatever is on screen — the reflection modal included.
    return Scaffold(
      body: Row(
        children: [
          if (!compact) ...[
            SafeArea(
              child: NavigationRail(
                extended: extended,
                labelType: extended
                    ? NavigationRailLabelType.none
                    : NavigationRailLabelType.all,
                selectedIndex: navigationShell.currentIndex,
                onDestinationSelected: _onSelect,
                destinations: [
                  for (final d in _destinations)
                    NavigationRailDestination(
                      icon: Icon(d.icon),
                      selectedIcon: Icon(d.selected),
                      label: Text(d.label),
                    ),
                ],
              ),
            ),
            const VerticalDivider(width: 1),
          ],
          Expanded(child: navigationShell),
        ],
      ),
      bottomNavigationBar: compact
          ? NavigationBar(
              selectedIndex: navigationShell.currentIndex,
              onDestinationSelected: _onSelect,
              destinations: [
                for (final d in _destinations)
                  NavigationDestination(
                    icon: Icon(d.icon),
                    selectedIcon: Icon(d.selected),
                    label: d.label,
                  ),
              ],
            )
          : null,
    );
  }
}
