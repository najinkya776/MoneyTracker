enum CategoryType { expense, income, transfer }

class Category {
  final String id;
  final String? userId;
  final String name;
  final String icon;
  final String color;
  final String? parentId;
  final CategoryType type;
  final bool isSystem;
  final DateTime createdAt;

  const Category({
    required this.id,
    this.userId,
    required this.name,
    this.icon = 'category',
    this.color = '#6C63FF',
    this.parentId,
    required this.type,
    this.isSystem = false,
    required this.createdAt,
  });
}
