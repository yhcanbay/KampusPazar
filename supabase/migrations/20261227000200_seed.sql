-- KampüsMentör: ilk veriler.
--
-- Yeniden çalıştırılabilir: var olan satır "on conflict do nothing" ile atlanır.
-- Kullanıcı ve ilan içermez.


-- ---------------------------------------------------------------------------
-- Ekonomi ayarları
-- ---------------------------------------------------------------------------

insert into public.economy_settings (key, value, description) values
  ('signup_bonus', 50, 'İlk girişte, bir kez'),
  ('game_reward', 2, 'Kazanılan her bulmaca'),
  ('daily_game_reward_limit', 3, 'Günde ödül alınan en çok bulmaca'),
  ('streak_days', 7, 'Bonus için gereken ardışık gün'),
  ('streak_bonus', 50, 'Seri tamamlanınca'),
  ('platform_fee_percent', 10, 'Tamamlanan işten yakılan'),
  ('auto_complete_hours', 48, 'Teslimden sonra yanıt gelmezse')
on conflict do nothing;


-- ---------------------------------------------------------------------------
-- Roller
-- ---------------------------------------------------------------------------

insert into public.roles (code, name) values
  ('admin', 'Admin'),
  ('moderator', 'Moderatör'),
  ('student', 'Öğrenci')
on conflict do nothing;


-- ---------------------------------------------------------------------------
-- Oyunlar
-- ---------------------------------------------------------------------------

insert into public.games (code, name, source_path, is_active) values
  ('sudoku', 'Sudoku', '/games/sudoku/dailies/{tarih}.json', true),
  ('sudoku_mini', 'Mini Sudoku', '/games/sudoku/mini/dailies/{tarih}.json', true),
  ('queensguard', 'Queensguard', '/games/queensguard/dailies/{tarih}.json', false)
on conflict do nothing;


-- ---------------------------------------------------------------------------
-- Kategoriler
-- ---------------------------------------------------------------------------

insert into public.categories (parent_id, name, sort_order) values
  (null, 'Dersler', 1),
  (null, 'Ödev ve proje', 2),
  (null, 'Sınav hazırlık', 3),
  (null, 'Yabancı dil', 4),
  (null, 'Tasarım ve sunum', 5),
  (null, 'Bilgisayar ve telefon', 6),
  (null, 'Spor ve hobi', 7),
  (null, 'Günlük işler', 8),
  (null, 'Diğer', 9)
on conflict do nothing;

insert into public.categories (parent_id, name, sort_order)
select parent.id, child.name, child.sort_order
from public.categories as parent
cross join (values
  ('Matematik', 1),
  ('Fizik', 2),
  ('Kimya', 3),
  ('Programlama', 4),
  ('İstatistik', 5)
) as child (name, sort_order)
where parent.parent_id is null
  and parent.name = 'Dersler'
on conflict do nothing;


-- ---------------------------------------------------------------------------
-- Üniversiteler
-- ---------------------------------------------------------------------------

insert into public.universities (name, email_domain) values
  ('İnönü Üniversitesi', 'ogr.inonu.edu.tr'),
  ('Örnek Üniversitesi', 'ogr.ornekuni.edu.tr')
on conflict do nothing;


-- ---------------------------------------------------------------------------
-- Bölümler
-- ---------------------------------------------------------------------------

insert into public.departments (university_id, name)
select university.id, department.name
from public.universities as university
cross join (values
  ('Bilgisayar Mühendisliği'),
  ('Matematik'),
  ('Fizik')
) as department (name)
where university.email_domain = 'ogr.ornekuni.edu.tr'
on conflict do nothing;

insert into public.departments (university_id, name)
select university.id, department.name
from public.universities as university
cross join (values
  -- Devlet Konservatuvarı
  ('Türk Halk Müziği'),
  ('Türk Sanat Müziği'),
  -- Diş Hekimliği
  ('Diş Hekimliği'),
  -- Eczacılık
  ('Eczacılık'),
  -- Eğitim
  ('Fen Bilgisi Öğretmenliği'),
  ('İlköğretim Matematik Öğretmenliği'),
  ('İngilizce Öğretmenliği'),
  ('Müzik Öğretmenliği'),
  ('Okul Öncesi Öğretmenliği'),
  ('Özel Eğitim Öğretmenliği'),
  ('Rehberlik ve Psikolojik Danışmanlık'),
  ('Resim-İş Öğretmenliği'),
  ('Sınıf Öğretmenliği'),
  ('Sosyal Bilgiler Öğretmenliği'),
  ('Türkçe Öğretmenliği'),
  -- Fen-Edebiyat
  ('Biyoloji'),
  ('Coğrafya'),
  ('Felsefe'),
  ('Fizik'),
  ('İngiliz Dili ve Edebiyatı'),
  ('Kimya'),
  ('Matematik'),
  ('Moleküler Biyoloji ve Genetik'),
  ('Psikoloji'),
  ('Sosyoloji'),
  ('Tarih'),
  ('Türk Dili ve Edebiyatı'),
  -- Güzel Sanatlar ve Tasarım
  ('Gastronomi ve Mutfak Sanatları'),
  ('Grafik Tasarımı'),
  ('Müzik Teknolojisi'),
  ('Müzikoloji'),
  ('Peyzaj Mimarlığı'),
  ('Resim'),
  ('Seramik'),
  -- Hemşirelik
  ('Hemşirelik'),
  -- Hukuk
  ('Hukuk'),
  -- İktisadi ve İdari Bilimler
  ('Çalışma Ekonomisi ve Endüstri İlişkileri'),
  ('Ekonometri'),
  ('İktisat'),
  ('İşletme'),
  ('Maliye'),
  ('Siyaset Bilimi ve Kamu Yönetimi'),
  ('Siyaset Bilimi ve Uluslararası İlişkiler'),
  ('Uluslararası Ticaret ve İşletmecilik'),
  -- İlahiyat
  ('İlahiyat'),
  -- İletişim
  ('Gazetecilik'),
  ('Halkla İlişkiler ve Tanıtım'),
  ('Radyo, Televizyon ve Sinema'),
  -- Mühendislik
  ('Bilgisayar Mühendisliği'),
  ('Biyomedikal Mühendisliği'),
  ('Elektrik-Elektronik Mühendisliği'),
  ('Gıda Mühendisliği'),
  ('İnşaat Mühendisliği'),
  ('Kimya Mühendisliği'),
  ('Maden Mühendisliği'),
  ('Makine Mühendisliği'),
  ('Yazılım Mühendisliği'),
  -- Sağlık Bilimleri
  ('Beslenme ve Diyetetik'),
  ('Çocuk Gelişimi'),
  ('Dil ve Konuşma Terapisi'),
  ('Ebelik'),
  ('Fizyoterapi ve Rehabilitasyon'),
  ('Gerontoloji'),
  ('Odyoloji'),
  -- Spor Bilimleri
  ('Antrenörlük Eğitimi'),
  ('Beden Eğitimi ve Spor Öğretmenliği'),
  ('Engellilerde Beden Eğitimi ve Spor Öğretmenliği'),
  ('Spor Yöneticiliği'),
  -- Tıp
  ('Tıp'),
  -- Meslek yüksekokulları ve listede olmayanlar
  ('Diğer')
) as department (name)
where university.email_domain = 'ogr.inonu.edu.tr'
on conflict do nothing;
