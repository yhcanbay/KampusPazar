/// Tamamlanan bir rezervasyondan sonra yazılan değerlendirme.
class Review {
  const Review({
    required this.id,
    required this.rating,
    required this.comment,
    required this.reviewerId,
    required this.reviewerName,
    required this.createdAt,
  });

  factory Review.fromJson(Map<String, dynamic> json) => Review(
    id: json['id'] as String,
    rating: json['rating'] as int,
    comment: json['comment'] as String?,
    reviewerId: json['reviewer_id'] as String,
    reviewerName:
        (json['reviewer'] as Map<String, dynamic>)['full_name'] as String,
    createdAt: DateTime.parse(json['created_at'] as String),
  );

  /// [Review.fromJson]'ın beklediği sütunlar.
  static const columns =
      'id, rating, comment, created_at, reviewer_id, '
      'reviewer:profiles!reviewer_id(full_name)';

  final String id;

  /// 1–5 yıldız.
  final int rating;
  final String? comment;
  final String reviewerId;
  final String reviewerName;
  final DateTime createdAt;
}
