/// Kayıt olunabilen üniversite.
class University {
  const University({
    required this.id,
    required this.name,
    required this.emailDomain,
  });

  factory University.fromJson(Map<String, dynamic> json) => University(
    id: json['id'] as String,
    name: json['name'] as String,
    emailDomain: json['email_domain'] as String,
  );

  final String id;
  final String name;

  /// Başında "@" yoktur, ör. "ogr.ornekuni.edu.tr".
  final String emailDomain;
}
