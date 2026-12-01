class MenuItem {
  final int menuItemId;
  final int categoryId;
  final String name;
  final String description;
  final double price;
  final String? imageUrl;
  final bool isAvailable;
  final int stockQty;
  final String categoryName;

  MenuItem({
    required this.menuItemId,
    required this.categoryId,
    required this.name,
    required this.description,
    required this.price,
    this.imageUrl,
    required this.isAvailable,
    required this.stockQty,
    required this.categoryName,
  });

  factory MenuItem.fromJson(Map<String, dynamic> json) {
    return MenuItem(
      menuItemId: json['menuItemId'] ?? 0,
      categoryId: json['categoryId'] ?? 0,
      name: json['name'] ?? '',
      description: json['description'] ?? '',
      price: (json['price'] as num? ?? 0).toDouble(),
      imageUrl: json['imageUrl'],
      isAvailable: json['isAvailable'] ?? true,
      stockQty: json['stockQty'] ?? 0,
      categoryName: json['categoryName'] ?? '',
    );
  }

  /// Chuyển sang dòng của bảng SQLite `menu_cache` (cột snake_case).
  Map<String, Object?> toMap() => {
        'menu_item_id': menuItemId,
        'category_id': categoryId,
        'name': name,
        'description': description,
        'price': price,
        'image_url': imageUrl,
        'is_available': isAvailable ? 1 : 0, // SQLite không có kiểu bool
        'stock_qty': stockQty,
        'category_name': categoryName,
      };

  factory MenuItem.fromMap(Map<String, Object?> m) => MenuItem(
        menuItemId: m['menu_item_id'] as int,
        categoryId: m['category_id'] as int,
        name: m['name'] as String,
        description: (m['description'] as String?) ?? '',
        price: (m['price'] as num).toDouble(),
        imageUrl: m['image_url'] as String?,
        isAvailable: (m['is_available'] as int) == 1,
        stockQty: m['stock_qty'] as int,
        categoryName: (m['category_name'] as String?) ?? '',
      );
}
