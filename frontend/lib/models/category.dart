/// İlan kategorisi. Ana kategorinin [parentId]'si boştur.
class Category {
  const Category({
    required this.id,
    required this.parentId,
    required this.name,
    required this.sortOrder,
  });

  factory Category.fromJson(Map<String, dynamic> json) => Category(
    id: json['id'] as String,
    parentId: json['parent_id'] as String?,
    name: json['name'] as String,
    sortOrder: json['sort_order'] as int,
  );

  final String id;
  final String? parentId;
  final String name;
  final int sortOrder;

  /// Kategorinin yazılışı: "Dersler" ya da "Dersler › Matematik".
  String pathIn(List<Category> categories) {
    if (parentId == null) return name;
    final parent = categories.firstWhere((other) => other.id == parentId);
    return '${parent.name} › $name';
  }
}
