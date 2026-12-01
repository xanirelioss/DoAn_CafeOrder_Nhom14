import 'package:flutter/foundation.dart';
import '../models/menu_item.dart';
import '../services/api_service.dart';
import 'cart_provider.dart';

class MenuProvider with ChangeNotifier {
  List<MenuItem> _items = [];
  bool _isLoading = false;
  CartProvider? _cartProvider;

  void updateCartProvider(CartProvider cart) {
    _cartProvider = cart;
  }

  List<MenuItem> get items => [..._items];
  bool get isLoading => _isLoading;

  Future<void> fetchMenu() async {
    _isLoading = true;
    notifyListeners();
    try {
      _items = await ApiService.getMenuItems();
    } catch (e) {
      debugPrint('Error fetching menu in MenuProvider: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void updateItemLocally(int id, Map<String, dynamic> data) {
    final index = _items.indexWhere((item) => item.menuItemId == id);
    if (index != -1) {
      final oldItem = _items[index];
      _items[index] = MenuItem(
        menuItemId: oldItem.menuItemId,
        categoryId: data['categoryId'] ?? oldItem.categoryId,
        name: data['name'] ?? oldItem.name,
        description: data['description'] ?? oldItem.description,
        price: (data['price'] as num?)?.toDouble() ?? oldItem.price,
        imageUrl: data['imageUrl'] ?? oldItem.imageUrl,
        isAvailable: data['isAvailable'] ?? oldItem.isAvailable,
        stockQty: data['stockQty'] ?? oldItem.stockQty,
        categoryName: oldItem.categoryName, // Category name might not change easily via local update
      );

      // Update price in cart if it changed
      final newPrice = (data['price'] as num?)?.toDouble();
      if (newPrice != null && newPrice != oldItem.price) {
        _cartProvider?.updatePrice(id, newPrice);
      }

      notifyListeners();
    }
  }

  void removeItemLocally(int id) {
    _items.removeWhere((item) => item.menuItemId == id);
    notifyListeners();
  }
}
