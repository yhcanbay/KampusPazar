import 'dart:async';

import 'package:flutter/material.dart';

import '../../services/app_services.dart';
import '../../services/block_service.dart';
import '../../state/app_state.dart';
import '../../widgets/empty_view.dart';
import '../../widgets/format.dart';
import '../../widgets/list_item.dart';
import '../../widgets/margin_row.dart';
import '../../widgets/page_scaffold.dart';
import '../../widgets/paged_list.dart';
import '../../widgets/reload_on_return.dart';
import '../../widgets/secondary_button.dart';
import '../profile/user_profile_screen.dart';
import 'block_actions.dart';

/// SCR-021: kullanıcının engellediği kişiler, en son engellenen üstte.
class BlockedUsersScreen extends StatefulWidget {
  const BlockedUsersScreen({
    super.key,
    required this.services,
    required this.state,
    this.now = DateTime.now,
  });

  final AppServices services;
  final AppState state;
  final Clock now;

  @override
  State<BlockedUsersScreen> createState() => _BlockedUsersScreenState();
}

class _BlockedUsersScreenState extends State<BlockedUsersScreen>
    with ReloadOnReturn {
  final _list = GlobalKey<PagedListState<BlockedUser>>();

  /// Engeli kaldırılmakta olan kişiler.
  final _unblocking = <String>{};

  @override
  Future<void> reload() async => _list.currentState?.reload();

  void _openProfile(BlockedUser user) => unawaited(
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => UserProfileScreen(
          services: widget.services,
          state: widget.state,
          userId: user.id,
        ),
      ),
    ),
  );

  Future<void> _unblock(BlockedUser user) async {
    setState(() => _unblocking.add(user.id));
    final unblocked = await unblockUser(
      context,
      widget.services.blocks,
      user.id,
    );
    if (!mounted) return;
    setState(() => _unblocking.remove(user.id));
    if (unblocked) _list.currentState?.remove(user.id);
  }

  @override
  Widget build(BuildContext context) {
    return PageScaffold.list(
      title: 'Engellenenler',
      body: PagedList<BlockedUser>(
        key: _list,
        load: widget.services.blocks.fetchBlocked,
        idOf: (user) => user.id,
        empty: const MarginRow.empty(
          child: EmptyView(icon: Icons.block, text: 'Engellediğin kimse yok.'),
        ),
        itemBuilder: (context, user, index) => MarginRow(
          date: user.blockedAt,
          now: widget.now,
          child: ListItem(
            title: user.fullName,
            lines: [user.departmentName],
            divider: index > 0,
            centersTrailing: true,
            onTap: () => _openProfile(user),
            trailing: SecondaryButton(
              label: 'Kaldır',
              onPressed: _unblocking.contains(user.id)
                  ? null
                  : () => unawaited(_unblock(user)),
            ),
          ),
        ),
      ),
    );
  }
}
