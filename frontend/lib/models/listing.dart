/// İlanın türü. Adlar veritabanındakiyle aynıdır.
enum ListingType {
  request('İstek'),
  offer('Teklif');

  const ListingType(this.label);

  /// Ekrandaki adı.
  final String label;
}

/// İşin yapılış şekli.
enum DeliveryMode {
  online('online', 'Uzaktan'),
  inPerson('in_person', 'Yüz yüze'),
  both('both', 'İkisi de');

  const DeliveryMode(this.code, this.label);

  /// Veritabanındaki adı.
  final String code;

  /// Ekrandaki adı.
  final String label;
}

/// İlanın durumu. Adlar veritabanındakiyle aynıdır.
enum ListingStatus {
  active('Yayında'),
  paused('Duraklatıldı'),
  closed('Kapalı'),
  removed('Kaldırıldı');

  const ListingStatus(this.label);

  /// Ekrandaki adı.
  final String label;
}

/// İlan sahibinin ve rezervasyonun taraflarının, kayıtla birlikte görünen
/// bilgileri.
class ListingOwner {
  const ListingOwner({
    required this.id,
    required this.fullName,
    required this.avatarUrl,
    required this.ratingAvg,
    required this.ratingCount,
    required this.departmentName,
    required this.classYear,
  });

  factory ListingOwner.fromJson(Map<String, dynamic> json) => ListingOwner(
    id: json['id'] as String,
    fullName: json['full_name'] as String,
    avatarUrl: json['avatar_url'] as String?,
    ratingAvg: (json['rating_avg'] as num?)?.toDouble() ?? 0,
    ratingCount: json['rating_count'] as int,
    departmentName:
        (json['department'] as Map<String, dynamic>)['name'] as String,
    classYear: json['class_year'] as int,
  );

  /// [ListingOwner.fromJson]'ın beklediği sütunlar.
  static const columns =
      'id, full_name, avatar_url, rating_avg, rating_count, class_year, '
      'department:departments(name)';

  final String id;
  final String fullName;

  /// Supabase Storage dosya yolu.
  final String? avatarUrl;

  /// Hiç değerlendirme yoksa ([ratingCount] 0 ise) 0'dır.
  final double ratingAvg;
  final int ratingCount;
  final String departmentName;

  /// 1–5 sınıf, 6 yüksek lisans ya da diğer.
  final int classYear;
}

/// Yardım isteği ya da teklifi.
class Listing {
  const Listing({
    required this.id,
    required this.ownerId,
    required this.type,
    required this.categoryId,
    required this.title,
    required this.description,
    required this.price,
    required this.capacity,
    required this.deliveryMode,
    required this.locationText,
    required this.status,
    required this.createdAt,
    required this.owner,
  });

  factory Listing.fromJson(Map<String, dynamic> json) => Listing(
    id: json['id'] as String,
    ownerId: json['owner_id'] as String,
    type: ListingType.values.byName(json['type'] as String),
    categoryId: json['category_id'] as String,
    title: json['title'] as String,
    description: json['description'] as String,
    price: json['price'] as int,
    capacity: json['capacity'] as int,
    deliveryMode: DeliveryMode.values.singleWhere(
      (mode) => mode.code == json['delivery_mode'],
    ),
    locationText: json['location_text'] as String?,
    status: ListingStatus.values.byName(json['status'] as String),
    createdAt: DateTime.parse(json['created_at'] as String),
    owner: ListingOwner.fromJson(json['owner'] as Map<String, dynamic>),
  );

  /// [Listing.fromJson]'ın beklediği sütunlar. İlan ile profil arasında
  /// favorilerden geçen ikinci bir ilişki olduğu için sütun adı yazılır.
  static const columns =
      'id, owner_id, type, category_id, title, description, price, capacity, '
      'delivery_mode, location_text, status, created_at, '
      'owner:profiles!owner_id(${ListingOwner.columns})';

  static const maxPrice = 2147483647;
  static const maxCapacity = 99;

  final String id;
  final String ownerId;
  final ListingType type;
  final String categoryId;
  final String title;
  final String description;
  final int price;

  /// Aynı anda yardım edilebilen kişi sayısı; istek ilanında 1'dir.
  final int capacity;
  final DeliveryMode deliveryMode;

  /// Uzaktan yapılan işte boştur.
  final String? locationText;
  final ListingStatus status;
  final DateTime createdAt;
  final ListingOwner owner;
}

/// İlanlar ekranındaki filtre penceresinin seçimleri; boş alan süzmez.
class ListingFilter {
  const ListingFilter({
    this.categoryId,
    this.deliveryMode,
    this.universityId,
    this.minPrice,
    this.maxPrice,
  });

  final String? categoryId;

  /// [DeliveryMode.online] ya da [DeliveryMode.inPerson]; ikisi de
  /// [DeliveryMode.both] ilanlarını da getirir.
  final DeliveryMode? deliveryMode;
  final String? universityId;
  final int? minPrice;
  final int? maxPrice;

  /// Dolu alanların sayısı.
  int get count => [
    categoryId,
    deliveryMode,
    universityId,
    minPrice,
    maxPrice,
  ].nonNulls.length;
}
