import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

/// Quản lý CSDL SQLite nằm ngay trên máy tính bảng.
///
/// Dữ liệu chính (thực đơn, đơn hàng, bếp, doanh thu) vẫn nằm trên SQL Server
/// và được lấy qua REST API. SQLite dùng để:
///   - cache thực đơn: mất mạng vẫn xem được món;
///   - lưu giỏ hàng: tắt app / tablet hết pin không mất món khách đã chọn;
///   - lưu lịch sử thanh toán trên máy: tra cứu nhanh, không cần gọi server.
///
/// Toàn app chỉ mở CSDL ở MỘT chỗ là lớp này (singleton).
class DatabaseHelper {
  DatabaseHelper._();

  static final instance = DatabaseHelper._();

  static const tenFile = 'cafe_order.db';

  /// Tăng số này MỖI LẦN đổi cấu trúc bảng, và thêm một bước vào [_nangCap].
  ///   Bản 1: menu_cache, cart_items
  ///   Bản 2: thêm local_orders, local_order_items (lịch sử thanh toán)
  ///   Bản 3: cart_items khoá theo line_key (món + ghi chú) để tách dòng theo ghi chú
  static const phienBan = 3;

  Future<Database>? _dangMo;

  Future<Database> get database {
    return _dangMo ??= _mo().catchError((Object loi, StackTrace st) {
      _dangMo = null; // mở hỏng thì lần sau thử mở lại
      Error.throwWithStackTrace(loi, st);
    });
  }

  Future<Database> _mo() async {
    final duongDan = join(await getDatabasesPath(), tenFile);
    return openDatabase(
      duongDan,
      version: phienBan,
      onCreate: _taoMoi,
      onUpgrade: _nangCap,
      onOpen: (db) => db.execute('PRAGMA foreign_keys = ON'),
    );
  }

  Future<void> close() async {
    final dangMo = _dangMo;
    _dangMo = null;
    if (dangMo != null) await (await dangMo).close();
  }

  /* --------------------------------------------------- cài mới */

  Future<void> _taoMoi(Database db, int version) async {
    await _taoBanMot(db);
    await _lenBan2(db);
    await _lenBan3(db);
  }

  /* --------------------------------------------------- nâng cấp */

  Future<void> _nangCap(Database db, int banCu, int banMoi) async {
    if (banCu < 2) await _lenBan2(db);
    if (banCu < 3) await _lenBan3(db);
  }

  static Future<void> _taoBanMot(Database db) async {
    await db.execute('''
      CREATE TABLE menu_cache (
        menu_item_id  INTEGER PRIMARY KEY,
        category_id   INTEGER NOT NULL,
        name          TEXT    NOT NULL,
        description   TEXT    NOT NULL DEFAULT '',
        price         REAL    NOT NULL CHECK (price >= 0),
        image_url     TEXT,
        is_available  INTEGER NOT NULL DEFAULT 1,
        stock_qty     INTEGER NOT NULL DEFAULT 0,
        category_name TEXT    NOT NULL DEFAULT '',
        cached_at     INTEGER NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE cart_items (
        menu_item_id INTEGER PRIMARY KEY,
        name         TEXT    NOT NULL,
        price        REAL    NOT NULL CHECK (price >= 0),
        quantity     INTEGER NOT NULL CHECK (quantity > 0),
        note         TEXT
      )
    ''');
  }

  static Future<void> _lenBan2(Database db) async {
    await db.execute('''
      CREATE TABLE local_orders (
        id              INTEGER PRIMARY KEY AUTOINCREMENT,
        server_order_id TEXT    NOT NULL,
        table_code      TEXT    NOT NULL,
        total           REAL    NOT NULL,
        customer_email  TEXT,
        created_at      INTEGER NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE local_order_items (
        id             INTEGER PRIMARY KEY AUTOINCREMENT,
        local_order_id INTEGER NOT NULL
                       REFERENCES local_orders(id) ON DELETE CASCADE,
        menu_item_id   INTEGER NOT NULL,
        name           TEXT    NOT NULL,
        price          REAL    NOT NULL,
        quantity       INTEGER NOT NULL CHECK (quantity > 0),
        note           TEXT
      )
    ''');
    await db.execute(
        'CREATE INDEX idx_local_orders_created ON local_orders(created_at)');
  }

  /// Giỏ hàng chỉ là dữ liệu tạm nên tạo lại bảng, không chuyển dữ liệu cũ.
  static Future<void> _lenBan3(Database db) async {
    await db.execute('DROP TABLE cart_items');
    await db.execute('''
      CREATE TABLE cart_items (
        line_key     TEXT    PRIMARY KEY,
        menu_item_id INTEGER NOT NULL,
        name         TEXT    NOT NULL,
        price        REAL    NOT NULL CHECK (price >= 0),
        quantity     INTEGER NOT NULL CHECK (quantity > 0),
        note         TEXT
      )
    ''');
  }
}