import 'package:flutter/foundation.dart';
import '../data/cart_repository.dart';
import '../models/menu_item.dart';

class CartItem {
  final int menuItemId;
  final String name;
  final double price;
  int quantity;
  final String? note;

  CartItem({
    required this.menuItemId,
    required this.name,
    required this.price,
    this.quantity = 1,
    String? note,
  }) : note = (note == null || note.trim().isEmpty) ? null : note.trim();

  /// Khoá của một dòng trong giỏ: cùng món + cùng ghi chú thì gộp,
  /// khác ghi chú thì tách thành dòng riêng.
  String get lineKey => '$menuItemId|${note ?? ''}';

  CartItem copyWith({double? price}) => CartItem(
        menuItemId: menuItemId,
        name: name,
        price: price ?? this.price,
        quantity: quantity,
        note: note,
      );

  Map<String, Object?> toMap() => {
        'line_key': lineKey,
        'menu_item_id': menuItemId,
        'name': name,
        'price': price,
        'quantity': quantity,
        'note': note,
      };

  factory CartItem.fromMap(Map<String, Object?> m) => CartItem(
        menuItemId: m['menu_item_id'] as int,
        name: m['name'] as String,
        price: (m['price'] as num).toDouble(),
        quantity: m['quantity'] as int,
        note: m['note'] as String?,
      );
}

/// Giỏ hàng: giữ trong bộ nhớ để UI cập nhật tức thì, đồng thời ghi xuống
/// SQLite (bảng cart_items) để tắt app mở lại vẫn còn.
class CartProvider with ChangeNotifier {
  CartProvider({CartRepository? repo}) : _repo = repo ?? CartRepository();

  final CartRepository _repo;
  final Map<String, CartItem> _items = {}; // khoá = CartItem.lineKey

  Map<String, CartItem> get items => {..._items};

  double get totalAmount {
    var total = 0.0;
    _items.forEach((key, cartItem) {
      total += cartItem.price * cartItem.quantity;
    });
    return total;
  }

  /// Số dòng trong giỏ.
  int get itemCount => _items.length;

  /// Tổng số phần của một món trong giỏ (cộng mọi dòng khác ghi chú).
  int quantityOf(int menuItemId) {
    var tong = 0;
    for (final it in _items.values) {
      if (it.menuItemId == menuItemId) tong += it.quantity;
    }
    return tong;
  }

  /// Đọc lại giỏ hàng đã lưu trên máy (gọi một lần khi mở app).
  Future<void> loadFromDb() async {
    try {
      final ds = await _repo.layTatCa();
      _items
        ..clear()
        ..addEntries(ds.map((e) => MapEntry(e.lineKey, e)));
      notifyListeners();
    } catch (e) {
      debugPrint('Không đọc được giỏ hàng từ SQLite: $e');
    }
  }

  void _luu(String lineKey) {
    final item = _items[lineKey];
    final f = item == null ? _repo.xoa(lineKey) : _repo.luu(item);
    f.catchError((e) => debugPrint('Lỗi lưu giỏ hàng: $e'));
  }

  void addItemWithQuantity(MenuItem menuItem, int quantity, String note) {
    final moi = CartItem(
      menuItemId: menuItem.menuItemId,
      name: menuItem.name,
      price: menuItem.price,
      quantity: quantity,
      note: note,
    );
    final key = moi.lineKey;
    final cu = _items[key];
    if (cu != null) {
      cu.quantity += quantity;
    } else {
      _items[key] = moi;
    }
    _luu(key);
    notifyListeners();
  }

  void addItem(MenuItem menuItem) {
    addItemWithQuantity(menuItem, 1, '');
  }

  void removeItem(String lineKey) {
    _items.remove(lineKey);
    _luu(lineKey);
    notifyListeners();
  }

  void updateQuantity(String lineKey, int quantity) {
    if (_items.containsKey(lineKey)) {
      if (quantity <= 0) {
        _items.remove(lineKey);
      } else {
        _items[lineKey]!.quantity = quantity;
      }
      _luu(lineKey);
      notifyListeners();
    }
  }

  void clearCart() {
    _items.clear();
    _repo.xoaHet().catchError((e) => debugPrint('Lỗi xoá giỏ hàng: $e'));
    notifyListeners();
  }

  /// Cập nhật giá cho mọi dòng của món này (chỉ báo thay đổi khi giá thật sự đổi).
  void updatePrice(int menuItemId, double newPrice) {
    var doi = false;
    for (final e in _items.entries.toList()) {
      if (e.value.menuItemId == menuItemId && e.value.price != newPrice) {
        _items[e.key] = e.value.copyWith(price: newPrice);
        _luu(e.key);
        doi = true;
      }
    }
    if (doi) notifyListeners();
  }
}