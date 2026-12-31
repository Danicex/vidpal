import 'package:flutter/material.dart';

import '../../config/app_style.dart';
import '../camera/record_screen.dart';
import '../items/items_screen.dart';
import '../profile/profile_screen.dart';
import '../settings/settings_screen.dart';

/// Bottom navigation. To add a tab, add one line to [_tabs].
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell>
    with SingleTickerProviderStateMixin {
  static const _tabs = [
    (label: 'Home', icon: Icons.home_outlined, screen: ItemsScreen()),
    (label: 'Profile', icon: Icons.person_outline, screen: ProfileScreen()),
    (
      label: 'Settings',
      icon: Icons.settings_outlined,
      screen: SettingsScreen(),
    ),
  ];

  int _index = 0;
  late final _fade = AnimationController(
    vsync: this,
    duration: AppStyle.fast,
    value: 1,
  );

  late NavigatorState _navigator;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _navigator = Navigator.of(context);
  }

  @override
  void dispose() {
    // Signed out: close any screen still open on top of the app.
    final navigator = _navigator;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (navigator.mounted) navigator.popUntil((route) => route.isFirst);
    });
    _fade.dispose();
    super.dispose();
  }

  void _select(int index) {
    // "Record" opens full screen, so the camera only runs while you use it.
    if (index == _tabs.length) {
      _navigator.push(
        MaterialPageRoute<void>(builder: (_) => const RecordScreen()),
      );
      return;
    }
    if (index == _index) return;
    setState(() => _index = index);
    _fade.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // IndexedStack keeps each tab's state when you switch.
      body: FadeTransition(
        opacity: _fade,
        child: IndexedStack(
          index: _index,
          children: [for (final tab in _tabs) tab.screen],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: _select,
        destinations: [
          for (final tab in _tabs)
            NavigationDestination(icon: Icon(tab.icon), label: tab.label),
          const NavigationDestination(
            icon: Icon(Icons.videocam_outlined),
            label: 'Record',
          ),
        ],
      ),
    );
  }
}
