import 'package:sqflite/sqflite.dart';
import '../providers/cart_provider.dart';
import 'database_helper.dart';

class LocalOrder {
  final int id;
  final String serverOrderId;
  final String tableCode;
  final double total;
  final String? customerEmail;
  final DateTime createdAt;
  final int soMon;

  LocalOrder({
    required this.id,
    required this.serverOrderId,
    required this.tableCode,
    required this.total,
    this.customerEmail,
    required this.createdAt,
    required this.soMon,
  });

  factory LocalOrder.fromMap(Map<String, Object?> m) => LocalOrder(
        id: m['id'] as int,
        serverOrderId: m['server_order_id'] as String,
        tableCode: m['table_code'] as String,
        total: (m['total'] as num).toDouble(),
        customerEmail: m['customer_email'] as String?,
        createdAt:
            DateTime.fromMillisecondsSinceEpoch(m['created_at'] as int),
        soMon: (m['so_mon'] as int?) ?? 0,
      );
}

class LocalOrderItem {
  final String name;
  final double price;
  final int quantity;
  final String? note;

  LocalOrderItem(this.name, this.price, this.quantity, this.note);

  factory LocalOrderItem.fromMap(Map<String, Object?> m) => LocalOrderItem(
        m['name'] as String,
        (m['price'] as num).toDouble(),
        m['quantity'] as int,
        m['note'] as String?,
      );
}

/// Lịch sử các đơn đã thanh toán trên CHÍNH máy này.
class LocalOrderRepository {
  Future<Database> get _db => DatabaseHelper.instance.database;

  /// Lưu đơn + các món trong một transaction: lỗi giữa chừng thì không lưu gì.
  Future<int> them({
    required String serverOrderId,
    required String tableCode,
    required double total,
    String? customerEmail,
    required List<CartItem> items,
  }) async {
    return (await _db).transaction((txn) async {
      final id = await txn.insert('local_orders', {
        'server_order_id': serverOrderId,
        'table_code': tableCode,
        'total': total,
        'customer_email': customerEmail,
        'created_at': DateTime.now().millisecondsSinceEpoch,
      });
      for (final it in items) {
        await txn.insert('local_order_items', {
          'local_order_id': id,
          'menu_item_id': it.menuItemId,
          'name': it.name,
          'price': it.price,
          'quantity': it.quantity,
          'note': it.note,
        });
      }
      return id;
    });
  }

  /// Các đơn mới nhất trước, kèm tổng số món (JOIN + GROUP BY).
  Future<List<LocalOrder>> layTatCa() async {
    final dong = await (await _db).rawQuery('''
      SELECT o.*, COALESCE(SUM(i.quantity), 0) AS so_mon
      FROM local_orders o
      LEFT JOIN local_order_items i ON i.local_order_id = o.id
      GROUP BY o.id
      ORDER BY o.created_at DESC
    ''');
    return dong.map(LocalOrder.fromMap).toList();
  }

  Future<List<LocalOrderItem>> layMon(int localOrderId) async {
    final dong = await (await _db).query(
      'local_order_items',
      where: 'local_order_id = ?',
      whereArgs: [localOrderId],
    );
    return dong.map(LocalOrderItem.fromMap).toList();
  }

  /// Doanh thu trên máy trong khoảng [tu, den).
  Future<double> doanhThu(DateTime tu, DateTime den) async {
    final dong = await (await _db).rawQuery('''
      SELECT COALESCE(SUM(total), 0) AS tong
      FROM local_orders
      WHERE created_at >= ? AND created_at < ?
    ''', [tu.millisecondsSinceEpoch, den.millisecondsSinceEpoch]);
    return (dong.single['tong'] as num).toDouble();
  }

  /// Xoá một đơn — các món đi theo nhờ ON DELETE CASCADE.
  Future<void> xoa(int id) async {
    await (await _db).delete('local_orders', where: 'id = ?', whereArgs: [id]);
  }
}
