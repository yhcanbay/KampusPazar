import 'dart:async';

import 'package:flutter/material.dart';

import '../../services/app_exception.dart';
import '../../services/app_services.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_sizes.dart';
import '../../theme/app_text.dart';
import '../../widgets/app_message.dart';
import '../../widgets/format.dart';
import '../../widgets/notification_bell.dart';
import '../../widgets/page_scaffold.dart';
import '../../widgets/reload_on_return.dart';
import '../../widgets/secondary_button.dart';
import '../../widgets/section_title.dart';
import '../admin/stats_screen.dart';
import '../admin/users_screen.dart';
import '../economy/economy_settings_screen.dart';
import '../economy/ledger_screen.dart';
import '../listings/favorites_screen.dart';
import '../listings/my_listings_screen.dart';
import '../moderation/blocked_users_screen.dart';
import '../moderation/moderation_screen.dart';
import 'edit_profile_screen.dart';
import 'profile_header.dart';
import 'user_profile_screen.dart';

/// SCR-018: kullanıcının kendi profili; Profil sekmesidir.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, required this.services, required this.state});

  final AppServices services;
  final AppState state;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> with ReloadOnReturn {
  /// Karar bekleyen şikâyet ve itirazların toplamı; yalnız moderatör ve admin
  /// için okunur.
  int _openCases = 0;

  @override
  void initState() {
    super.initState();
    unawaited(reload());
  }

  /// Profili, bakiyeyi ve bekleyen incelemeleri yeniden okur. Okunamazsa eski
  /// bilgiler kalır.
  @override
  Future<void> reload() async {
    final errors = await Future.wait([
      _refreshProfile(),
      widget.state.refreshBalance(),
      if (widget.state.isStaff) _refreshOpenCases(),
    ]);
    final error = errors.nonNulls.firstOrNull;
    if (error != null && mounted) showError(context, error);
  }

  Future<AppException?> _refreshProfile() async {
    try {
      await widget.state.refreshProfile();
      return null;
    } on AppException catch (error) {
      return error;
    }
  }

  Future<AppException?> _refreshOpenCases() async {
    final moderation = widget.services.moderation;
    try {
      final cases = await Future.wait([
        moderation.fetchOpenReports(),
        moderation.fetchDisputes(),
      ]);
      if (mounted) setState(() => _openCases = cases.expand((e) => e).length);
      return null;
    } on AppException catch (error) {
      return error;
    }
  }

  void _open(Widget screen) => unawaited(
    Navigator.push(context, MaterialPageRoute<void>(builder: (_) => screen)),
  );

  @override
  Widget build(BuildContext context) {
    final services = widget.services;
    final state = widget.state;
    return PageScaffold(
      title: 'Profil',
      actions: [NotificationBell(services: services, state: state)],
      onRefresh: reload,
      body: ListenableBuilder(
        listenable: state,
        builder: (context, _) {
          final profile = state.profile;
          // Oturum kapanırken ekran bir kare daha çizilebilir.
          if (profile == null) return const SizedBox.shrink();
          final balance = state.balance;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ProfileHeader(profile: profile, photos: services.photos),
              const SizedBox(height: AppSpace.lg),
              SecondaryButton(
                label: 'Profili düzenle',
                onPressed: () =>
                    _open(EditProfileScreen(services: services, state: state)),
              ),
              const SizedBox(height: AppSpace.lg),
              _MenuRow(
                icon: Icons.receipt_long_outlined,
                label: 'Kredi hareketleri',
                value: balance == null ? null : creditText(balance),
                onTap: () =>
                    _open(LedgerScreen(services: services, state: state)),
              ),
              _MenuRow(
                icon: Icons.list_alt,
                label: 'İlanlarım',
                onTap: () =>
                    _open(MyListingsScreen(services: services, state: state)),
              ),
              _MenuRow(
                icon: Icons.favorite_border,
                label: 'Favoriler',
                onTap: () =>
                    _open(FavoritesScreen(services: services, state: state)),
              ),
              _MenuRow(
                icon: Icons.star_border,
                label: 'Değerlendirmelerim',
                value: profile.ratingCount == 0
                    ? null
                    : '${profile.ratingCount}',
                onTap: () => _open(
                  UserProfileScreen(
                    services: services,
                    state: state,
                    userId: profile.id,
                  ),
                ),
              ),
              _MenuRow(
                icon: Icons.block,
                label: 'Engellenenler',
                onTap: () =>
                    _open(BlockedUsersScreen(services: services, state: state)),
              ),
              if (state.isStaff) ...[
                const SectionTitle('Moderasyon'),
                _MenuRow(
                  icon: Icons.flag_outlined,
                  label: 'Şikâyetler ve itirazlar',
                  value: _openCases == 0 ? null : '$_openCases açık',
                  onTap: () =>
                      _open(ModerationScreen(services: services, state: state)),
                ),
                _MenuRow(
                  icon: Icons.group_outlined,
                  label: 'Kullanıcılar',
                  onTap: () =>
                      _open(UsersScreen(services: services, state: state)),
                ),
              ],
              if (state.isAdmin) ...[
                const SectionTitle('Yönetim'),
                _MenuRow(
                  icon: Icons.tune,
                  label: 'Ekonomi ayarları',
                  onTap: () => _open(
                    EconomySettingsScreen(services: services, state: state),
                  ),
                ),
                _MenuRow(
                  icon: Icons.bar_chart,
                  label: 'İstatistikler',
                  onTap: () => _open(StatsScreen(services: services)),
                ),
              ],
              const SizedBox(height: AppSpace.lg),
              _MenuRow(
                icon: Icons.logout,
                label: 'Çıkış yap',
                opensScreen: false,
                onTap: () => unawaited(state.signOut()),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Profil menüsünün bir satırı.
class _MenuRow extends StatelessWidget {
  const _MenuRow({
    required this.icon,
    required this.label,
    this.value,
    this.opensScreen = true,
    required this.onTap,
  });

  static const double _minHeight = 50;

  final IconData icon;
  final String label;

  /// Sağdaki kısa bilgi.
  final String? value;

  /// Satır bir ekran açıyorsa sağında ok bulunur.
  final bool opensScreen;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: Material(
        type: MaterialType.transparency,
        shape: const Border(
          top: BorderSide(color: AppColors.divider, width: AppSize.line),
        ),
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: _minHeight),
            child: Row(
              spacing: AppSpace.md,
              children: [
                Icon(icon, color: AppColors.primary),
                Expanded(
                  child: Text(
                    label,
                    style: AppText.body.copyWith(color: AppColors.text),
                  ),
                ),
                if (value != null)
                  Text(
                    value!,
                    style: AppText.secondary.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                if (opensScreen)
                  const Icon(
                    Icons.chevron_right,
                    color: AppColors.textSecondary,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
