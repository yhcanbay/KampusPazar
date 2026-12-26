import 'package:flutter/material.dart';

import '../../services/app_services.dart';
import '../../state/app_state.dart';

const _tabs = [
  (label: 'Defter', icon: Icons.menu_book_outlined),
  (label: 'İlanlar', icon: Icons.search),
  (label: 'Rezervasyon', icon: Icons.handshake_outlined),
  (label: 'Sohbet', icon: Icons.chat_bubble_outline),
  (label: 'Profil', icon: Icons.person_outline),
];

/// Beş sekmeli ana kabuk.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.services, required this.state});

  final AppServices services;
  final AppState state;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  /// En az bir kez seçilmiş sekmeler. Sekme ilk seçilişinde kurulur, sonra
  /// durumunu korur.
  final _openedTabs = <int>{};

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.state,
      builder: (context, _) {
        final selected = widget.state.selectedTab;
        _openedTabs.add(selected);
        return PopScope(
          canPop: selected == 0,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) widget.state.selectTab(0);
          },
          child: Scaffold(
            body: IndexedStack(
              index: selected,
              children: [
                for (final (index, tab) in _tabs.indexed)
                  _openedTabs.contains(index)
                      ? Center(child: Text(tab.label))
                      : const SizedBox.shrink(),
              ],
            ),
            bottomNavigationBar: NavigationBar(
              selectedIndex: selected,
              onDestinationSelected: widget.state.selectTab,
              destinations: [
                for (final tab in _tabs)
                  NavigationDestination(icon: Icon(tab.icon), label: tab.label),
              ],
            ),
          ),
        );
      },
    );
  }
}
