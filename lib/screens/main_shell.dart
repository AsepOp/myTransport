import 'package:material_ui/material_ui.dart';

import '../widgets/app_drawer.dart';
import '../widgets/glass_nav_bar.dart';
import 'favorites_screen.dart';
import 'home_screen.dart';
import 'profile_screen.dart';
import 'route_list_screen.dart';

/// Persistent BottomNavigationBar + Drawer shell.
/// Home (tab 0) renders full-bleed map-first with floating controls; tabs 1–3
/// display a clean borderless AppBar.
class MainShell extends StatefulWidget {
  final int initialIndex;

  const MainShell({super.key, this.initialIndex = 0});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  late int _currentIndex;
  final ValueNotifier<int> _searchFocusTrigger = ValueNotifier<int>(0);

  static const _titles = [
    'myTransport',
    'Route Catalog',
    'Favorite Routes',
    'Profile & Settings',
  ];

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
  }

  @override
  void dispose() {
    _searchFocusTrigger.dispose();
    super.dispose();
  }

  void _switchTab(int index) {
    if (_currentIndex == index) return;
    setState(() => _currentIndex = index);
  }

  void _openRouteSearch() {
    setState(() => _currentIndex = 1);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _searchFocusTrigger.value++;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isMapHome = _currentIndex == 0;

    return Scaffold(
      key: _scaffoldKey,
      extendBody: true,
      appBar: isMapHome
          ? null
          : AppBar(
              title: Text(
                _titles[_currentIndex],
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
      drawer: AppDrawer(
        currentTabIndex: _currentIndex,
        onSelectTab: _switchTab,
      ),
      body: IndexedStack(
        index: _currentIndex,
        children: [
          HomeScreen(
            onNavigateTab: _switchTab,
            onOpenSearch: _openRouteSearch,
            onOpenDrawer: () => _scaffoldKey.currentState?.openDrawer(),
          ),
          RouteListScreen(searchFocusTrigger: _searchFocusTrigger),
          FavoritesScreen(onBrowseRoutes: () => _switchTab(1)),
          const ProfileScreen(),
        ],
      ),
      bottomNavigationBar: GlassNavBar(
        currentIndex: _currentIndex,
        onTap: _switchTab,
        items: const [
          GlassNavItem(
            icon: Icons.explore_outlined,
            label: 'Home',
          ),
          GlassNavItem(
            icon: Icons.directions_bus_outlined,
            label: 'Routes',
          ),
          GlassNavItem(
            icon: Icons.star_outline_rounded,
            label: 'Favorites',
          ),
          GlassNavItem(
            icon: Icons.person_outline_rounded,
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
