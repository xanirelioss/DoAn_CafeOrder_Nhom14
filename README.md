# Cafe Order — Ứng dụng hỗ trợ nhà hàng, quán cà phê quản lý order, tính tiền và phục vụ

Đồ án học phần **Lập trình di động** — Nhóm 14
GVHD: **TS. Trần Xuân Thanh Phúc**

| Thành viên | MSSV |
|---|---|
| Cù Văn Vĩ An | 2001230005 |
| Nguyễn Hữu Thiện | 2001230925 |
| Nguyễn Đức Tài | 2001230770 |

Ứng dụng chạy trên máy tính bảng Android đặt tại quán. Mỗi máy được gán một **vai trò**:

- **Máy gọi món tại bàn**: khách xem và tìm món (không phân biệt dấu), chọn món kèm ghi chú, thanh toán bằng QR (mô phỏng), theo dõi món đã làm xong chưa, mở "Đơn hiện tại" vuốt món sang trái để xin hủy món chưa pha, đổi bàn.
- **Màn hình quầy pha chế**: thấy danh sách món cần làm theo thứ tự chờ, tick xong từng món (bấm nhầm thì hoàn tác), đồng ý hoặc từ chối yêu cầu hủy món. Đồng ý thì món bị trừ khỏi tổng đơn và số phần được trả lại.
- **Quản lý cửa hàng** (chủ quán), 5 tab: Doanh thu, Bàn (bàn đang có khách, *Dọn bàn* để đóng phiên khi khách về), Đơn hàng (đơn theo ngày), Thực đơn (thêm/sửa/ngừng bán/bán lại món), Kho nguyên liệu (xem và thêm nguyên liệu).

Giao diện tiếng Việt, phong cách tối giản: nền kem, chữ nâu espresso, điểm nhấn vàng đồng; tiêu đề Playfair Display, nội dung Be Vietnam Pro. Toàn bộ màu và kiểu chữ nằm trong `lib/theme/app_theme.dart`.

## Công nghệ

```
┌──────────────────────── Máy tính bảng Android ────────────────────────┐
│ Flutter (Dart) + Provider                                             │
│   ├─ shared_preferences : nhớ vai trò + mã bàn của máy                │
│   └─ sqflite (SQLite)   : cache thực đơn, giỏ hàng, lịch sử thanh toán │
└───────────────┬───────────────────────────────────────────────────────┘
                │ HTTP + JSON (package http), hỏi lại mỗi 5 giây
┌───────────────▼──────────────┐      ┌──────────────────────────────┐
│ ASP.NET Core 8 Web API       │─────▶│ SQL Server (LocalDB) CafeDB  │
│ Controllers + EF Core        │ EF   │ 15 bảng, view, stored proc   │
└──────────────────────────────┘      └──────────────────────────────┘
```

## Cấu trúc thư mục

```
.
├── cafe_order_app/          App Flutter (mở thư mục này bằng Android Studio)
│   ├── lib/
│   │   ├── main.dart        Khởi tạo Provider, chọn màn hình theo vai trò
│   │   ├── data/            SQLite: DatabaseHelper + các Repository
│   │   ├── models/          MenuItem, Order, Report (fromJson / toMap)
│   │   ├── providers/       DeviceProvider, CartProvider, MenuProvider
│   │   ├── services/        ApiService (REST), EmailService, PdfService
│   │   ├── screens/         setup / order / kitchen / admin
│   │   ├── widgets/         PaymentPopup, DoiVaiTroButton
│   │   ├── theme/           AppColors, AppText, AppTheme (giao diện toàn app)
│   │   └── utils/money.dart Định dạng tiền Việt (45.000 đ)
│   └── docs/sqlite_schema.sql   Dán vào https://sqliteonline.com để thử
├── backend/
│   ├── DoAnFlutterAPI.sln   Mở bằng Visual Studio
│   ├── DoAnFlutterAPI/      Mã nguồn Web API
│   └── CafeDB_LocalDB.sql   Script tạo CSDL + dữ liệu mẫu
├── bao_cao/                 Báo cáo (.docx/.pdf), slide (.pptx/.pdf), hình minh hoạ
└── docs/
    ├── LO_TRINH_6_GIO.md          Lộ trình 6 giờ đọc hiểu toàn bộ đề tài
    └── LO_TRINH_HOC_THUC_HANH.md  7 buổi thực hành: tự sửa code, có bài tập và đáp án
```

## Chạy demo (Windows + Android Studio)

**Cần cài:** Visual Studio 2022 (workload *ASP.NET and web development*, có kèm SQL Server LocalDB), .NET 8 SDK, Flutter SDK, Android Studio (plugin Flutter + Dart, một máy ảo Android).

1. **Tạo CSDL** (chỉ làm một lần)
   ```
   sqlcmd -S "(localdb)\MSSQLLocalDB" -f 65001 -i backend\CafeDB_LocalDB.sql
   ```
   Hoặc mở file bằng SSMS / Visual Studio (*SQL Server Object Explorer*) rồi Execute.
   `-f 65001` để sqlcmd đọc file theo UTF-8, nếu thiếu thì tiếng Việt bị lỗi font.

   **Đã tạo CSDL từ trước ngày 10/12/2026?** Chạy thêm một lần script nâng cấp cho chức năng hủy món (chạy lại nhiều lần cũng không sao, không mất dữ liệu):
   ```
   sqlcmd -S "(localdb)\MSSQLLocalDB" -d CafeDB -f 65001 -i backend\CapNhat_HuyMon.sql
   ```

