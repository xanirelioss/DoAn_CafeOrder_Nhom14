-- =====================================================================
--  CSDL SQLite cục bộ của app Cafe Order (file cafe_order.db trên máy)
--  Dán toàn bộ file này vào https://sqliteonline.com (chọn SQLite) rồi Run
--  để xem cấu trúc bảng và chạy thử các câu truy vấn app đang dùng.
--  Khớp với lib/data/database_helper.dart (phienBan = 3)
-- =====================================================================

PRAGMA foreign_keys = ON;

-- ---------- Bản 1 ----------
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
);

CREATE TABLE cart_items (
  menu_item_id INTEGER PRIMARY KEY,
  name         TEXT    NOT NULL,
  price        REAL    NOT NULL CHECK (price >= 0),
  quantity     INTEGER NOT NULL CHECK (quantity > 0),
  note         TEXT
);

-- ---------- Bản 2 (onUpgrade) ----------
CREATE TABLE local_orders (
  id              INTEGER PRIMARY KEY AUTOINCREMENT,
  server_order_id TEXT    NOT NULL,
  table_code      TEXT    NOT NULL,
  total           REAL    NOT NULL,
  customer_email  TEXT,
  created_at      INTEGER NOT NULL
);

CREATE TABLE local_order_items (
  id             INTEGER PRIMARY KEY AUTOINCREMENT,
  local_order_id INTEGER NOT NULL REFERENCES local_orders(id) ON DELETE CASCADE,
  menu_item_id   INTEGER NOT NULL,
  name           TEXT    NOT NULL,
  price          REAL    NOT NULL,
  quantity       INTEGER NOT NULL CHECK (quantity > 0),
  note           TEXT
);

CREATE INDEX idx_local_orders_created ON local_orders(created_at);

-- ---------- Bản 3 (onUpgrade): giỏ hàng khoá theo món + ghi chú ----------
-- Cùng một món nhưng khác ghi chú (ít đá / nhiều đá) thành hai dòng riêng.
-- Giỏ hàng là dữ liệu tạm nên tạo lại bảng, không chuyển dữ liệu cũ.
DROP TABLE cart_items;
CREATE TABLE cart_items (
  line_key     TEXT    PRIMARY KEY,           -- "menu_item_id|ghi chú"
  menu_item_id INTEGER NOT NULL,
  name         TEXT    NOT NULL,
  price        REAL    NOT NULL CHECK (price >= 0),
  quantity     INTEGER NOT NULL CHECK (quantity > 0),
  note         TEXT
);

-- ---------- Dữ liệu mẫu ----------
INSERT INTO menu_cache VALUES
 (1, 1, 'Cà phê đen', 'Cà phê phin truyền thống', 29000, NULL, 1, 50, 'Cà phê', strftime('%s','now')*1000),
 (2, 1, 'Cà phê sữa', 'Cà phê phin + sữa đặc',    35000, NULL, 1, 50, 'Cà phê', strftime('%s','now')*1000),
 (3, 1, 'Bạc xỉu',    'Nhiều sữa ít cà phê',      35000, NULL, 1, 50, 'Cà phê', strftime('%s','now')*1000);

INSERT INTO cart_items VALUES
 ('1|ít đường', 1, 'Cà phê đen', 29000, 2, 'ít đường'),
 ('1|',         1, 'Cà phê đen', 29000, 1, NULL);

INSERT INTO local_orders (server_order_id, table_code, total, customer_email, created_at)
VALUES ('2', 'B02', 93000, NULL, strftime('%s','now')*1000);
INSERT INTO local_order_items (local_order_id, menu_item_id, name, price, quantity) VALUES
 (1, 1, 'Cà phê đen', 29000, 2),
 (1, 2, 'Cà phê sữa', 35000, 1);

-- ---------- Các truy vấn app đang dùng ----------
-- Lịch sử thanh toán kèm số món (LocalOrderRepository.layTatCa)
SELECT o.*, COALESCE(SUM(i.quantity), 0) AS so_mon
FROM local_orders o
LEFT JOIN local_order_items i ON i.local_order_id = o.id
GROUP BY o.id
ORDER BY o.created_at DESC;

-- Doanh thu hôm nay trên máy (LocalOrderRepository.doanhThu)
SELECT COALESCE(SUM(total), 0) AS tong
FROM local_orders
WHERE created_at >= strftime('%s', date('now'))*1000;

-- Xoá đơn: các món tự xoá theo nhờ ON DELETE CASCADE
DELETE FROM local_orders WHERE id = 1;
SELECT COUNT(*) AS mon_con_lai FROM local_order_items;  -- = 0
