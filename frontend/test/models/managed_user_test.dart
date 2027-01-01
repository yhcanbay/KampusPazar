import 'package:flutter_test/flutter_test.dart';
import 'package:kampusmentor/models/managed_user.dart';

void main() {
  Map<String, dynamic> row({
    List<String> roles = const ['student'],
    String? email = 'can@ogr.ornekuni.edu.tr',
    int? balance = 85,
  }) => {
    'id': 'can',
    'full_name': 'Can Demir',
    'department_name': 'Fizik',
    'class_year': 2,
    'university_name': 'Örnek Üniversitesi',
    'avatar_url': null,
    'suspended': true,
    'roles': roles,
    'email': email,
    'balance': balance,
  };

  test('sunucunun satırı okunur', () {
    final user = ManagedUser.fromJson(row());
    expect(
      (user.id, user.fullName, user.departmentName, user.classYear),
      ('can', 'Can Demir', 'Fizik', 2),
    );
    expect(user.universityName, 'Örnek Üniversitesi');
    expect(user.avatarUrl, isNull);
    expect(user.suspended, isTrue);
    expect(user.email, 'can@ogr.ornekuni.edu.tr');
    expect(user.balance, 85);
  });

  test('moderatöre e-posta ve bakiye gelmez', () {
    final user = ManagedUser.fromJson(row(email: null, balance: null));
    expect(user.email, isNull);
    expect(user.balance, isNull);
  });

  test('rol adı en yetkili roldür', () {
    String nameOf(List<String> roles) =>
        ManagedUser.fromJson(row(roles: roles)).roleName;
    expect(nameOf(['student']), 'Öğrenci');
    expect(nameOf(['moderator', 'student']), 'Moderatör');
    expect(nameOf(['admin', 'moderator', 'student']), 'Admin');
  });
}
