import 'package:flutter/material.dart';

import '../../services/app_services.dart';
import '../../state/app_state.dart';
import '../../widgets/app_bottom_nav.dart';
import '../../widgets/app_message.dart';
import '../../widgets/format.dart';
import '../../widgets/paper_background.dart';
import '../bookings/bookings_screen.dart';
import '../chat/conversations_screen.dart';
import '../listings/listings_screen.dart';
import '../profile/profile_screen.dart';
import 'home_screen.dart';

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
  void initState() {
    super.initState();
    final bonus = widget.state.signupBonus;
    if (bonus == 0) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      showMessage(
        context,
        'Hoş geldin! ${creditText(bonus)} hesabına yüklendi.',
      );
    });
  }

  Widget _page(int index) => switch (index) {
    AppState.listingsTab => ListingsScreen(
      services: widget.services,
      state: widget.state,
    ),
    AppState.bookingsTab => BookingsScreen(
      services: widget.services,
      state: widget.state,
    ),
    AppState.chatTab => ConversationsScreen(
      services: widget.services,
      state: widget.state,
    ),
    4 => ProfileScreen(services: widget.services, state: widget.state),
    _ => HomeScreen(services: widget.services, state: widget.state),
  };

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
                  for (var index = 0; index < AppBottomNav.tabs.length; index++)
                    _openedTabs.contains(index)
                        ? _page(index)
                        : const SizedBox.shrink(),
                ],
              ),
            ),
            bottomNavigationBar: AppBottomNav(
              index: selected,
              onSelected: widget.state.selectTab,
              unreadMessages: widget.state.unreadMessages,
            ),
          ),
        );
      },
    );
  }
}
