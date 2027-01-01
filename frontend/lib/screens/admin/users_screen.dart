import 'package:flutter/material.dart';

import '../../models/managed_user.dart';
import '../../services/admin_service.dart';
import '../../services/app_services.dart';
import '../../services/photo_service.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_sizes.dart';
import '../../theme/app_text.dart';
import '../../widgets/app_input.dart';
import '../../widgets/app_segment.dart';
import '../../widgets/app_select.dart';
import '../../widgets/class_year.dart';
import '../../widgets/empty_view.dart';
import '../../widgets/page_scaffold.dart';
import '../../widgets/paged_list.dart';
import '../../widgets/text_validation.dart';
import '../../widgets/user_avatar.dart';
import 'user_sheet.dart';

/// Listelenen hesaplar. Adları sunucuya olduğu gibi gider.
enum _Filter { all, moderators, suspended }

/// SCR-027: kullanıcılar. Admin herkesi, moderatör yalnız öğrencileri görür.
class UsersScreen extends StatefulWidget {
  const UsersScreen({super.key, required this.services, required this.state});

  final AppServices services;
  final AppState state;

  @override
  State<UsersScreen> createState() => _UsersScreenState();
}

class _UsersScreenState extends State<UsersScreen> {
  static const _edge = EdgeInsets.symmetric(horizontal: AppSpace.lg);

  final _search = TextEditingController();

  /// Uygulanmış arama; alanda yazıp aranmayan metin sayılmaz.
  String _query = '';
  String? _searchError;
  _Filter _filter = _Filter.all;

  /// Arama ya da süzgeç değişince yenilenir; liste baştan yüklenir.
  var _list = GlobalKey<PagedListState<ManagedUser>>();

  late final bool _isAdmin = widget.state.isAdmin;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _submit(String text) {
    final query = trimAsciiSpace(text);
    final isShort = codePointLength(query) == 1;
    setState(() => _searchError = isShort ? 'En az 2 harf yaz.' : null);
    if (!isShort) _reset(() => _query = query);
  }

  /// Sorguyu değiştirir ve listeyi baştan yükler.
  void _reset(VoidCallback change) => setState(() {
    change();
    _list = GlobalKey();
  });

  void _open(ManagedUser user) {
    // Hızlı ikinci dokunuş ikinci pencere açmasın.
    if (!ModalRoute.of(context)!.isCurrent) return;
    // Pencere kapanınca klavye yeniden açılmasın.
    FocusManager.instance.primaryFocus?.unfocus();
    showUserSheet(
      context,
      services: widget.services,
      state: widget.state,
      user: user,
      onChanged: () => _list.currentState?.reload(),
    );
  }

  String get _emptyText => switch (_filter) {
    _Filter.moderators when _query.isEmpty => 'Henüz moderatör yok.',
    _Filter.suspended when _query.isEmpty => 'Askıda kullanıcı yok.',
    _ => 'Bu aramaya uyan kullanıcı yok.',
  };

  @override
  Widget build(BuildContext context) {
    return PageScaffold.list(
      title: 'Kullanıcılar',
      body: Column(
        children: [
          _searchSection(),
          Expanded(
            child: PagedList<ManagedUser>(
              key: _list,
              load: (offset) => widget.services.admin.searchUsers(
                _query,
                _filter.name,
                offset ~/ AdminService.pageSize,
              ),
              idOf: (user) => user.id,
              empty: Padding(
                padding: _edge,
                child: EmptyView(
                  icon: Icons.person_search_outlined,
                  text: _emptyText,
                ),
              ),
              itemBuilder: (context, user, index) => Padding(
                padding: _edge,
                child: _UserRow(
                  user: user,
                  photos: widget.services.photos,
                  divider: index > 0,
                  onTap: () => _open(user),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Arama alanı ve süzgeç; liste kayarken yerinde kalır.
  Widget _searchSection() {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(
          bottom: BorderSide(color: AppColors.navBorder, width: AppSize.line),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpace.lg,
          vertical: AppSpace.md,
        ),
        child: Column(
          spacing: 10,
          children: [
            AppInput(
              controller: _search,
              hint: _isAdmin ? 'Ad soyad ya da e-posta' : 'Ad soyad',
              error: _searchError,
              textInputAction: TextInputAction.search,
              onSubmitted: _submit,
            ),
            AppSegment<_Filter>(
              options: [
                const SelectOption(value: _Filter.all, label: 'Hepsi'),
                if (_isAdmin)
                  const SelectOption(
                    value: _Filter.moderators,
                    label: 'Moderatörler',
                  ),
                const SelectOption(
                  value: _Filter.suspended,
                  label: 'Askıdakiler',
                ),
              ],
              value: _filter,
              onChanged: (filter) => _reset(() => _filter = filter),
            ),
          ],
        ),
      ),
    );
  }
}

class _UserRow extends StatelessWidget {
  const _UserRow({
    required this.user,
    required this.photos,
    required this.divider,
    required this.onTap,
  });

  static const double _verticalPadding = 11;

  final ManagedUser user;
  final PhotoService photos;

  /// Önceki satırla arasındaki çizgi.
  final bool divider;
  final VoidCallback onTap;

  /// Askı, rolden önce gelir; öğrencide bir şey yazmaz.
  String? get _status {
    if (user.suspended) return 'Askıda';
    return user.isAdmin || user.isModerator ? user.roleName : null;
  }

  @override
  Widget build(BuildContext context) {
    final secondary = AppText.secondary.copyWith(
      color: AppColors.textSecondary,
    );
    final status = _status;
    return Semantics(
      button: true,
      child: Material(
        type: MaterialType.transparency,
        shape: divider
            ? const Border(
                top: BorderSide(color: AppColors.divider, width: AppSize.line),
              )
            : null,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: _verticalPadding),
            child: Row(
              spacing: AppSpace.md,
              children: [
                UserAvatar(
                  photos: photos,
                  name: user.fullName,
                  path: user.avatarUrl,
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 2,
                    children: [
                      Text(
                        user.fullName,
                        style: AppText.item.copyWith(color: AppColors.primary),
                      ),
                      Text(
                        '${user.departmentName}, '
                        '${classYearText(user.classYear)}',
                        style: secondary,
                      ),
                    ],
                  ),
                ),
                if (status != null) Text(status, style: secondary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
