import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../components/bottom_navigation.dart';

/// The frame around the four main tabs: the current tab's screen above the
/// shared bottom navigation.
///
/// [navigationShell] is provided by the router. It keeps every tab alive, so
/// a tab keeps its scroll position and form input while another is shown.
class MainNavigationScreen extends StatelessWidget {
  const MainNavigationScreen({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    final selectedIndex = navigationShell.currentIndex;
    // System back returns to the first tab before it leaves the app.
    return PopScope(
      canPop: selectedIndex == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          navigationShell.goBranch(0);
        }
      },
      child: Scaffold(
        body: navigationShell,
        bottomNavigationBar: BottomNavigation(
          selectedIndex: selectedIndex,
          onItemTap: (index) {
            // Tapping the current tab again returns to its first screen.
            navigationShell.goBranch(
              index,
              initialLocation: index == selectedIndex,
            );
          },
        ),
      ),
    );
  }
}
