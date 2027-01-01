import 'package:kampusmentor/models/admin_stats.dart';
import 'package:kampusmentor/models/managed_user.dart';
import 'package:kampusmentor/models/pending_adjustment.dart';
import 'package:kampusmentor/services/admin_service.dart';
import 'package:kampusmentor/services/pending_adjustment_store.dart';

import 'fake_calls.dart';

ManagedUser managedUser(
  String fullName, {
  String? id,
  String department = 'Fizik',
  int classYear = 2,
  bool suspended = false,
  List<String> roles = const ['student'],
  int balance = 85,
}) {
  final key = id ?? fullName.split(' ').first.toLowerCase();
  return ManagedUser(
    id: key,
    fullName: fullName,
    email: '$key@ogr.ornekuni.edu.tr',
    departmentName: department,
    classYear: classYear,
    universityName: 'Örnek Üniversitesi',
    avatarUrl: null,
    suspended: suspended,
    roles: roles,
    balance: balance,
  );
}

/// Varsayılanı çizimdeki sayılardır; krediler eşittir.
AdminStats adminStats({
  int userCount = 128,
  int activeListingCount = 46,
  int completedBookingCount = 73,
  int openReportCount = 3,
  int circulating = 9412,
  int held = 615,
  int minted = 10258,
  int burned = 231,
}) => AdminStats(
  userCount: userCount,
  activeListingCount: activeListingCount,
  completedBookingCount: completedBookingCount,
  openReportCount: openReportCount,
  circulating: circulating,
  held: held,
  minted: minted,
  burned: burned,
);

/// Ağa bağlanmayan [AdminService]. Rol, askı ve bakiye değişikliklerini
/// [users]'a işler; yetkiye bakmaz.
class FakeAdminService with FakeCalls implements AdminService {
  /// Ada göre sıralı hesaplar. Örnek veride Elif oturumdaki kullanıcıdır.
  List<ManagedUser> users = [
    managedUser('Can Demir'),
    managedUser(
      'Elif Aydın',
      department: 'Bilgisayar Mühendisliği',
      classYear: 3,
      roles: ['admin', 'student'],
      balance: 240,
    ),
    managedUser('Onur Tekin', department: 'Kimya', suspended: true),
    managedUser(
      'Selin Koç',
      department: 'Matematik',
      classYear: 4,
      roles: ['moderator', 'student'],
    ),
  ];

  AdminStats stats = adminStats();

  /// Uygulanan düzeltmelerin anahtarları.
  final applied = <String>{};

  /// Hata veren düzeltme de uygulanır: yanıt yolda kaybolmuştur.
  bool losesResponse = false;

  ManagedUser user(String id) => users.firstWhere((user) => user.id == id);

  void replace(ManagedUser changed) => users = [
    for (final user in users) user.id == changed.id ? changed : user,
  ];

  /// Gönderilen düzeltmelerin işlem anahtarları.
  List<String> get sentKeys => [
    for (final call in calls)
      if (call.startsWith('adjustBalance')) call.split('|').last,
  ];

  @override
  Future<List<ManagedUser>> searchUsers(
    String query,
    String filter,
    int page,
  ) async {
    final rows = users
        .where(
          (user) =>
              '${user.fullName} ${user.email}'.toLowerCase().contains(
                query.toLowerCase(),
              ) &&
              switch (filter) {
                'moderators' => user.isModerator,
                'suspended' => user.suspended,
                _ => true,
              },
        )
        .skip(page * AdminService.pageSize)
        .take(AdminService.pageSize)
        .toList();
    await record('searchUsers', '$query|$filter|$page');
    return rows;
  }

  @override
  Future<ManagedUser> refreshUser(ManagedUser user) async {
    await record('refreshUser', user.id);
    return this.user(user.id);
  }

  @override
  Future<void> setModerator(String userId, bool value) async {
    await record('setModerator', '$userId|$value');
    replace(user(userId).copyWith(roles: [if (value) 'moderator', 'student']));
  }

  @override
  Future<void> setSuspension(String userId, bool value) async {
    await record('setSuspension', '$userId|$value');
    replace(user(userId).copyWith(suspended: value));
  }

  @override
  Future<int> adjustBalance(
    String userId,
    int amount,
    String note,
    String requestId,
  ) async {
    void apply() {
      if (!applied.add(requestId)) return;
      replace(user(userId).copyWith(balance: user(userId).balance! + amount));
    }

    if (losesResponse) apply();
    await record('adjustBalance', '$userId|$amount|$note|$requestId');
    apply();
    return user(userId).balance!;
  }

  @override
  Future<int?> getAdjustmentStatus(String requestId, String userId) async {
    await record('getAdjustmentStatus', '$requestId|$userId');
    return applied.contains(requestId) ? user(userId).balance : null;
  }

  @override
  Future<AdminStats> fetchStats() async {
    await record('fetchStats');
    return stats;
  }
}

/// Telefonun dosyası yerine bellekte tutan [PendingAdjustmentStore]. Aynı örnek
/// iki kez açılan uygulamaya verilerek yeniden başlatma denenir.
class FakePendingAdjustmentStore
    with FakeCalls
    implements PendingAdjustmentStore {
  /// Admin kimliğine göre kayıtlar.
  final rows = <String, List<PendingAdjustment>>{};

  List<PendingAdjustment> of(String adminId) => rows[adminId] ?? const [];

  @override
  Future<List<PendingAdjustment>> load(String adminId) async {
    await record('load', adminId);
    return [...of(adminId)];
  }

  @override
  Future<void> save(String adminId, PendingAdjustment adjustment) async {
    await record('save', '$adminId|${adjustment.userId}');
    rows[adminId] = [
      for (final row in of(adminId))
        if (row.userId != adjustment.userId) row,
      adjustment,
    ];
  }

  @override
  Future<void> remove(String adminId, String userId) async {
    await record('remove', '$adminId|$userId');
    rows[adminId] = [
      for (final row in of(adminId))
        if (row.userId != userId) row,
    ];
  }
}
