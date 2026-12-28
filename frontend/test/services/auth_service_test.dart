import 'package:flutter_test/flutter_test.dart';
import 'package:kampusmentor/models/department.dart';
import 'package:kampusmentor/models/profile.dart';
import 'package:kampusmentor/services/auth_service.dart';

void main() {
  test('bölümler ada göre sıralanır, "Diğer" en sondadır', () {
    final names = ['Tarih', 'Diğer', 'Şehir Planlama', 'Çevre', 'Fizik'];
    final sorted = sortDepartments([
      for (final name in names) Department(id: name, name: name),
    ]);
    expect(
      [for (final department in sorted) department.name],
      ['Çevre', 'Fizik', 'Şehir Planlama', 'Tarih', 'Diğer'],
    );
  });

  test('değerlendirilmemiş profil okunur', () {
    final profile = Profile.fromJson({
      'id': 'p1',
      'full_name': 'Elif Aydın',
      'class_year': 3,
      'bio': null,
      'avatar_url': null,
      'rating_avg': null,
      'rating_count': 0,
      'current_streak': 0,
      'last_play_date': null,
      'signup_bonus_given': false,
      'university': {
        'id': 'u1',
        'name': 'Örnek Üniversitesi',
        'email_domain': 'ogr.ornekuni.edu.tr',
      },
      'department': {'id': 'd1', 'name': 'Matematik'},
    });
    expect(profile.university.emailDomain, 'ogr.ornekuni.edu.tr');
    expect(profile.department.name, 'Matematik');
    expect((profile.ratingAvg, profile.ratingCount), (0, 0));
  });
}
