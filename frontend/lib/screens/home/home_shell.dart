import 'package:flutter/material.dart';

import '../../services/app_services.dart';
import '../../state/app_state.dart';
import '../../widgets/app_bottom_nav.dart';
import '../../widgets/paper_background.dart';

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
            body: PaperBackground(
              child: IndexedStack(
                index: selected,
                children: [
                  for (final (index, tab) in AppBottomNav.tabs.indexed)
                    _openedTabs.contains(index)
                        ? Center(child: Text(tab.label))
                        : const SizedBox.shrink(),
                ],
              ),
            ),
            bottomNavigationBar: AppBottomNav(
              index: selected,
              onSelected: widget.state.selectTab,
            ),
          ),
        );
      },
    );
  }
}
