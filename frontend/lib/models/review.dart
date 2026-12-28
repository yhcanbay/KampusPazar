/// Tamamlanan bir rezervasyondan sonra yazılan değerlendirme.
class Review {
  const Review({
    required this.id,
    required this.rating,
    required this.comment,
    required this.reviewerName,
    required this.createdAt,
  });

  factory Review.fromJson(Map<String, dynamic> json) => Review(
    id: json['id'] as String,
    rating: json['rating'] as int,
    comment: json['comment'] as String?,
    reviewerName:
        (json['reviewer'] as Map<String, dynamic>)['full_name'] as String,
    createdAt: DateTime.parse(json['created_at'] as String),
  );

  final String id;

  /// 1–5 yıldız.
  final int rating;
  final String? comment;
  final String reviewerName;
  final DateTime createdAt;
}
