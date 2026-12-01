import 'package:flutter/foundation.dart';
import '../data/cart_repository.dart';
import '../models/menu_item.dart';

class CartItem {
  final int menuItemId;
  final String name;
  final double price;
  int quantity;
  String? note;

  CartItem({
    required this.menuItemId,
    required this.name,
    required this.price,
    this.quantity = 1,
    this.note,
  });

  Map<String, Object?> toMap() => {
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
  final Map<int, CartItem> _items = {};

  Map<int, CartItem> get items => {..._items};

  double get totalAmount {
    var total = 0.0;
    _items.forEach((key, cartItem) {
      total += cartItem.price * cartItem.quantity;
    });
    return total;
  }

  int get itemCount => _items.length;

  /// Đọc lại giỏ hàng đã lưu trên máy (gọi một lần khi mở app).
  Future<void> loadFromDb() async {
    try {
      final ds = await _repo.layTatCa();
      _items
        ..clear()
        ..addEntries(ds.map((e) => MapEntry(e.menuItemId, e)));
      notifyListeners();
    } catch (e) {
      debugPrint('Không đọc được giỏ hàng từ SQLite: $e');
    }
  }

  void _luu(int menuItemId) {
    final item = _items[menuItemId];
    final f = item == null ? _repo.xoa(menuItemId) : _repo.luu(item);
    f.catchError((e) => debugPrint('Lỗi lưu giỏ hàng: $e'));
  }

  void addItemWithQuantity(MenuItem menuItem, int quantity, String note) {
    if (_items.containsKey(menuItem.menuItemId)) {
      _items.update(
        menuItem.menuItemId,
        (existingCartItem) => CartItem(
          menuItemId: existingCartItem.menuItemId,
          name: existingCartItem.name,
          price: existingCartItem.price,
          quantity: existingCartItem.quantity + quantity,
          note: note.isNotEmpty ? note : existingCartItem.note,
        ),
      );
    } else {
      _items.putIfAbsent(
        menuItem.menuItemId,
        () => CartItem(
          menuItemId: menuItem.menuItemId,
          name: menuItem.name,
          price: menuItem.price,
          quantity: quantity,
          note: note.isNotEmpty ? note : null,
        ),
      );
    }
    _luu(menuItem.menuItemId);
    notifyListeners();
  }

  void addItem(MenuItem menuItem) {
    addItemWithQuantity(menuItem, 1, '');
  }

  void removeItem(int menuItemId) {
    _items.remove(menuItemId);
    _luu(menuItemId);
    notifyListeners();
  }

  void updateQuantity(int menuItemId, int quantity) {
    if (_items.containsKey(menuItemId)) {
      if (quantity <= 0) {
        _items.remove(menuItemId);
      } else {
        _items[menuItemId]!.quantity = quantity;
      }
      _luu(menuItemId);
      notifyListeners();
    }
  }

  void clearCart() {
    _items.clear();
    _repo.xoaHet().catchError((e) => debugPrint('Lỗi xoá giỏ hàng: $e'));
    notifyListeners();
  }

  void updatePrice(int menuItemId, double newPrice) {
    if (_items.containsKey(menuItemId)) {
      _items.update(
        menuItemId,
        (existing) => CartItem(
          menuItemId: existing.menuItemId,
          name: existing.name,
          price: newPrice,
          quantity: existing.quantity,
          note: existing.note,
        ),
      );
      _luu(menuItemId);
      notifyListeners();
    }
  }
}
