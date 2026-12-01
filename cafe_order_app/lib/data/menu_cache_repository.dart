import 'package:sqflite/sqflite.dart';
import '../models/menu_item.dart';
import 'database_helper.dart';

/// Lưu bản sao thực đơn lấy từ API để dùng khi mất kết nối server.
class MenuCacheRepository {
  Future<Database> get _db => DatabaseHelper.instance.database;

  /// Ghi đè toàn bộ cache bằng danh sách mới — trong MỘT transaction,
  /// nên không bao giờ có lúc bảng bị trống nửa chừng.
  Future<void> luuTatCa(List<MenuItem> ds) async {
    final bayGio = DateTime.now().millisecondsSinceEpoch;
    await (await _db).transaction((txn) async {
      await txn.delete('menu_cache');
      final batch = txn.batch();
      for (final m in ds) {
        batch.insert('menu_cache', {...m.toMap(), 'cached_at': bayGio});
      }
      await batch.commit(noResult: true);
    });
  }

  Future<List<MenuItem>> layTatCa() async {
    final dong = await (await _db)
        .query('menu_cache', orderBy: 'category_id, menu_item_id');
    return dong.map(MenuItem.fromMap).toList();
  }

  /// Thời điểm cache gần nhất (null nếu chưa từng cache).
  Future<DateTime?> lanCapNhatCuoi() async {
    final dong = await (await _db)
        .rawQuery('SELECT MAX(cached_at) AS t FROM menu_cache');
    final t = dong.single['t'] as int?;
    return t == null ? null : DateTime.fromMillisecondsSinceEpoch(t);
  }
}
