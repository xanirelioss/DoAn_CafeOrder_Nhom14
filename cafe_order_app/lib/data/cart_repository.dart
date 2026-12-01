import 'package:sqflite/sqflite.dart';
import '../providers/cart_provider.dart';
import 'database_helper.dart';

/// Lưu giỏ hàng xuống SQLite để mở lại app vẫn còn món khách đã chọn.
class CartRepository {
  Future<Database> get _db => DatabaseHelper.instance.database;

  Future<List<CartItem>> layTatCa() async {
    final dong = await (await _db).query('cart_items', orderBy: 'rowid');
    return dong.map(CartItem.fromMap).toList();
  }

  /// INSERT hoặc UPDATE một món (khoá chính là menu_item_id).
  Future<void> luu(CartItem item) async {
    await (await _db).insert(
      'cart_items',
      item.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> xoa(int menuItemId) async {
    await (await _db).delete(
      'cart_items',
      where: 'menu_item_id = ?',
      whereArgs: [menuItemId],
    );
  }

  Future<void> xoaHet() async {
    await (await _db).delete('cart_items');
  }
}