2. **Chạy API**
   Mở `backend\DoAnFlutterAPI.sln` → chọn profile **http** → bấm ▶.
   Hoặc dùng lệnh: `cd backend\DoAnFlutterAPI` rồi `dotnet run --launch-profile http`.
   Kiểm tra: mở http://localhost:5049/swagger, gọi thử `GET /api/MenuItems`.

3. **Chạy app**
   Android Studio → *Open* → chọn thư mục `cafe_order_app` → đợi *Pub get* chạy xong → chọn máy ảo → bấm ▶ Run.
   Máy ảo gọi API qua `http://10.0.2.2:5049/api`. Trong máy ảo, `10.0.2.2` chính là máy tính đang chạy API.

**Chạy trên điện thoại thật:** điện thoại và máy tính phải dùng chung Wi-Fi. Chạy:
```
flutter run --dart-define=API_URL=http://<IP-máy-tính>:5049/api
```
API phải lắng nghe trên địa chỉ LAN, ví dụ thêm `--urls http://0.0.0.0:5049`, và tường lửa Windows phải mở cổng 5049.

### Đổi vai trò máy

Bấm nút thoát trên màn hình → nhập mật khẩu **123456**. Hoặc xoá dữ liệu app: *Settings → Apps → Cafe Order → Storage → Clear storage*.

### Gửi hoá đơn qua email (không bắt buộc)

Mặc định app **không** gửi email, vì trong mã nguồn không ghi sẵn tài khoản nào. Muốn bật:

1. Dùng một tài khoản Gmail đã bật xác minh 2 bước. Vào https://myaccount.google.com/apppasswords tạo **mật khẩu ứng dụng** (16 ký tự).
2. Chạy app kèm hai tham số:
   ```
   flutter run --dart-define=SMTP_EMAIL=tenban@gmail.com --dart-define=SMTP_APP_PASSWORD="abcd efgh ijkl mnop"
   ```
   Nếu chạy bằng nút ▶ của Android Studio: *Run → Edit Configurations… → Additional run args* → dán hai tham số `--dart-define` ở trên.
3. Khi thanh toán, nhập email khách vào ô "Email nhận hóa đơn" → hoá đơn HTML được gửi qua SMTP của Gmail.

Không truyền hai tham số thì app chỉ ghi log "Chưa cấu hình SMTP…" và bỏ qua bước email. Đơn hàng, bếp và lịch sử vẫn chạy bình thường. Giải thích chi tiết ở mục 5.6 của [lộ trình](docs/LO_TRINH_6_GIO.md).

## SQLite theo giáo trình

| File | Nội dung |
|---|---|
| `lib/data/database_helper.dart` | Singleton, `openDatabase(version:, onCreate:, onUpgrade:)`, `PRAGMA foreign_keys = ON` |
| `lib/data/menu_cache_repository.dart` | Lưu thực đơn (transaction + batch). Mất mạng vẫn hiện thực đơn |
| `lib/data/cart_repository.dart` | Giỏ hàng: tắt app, mở lại vẫn còn |
| `lib/data/local_order_repository.dart` | Lịch sử thanh toán: transaction, `LEFT JOIN`, `GROUP BY`, `SUM`, `ON DELETE CASCADE` |
| `lib/screens/order/local_history_screen.dart` | Màn hình đọc lịch sử từ SQLite (nút *Lịch sử thanh toán trên máy* trên thanh tiêu đề) |
| `docs/sqlite_schema.sql` | Dán vào https://sqliteonline.com để xem bảng và chạy thử truy vấn |

## Tài liệu

- **[docs/LO_TRINH_6_GIO.md](docs/LO_TRINH_6_GIO.md)**: lộ trình 6 giờ đi qua toàn bộ đề tài, từ CSDL, API, Flutter đến SQLite, kèm các lỗi đã gặp và câu hỏi vấn đáp. **Đọc cái này trước.**
- **[docs/LO_TRINH_HOC_THUC_HANH.md](docs/LO_TRINH_HOC_THUC_HANH.md)**: 7 buổi thực hành cho thành viên nhóm. Mỗi buổi sửa code thật (thêm getter vào Provider, nâng CSDL SQLite lên phiên bản 3, đổi theme…), có gợi ý, đáp án và câu hỏi vấn đáp. Kèm hướng dẫn dùng Git theo nhánh khi làm việc nhóm.
- `bao_cao/`: báo cáo (.docx/.pdf), slide (.pptx/.pdf) và `KichBan_ThuyetTrinh.md` (kịch bản thuyết trình chia vai 2 người thuyết trình + 1 người demo). Hai file `build_report.py` / `build_slides.py` chỉ sinh ra bản đầu tiên (02/12/2026); bản hiện tại đã sửa trực tiếp trên .docx/.pptx, **đừng chạy lại hai script này** kẻo mất phần cập nhật.
