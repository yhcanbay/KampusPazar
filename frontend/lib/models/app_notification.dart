import '../widgets/format.dart';

/// Kullanıcının bir bildirimi. Bildirimleri yalnız backend yazar.
class AppNotification {
  const AppNotification({
    required this.id,
    required this.type,
    required this.payload,
    required this.readAt,
    required this.createdAt,
    required this.subtitle,
  });

  factory AppNotification.fromJson(
    Map<String, dynamic> json, {
    required String? subtitle,
  }) => AppNotification(
    id: json['id'] as String,
    type: json['type'] as String,
    payload: json['payload'] as Map<String, dynamic>,
    readAt: switch (json['read_at']) {
      final String time => DateTime.parse(time),
      _ => null,
    },
    createdAt: DateTime.parse(json['created_at'] as String),
    subtitle: subtitle,
  );

  /// [AppNotification.fromJson]'ın beklediği sütunlar.
  static const columns = 'id, type, payload, read_at, created_at';

  final String id;
  final String type;

  /// Türe göre değişen bilgi; ör. rezervasyonun kimliği.
  final Map<String, Object?> payload;

  /// Boşsa bildirim okunmamıştır.
  final DateTime? readAt;
  final DateTime createdAt;

  /// Başlığın altındaki satır. İlgili kayıt okunamıyorsa boştur.
  final String? subtitle;

  String get title => switch (type) {
    'booking_requested' => 'Yeni başvuru',
    'booking_accepted' => 'Başvurun kabul edildi',
    'booking_rejected' => 'Başvurun reddedildi',
    'booking_withdrawn' => 'Başvuru geri çekildi',
    'booking_cancelled' => 'İş iptal edildi',
    'booking_delivered' => 'İş tamamlandı, onayını bekliyor',
    'booking_completed' => '${_credit('amount')} hesabına geçti',
    'booking_auto_completed' => 'İş kendiliğinden tamamlandı',
    'dispute_opened' => 'İtiraz açıldı',
    'dispute_resolved' => 'İtiraz sonuçlandı',
    'new_message' => 'Yeni mesaj',
    'review_received' => 'Yeni değerlendirme: ★ ${payload['rating']}',
    'streak_bonus' => '${payload['days']} günlük seri tamamlandı',
    // Veritabanı başka türü kabul etmez.
    _ => throw UnsupportedError(type),
  };

  String _credit(String key) => creditText(payload[key]! as int);
}
