# Lộ trình 6 giờ: hiểu trọn đồ án Cafe Order

> Tài liệu viết theo lời của người trực tiếp làm đồ án từ đầu đến cuối ("mình"). Mỗi giờ gồm ba phần:
> **kiến thức cần nắm**, **code thật trong repo**, **chuyện đã xảy ra khi làm** (lỗi gặp phải và cách gỡ).
> Cuối mỗi giờ có **bài tự kiểm tra**. Trả lời được hết là đủ tự tin đi vấn đáp.
>
> Cách học hiệu quả: mở song song file này với Android Studio (thư mục `cafe_order_app`) và Visual Studio (`backend/DoAnFlutterAPI.sln`). Mỗi khi tài liệu nhắc tới file nào thì mở file đó ra đọc.
>
> Đọc xong một giờ thì làm buổi thực hành tương ứng trong **[Lộ trình học thực hành](LO_TRINH_HOC_THUC_HANH.md)**: tự sửa code, có bài tập và đáp án.

| Giờ | Chủ đề | Mục tiêu |
|---|---|---|
| 0:00 – 0:45 | **Giờ 1a**: Bức tranh tổng thể | Kể lại được đề tài trong 2 phút, vẽ được sơ đồ kiến trúc |
| 0:45 – 1:30 | **Giờ 1b**: Cơ sở dữ liệu SQL Server | Giải thích được từng bảng và vòng đời một đơn hàng trong CSDL |
| 1:30 – 2:30 | **Giờ 2**: Backend ASP.NET Core Web API | Đọc hiểu Controller, EF Core, transaction khi tạo đơn |
| 2:30 – 3:30 | **Giờ 3**: Nền tảng Flutter của app | `main.dart`, Provider, SharedPreferences, điều hướng theo vai trò |
| 3:30 – 4:30 | **Giờ 4**: Gọi API và 3 màn hình chính | Luồng gọi món → thanh toán → bếp → báo món xong → doanh thu |
| 4:30 – 5:30 | **Giờ 5**: SQLite (sqflite), phần bám giáo trình | DatabaseHelper, Repository, onUpgrade, transaction, JOIN |
| 5:30 – 6:00 | **Giờ 6**: Demo, vấn đáp, giới hạn | Kịch bản demo 5 phút và câu hỏi thầy hay hỏi |

---

## GIỜ 1a (0:00 – 0:45): Bức tranh tổng thể

### 1. Bài toán

Mình bắt đầu từ một câu hỏi rất đời thường: *quán cà phê giờ cao điểm hay bị gì?*

- Nhân viên ghi order ra giấy: **nhầm món, mất phiếu**, khách chờ lâu.
- Bếp/pha chế **không biết món nào gọi trước**, phải hét qua lại.
- Khách **không biết món mình đã xong chưa**.
- Chủ quán cuối ngày **ngồi cộng tay** doanh thu.

Giải pháp: đặt **máy tính bảng Android** ở mỗi bàn, ở bếp và ở quầy chủ. Cùng một app nhưng mỗi máy chạy một **vai trò**:

| Vai trò (`role`) | Đặt ở đâu | Làm gì |
|---|---|---|
| `order`: Customer Tablet | Trên bàn khách | Xem thực đơn → chọn món, ghi chú (ít đá…) → quét QR thanh toán → nhận thông báo "món đã xong" |
| `kitchen`: Kitchen Display (KDS) | Quầy pha chế | Danh sách món chờ theo thứ tự thời gian, bấm "xong" từng món |
| `admin`: Admin Dashboard | Chủ quán | Doanh thu theo khoảng ngày, thêm/sửa/xoá món, xem kho nguyên liệu |

### 2. Kiến trúc

```
   [Tablet bàn B01]   [Tablet bếp]   [Tablet admin]        ← cùng 1 app Flutter
          │                │               │
          │  HTTP/JSON (package http), mỗi 5 giây hỏi lại 1 lần (polling)
          ▼                ▼               ▼
   ┌─────────────────────────────────────────────┐
   │  ASP.NET Core 8 Web API  (cổng 5049)        │
   │  Controllers → EF Core → CafeDbContext      │
   └───────────────────────┬─────────────────────┘
                           ▼
   ┌─────────────────────────────────────────────┐
   │  SQL Server (LocalDB)  CSDL CafeDB          │
   └─────────────────────────────────────────────┘

   Trong mỗi tablet còn có:
     SharedPreferences → nhớ "máy này là vai trò gì, bàn nào"
     SQLite (sqflite) → cache thực đơn, giỏ hàng, lịch sử thanh toán
```

**Tại sao cần server mà không chỉ dùng SQLite?** Đây là câu thầy rất hay hỏi.
SQLite là CSDL **nằm trong một máy**. Tablet ở bàn B01 ghi đơn vào SQLite của chính nó thì tablet ở bếp **không thấy được**. Nhiều thiết bị cần dùng chung dữ liệu nên phải có một **server trung tâm**. SQLite giữ đúng vai của nó là **dữ liệu cục bộ**: cache, giỏ hàng, lịch sử trên máy. Đây là mô hình **lai (hybrid)** mà nhóm chọn.

### 3. Vòng đời một đơn hàng

Học thuộc chuỗi này, cả đề tài xoay quanh nó:

```
1. Khách chọn món    → CartProvider (RAM) + bảng cart_items (SQLite)
2. Bấm Thanh toán    → PaymentPopup hiện QR (mô phỏng) → bấm "Xác nhận đã thanh toán"
3. App gọi API       → GET /api/tables → (nếu bàn chưa có phiên) POST /api/tablesessions/open
                     → POST /api/orders
4. Server (1 transaction):  Orders + OrderItems + trừ kho nguyên liệu (StockTransactions)
                            + KitchenQueue + Payments  → COMMIT
5. App               → lưu đơn vào local_orders (SQLite), xoá giỏ, phát tiếng "ting ting"
6. Tablet bếp        → mỗi 5s GET /api/kitchen/queue → thấy món mới
7. Bếp bấm xong      → PUT /api/kitchen/status/{queueId}  body "done"
                       → KitchenQueue.Status = done, OrderItems.ItemStatus = done
                       → nếu MỌI món của đơn đã done → Orders.Status = done
8. Tablet bàn        → mỗi 5s GET /api/orders/{id} → món nào done thì báo SnackBar,
                       tất cả done → hộp thoại "Đồ uống đã sẵn sàng!"
9. Admin             → GET /api/reports/summary?from=&to= → cộng tiền các đơn 'done'
```

### 4. Chuyện đã xảy ra: nhận lại dự án của người khác

Đồ án này mình **kế thừa từ một bạn học khoá trước**, nên việc đầu tiên không phải viết code mà là **khảo sát xem mình đang có gì**:

- Repo backend `DoAn_FlutterAPI` có Web API và `Sql.txt` nhưng **không có app Flutter**. App nằm ở repo khác (`DoAn_FlutterCF`) và **chỉ có thư mục `lib/` và `assets/`**: thiếu `pubspec.yaml`, thiếu `android/`, nên không mở được bằng Android Studio.
  → Mình tạo project mới (`flutter create --org vn.edu.huit --platforms android`), chép `lib/` và `assets/` vào, rồi **đọc từng câu `import`** để dựng lại danh sách package trong `pubspec.yaml` (provider, http, shared_preferences, google_fonts, flutter_animate, audioplayers, mailer, pdf, printing, qr_flutter, intl).
- Báo cáo cũ ghi app viết bằng **React Native + Firebase + Node.js + ZaloPay**, nhưng code thật là **Flutter + ASP.NET + SQL Server**, thanh toán chỉ là **mô phỏng**. Nếu nộp nguyên báo cáo đó thì chỉ cần thầy hỏi một câu là lộ. Bài học: **báo cáo phải mô tả đúng code đang có**.
- Giáo trình của thầy (study.techera.vn/dart-flutter) nhấn mạnh **SharedPreferences và SQLite (sqflite)** với mẫu `DatabaseHelper` + Repository, nhưng app cũ không dùng SQLite chút nào. Nhóm quyết định **giữ backend, bổ sung SQLite ở những chỗ thật sự có ích** (Giờ 5).
- Trong code cũ có **mật khẩu Gmail ghi thẳng vào mã nguồn** và một mật khẩu thoát không phù hợp. Mình đã gỡ và thay (mục 5.6).

### ✅ Tự kiểm tra

1. Kể tên 3 vai trò và việc mỗi vai trò làm.
2. Vì sao không thể chỉ dùng SQLite cho cả hệ thống?
3. Đọc thuộc 9 bước vòng đời đơn hàng ở trên, không nhìn tài liệu.

---

## GIỜ 1b (0:45 – 1:30): Cơ sở dữ liệu SQL Server

File: `backend/CafeDB_LocalDB.sql` (khoảng 1.300 dòng). Mở bằng Visual Studio hoặc SSMS.

### 1. Các nhóm bảng

| Nhóm | Bảng | Ghi chú |
|---|---|---|
| Thiết bị & bàn | `Tables`, `TabletConfig`, `TableSessions` | `TableSessions` = một lượt khách ngồi ở bàn (mở → đóng) |
| Thực đơn | `Categories`, `MenuItems` | `MenuItems.IsAvailable` dùng để **xoá mềm** |
| Kho | `Ingredients`, `ItemIngredients`, `StockTransactions` | `ItemIngredients` là **công thức**: 1 ly cà phê sữa cần bao nhiêu gram cà phê, ml sữa |
| Bán hàng | `Orders`, `OrderItems`, `Payments` | |
| Bếp | `KitchenQueue` | Mỗi món trong đơn là một dòng chờ làm |
| Thống kê | `DailyRevenue`, `PrintLog` | |
| Quản trị | `Admins` | |

Ngoài bảng còn có **index**, **view** (`vw_KitchenQueue`, `vw_TableStatus`, `vw_RevenueThisMonth`, `vw_LowStockIngredients`, `vw_MenuWithStock`) và **stored procedure** (`sp_...`). API hiện tại dùng **EF Core** nên chủ yếu đọc bảng và view trực tiếp; các stored procedure là thiết kế có sẵn, **chưa được gọi**. Nếu thầy hỏi thì cứ trả lời thật như vậy.

### 2. Những điểm thiết kế đáng nói

**a) Snapshot giá và tên trong `OrderItems`**
```sql
ItemName  NVARCHAR(200) NOT NULL,   -- snapshot tên lúc order
UnitPrice DECIMAL(10,2) NOT NULL,   -- snapshot giá lúc order
```
Vì sao không JOIN sang `MenuItems` để lấy giá? Mai chủ quán tăng giá thì **hoá đơn cũ không được đổi theo**. Đây là quy tắc chuẩn của mọi hệ thống bán hàng.

**b) Ràng buộc CHECK cho trạng thái**
```sql
Orders.Status        IN ('preparing','done')
OrderItems.ItemStatus IN ('pending','done')
KitchenQueue.Status   IN ('waiting','done')
Payments.Status       IN ('pending','success','failed')
```
CSDL tự chặn dữ liệu rác, ngay cả khi code bị lỗi.

**c) Xoá mềm (soft delete)**: Admin "xoá" món chỉ đặt `IsAvailable = 0`. Nếu `DELETE` thật thì các `OrderItems` cũ đang tham chiếu món đó (khoá ngoại) sẽ **làm lệnh xoá báo lỗi**, và nếu xoá được thì lịch sử bán hàng cũng hỏng.

**d) `DECIMAL(10,2)` cho tiền**, không dùng `FLOAT`. Kiểu số thực dấu phẩy động làm tròn sai, ví dụ 0.1 + 0.2 ≠ 0.3.

### 3. Chuyện đã xảy ra: tiếng Việt thành dấu "?"

Lần đầu chạy `Sql.txt`, thực đơn hiện **"C? ph? s?a"**. Nguyên nhân: script ghi `'Cà phê sữa'`, **thiếu tiền tố `N`**. Không có `N`, SQL Server coi chuỗi là `VARCHAR` theo bảng mã của máy và làm mất dấu tiếng Việt *trước khi* lưu vào cột `NVARCHAR`.

Cách sửa: viết script tự thêm `N` trước mọi chuỗi, ra file `CafeDB_LocalDB.sql`:
```sql
INSERT INTO Categories(Name) VALUES (N'Cà phê');   -- có N mới đúng
```
Kèm theo phải chạy `sqlcmd ... -f 65001` để sqlcmd **đọc file theo UTF-8**.

Chuyện thứ hai: chuỗi kết nối gốc là `Server=TRUNGPC;User ID=sa;Password=123`, tức là **tên máy của bạn kia**. Trên máy mình thì không có server tên đó. Mình đổi sang **LocalDB**, bản SQL Server nhẹ có sẵn khi cài Visual Studio:
```
Server=(localdb)\MSSQLLocalDB;Database=CafeDB;Trusted_Connection=True;TrustServerCertificate=True
```
`Trusted_Connection=True` nghĩa là đăng nhập bằng tài khoản Windows, không cần user/mật khẩu.

### ✅ Tự kiểm tra (chạy thử trong SSMS)

```sql
-- 1. Top 5 món bán chạy
SELECT TOP 5 ItemName, SUM(Quantity) AS SoLy
FROM OrderItems GROUP BY ItemName ORDER BY SoLy DESC;

-- 2. Đơn nào còn món chưa xong?
SELECT o.OrderId, o.TableCode, COUNT(*) AS ConCho
FROM Orders o JOIN OrderItems i ON i.OrderId = o.OrderId
WHERE i.ItemStatus <> N'done'
GROUP BY o.OrderId, o.TableCode;

-- 3. Nguyên liệu sắp hết
SELECT * FROM vw_LowStockIngredients;
```
Câu hỏi: vì sao `OrderItems` lưu `UnitPrice` mà không lấy từ `MenuItems`? Vì sao xoá món là xoá mềm?

---

## GIỜ 2 (1:30 – 2:30): Backend ASP.NET Core 8 Web API

Thư mục `backend/DoAnFlutterAPI/`:
```
Program.cs                 khởi động: DI, CORS, Swagger
Entities/                  lớp C# ánh xạ bảng (EF Core sinh ra), CafeDbContext
DTOs/                      dữ liệu gửi/nhận qua API (không lộ Entity ra ngoài)
Controllers/               mỗi file một nhóm endpoint
Properties/launchSettings.json   profile "http" → cổng 5049
```

### 1. `Program.cs`: 4 ý chính

```csharp
builder.Services.AddDbContext<CafeDbContext>(o =>
    o.UseSqlServer(builder.Configuration.GetConnectionString("CafeDB")));  // (1) DI
builder.Services.AddCors(... AllowAnyOrigin ...);                           // (2) CORS
builder.Services.AddControllers();                                          // (3) MVC
builder.Services.AddSwaggerGen();                                           // (4) Swagger
```
- **Dependency Injection (DI)**: không ai tự `new CafeDbContext()`. ASP.NET tạo sẵn và "tiêm" vào constructor của Controller:
  ```csharp
  public OrdersController(CafeDbContext context) { _context = context; }
  ```
- Chuỗi kết nối lấy từ `appsettings.json`. Khi chạy ở môi trường Development, `appsettings.Development.json` **ghi đè** lên.
- **Swagger** (http://localhost:5049/swagger) là trang tự sinh để **bấm thử mọi API** mà không cần app.

### 2. Bảng API mà app dùng

| Phương thức | Đường dẫn | Ai gọi | Việc |
|---|---|---|---|
| GET | `/api/menuitems` | Order, Admin | Lấy thực đơn |
| POST/PUT/DELETE | `/api/menuitems/{id}` | Admin | CRUD món (DELETE = xoá mềm) |
| GET | `/api/categories` | Admin | Danh mục |
| GET | `/api/tables` | Setup, Order | Danh sách bàn, kèm `sessionId` đang mở |
| POST | `/api/tablesessions/open` | Order | Mở phiên cho bàn |
| POST | `/api/orders` | Order | **Tạo đơn** (quan trọng nhất) |
| GET | `/api/orders/{id}` | Order | Theo dõi trạng thái từng món |
| GET | `/api/kitchen/queue` | Bếp | Món chưa xong, cũ nhất lên trước |
| PUT | `/api/kitchen/status/{queueId}` | Bếp | Đánh dấu món xong |
| GET | `/api/reports/summary?from=&to=` | Admin | Doanh thu, số đơn, nguyên liệu sắp hết |
| GET | `/api/ingredients` | Admin | Kho |

Mọi API trả cùng một **khuôn** (`DTOs/BaseResponse.cs`):
```json
{ "success": true, "message": "", "data": { ... } }
```
Nhờ vậy phía Flutter luôn đọc `json['success']` và `json['data']` theo cùng một cách.

### 3. Đọc kỹ: `POST /api/orders` (`OrdersController.PostOrder`)

Đây là đoạn code đáng giá nhất của backend. Mở file ra đọc song song:

```csharp
using var transaction = await _context.Database.BeginTransactionAsync();
try {
    // 1. Tạo Order (Status = 'preparing', TotalAmount tạm = 0), Save để có OrderId
    // 2. Với từng món khách gọi:
    //    - lấy MenuItem kèm công thức (Include ItemIngredients → Ingredient)
    //    - tạo OrderItem (snapshot tên + giá)
    //    - với từng nguyên liệu trong công thức:
    //         cần = định lượng × số ly; không đủ → throw "Không đủ nguyên liệu"
    //         trừ kho + ghi StockTransactions (TransType = 'out')
    //    - thêm một dòng KitchenQueue (Status = 'waiting')
    //    - cộng dồn tổng tiền
    // 3. Cập nhật TotalAmount; tạo Payments (Status = 'success')
    await transaction.CommitAsync();
} catch (Exception ex) {
    await transaction.RollbackAsync();      // lỗi ở bất kỳ bước nào → không lưu gì
    return BadRequest(...);
}
```

**Vì sao phải dùng transaction?** Giả sử món thứ 2 hết nguyên liệu. Không có transaction thì món 1 đã bị trừ kho, đơn đã nằm trong bếp, trong khi khách lại nhận báo lỗi, và dữ liệu lệch. Có transaction thì **hoặc tất cả, hoặc không gì cả** (tính **Atomicity** trong ACID).

Chú ý: **tổng tiền do server tự tính** từ `MenuItem.Price`, không tin con số app gửi lên (`totalAmount` trong payload chỉ để tham khảo). Nếu tin số từ client thì người dùng có thể sửa request để trả 1đ.

### 4. Bếp đánh dấu xong (`KitchenController.UpdateStatus`)

```csharp
item.Status = status;                       // KitchenQueue
item.OrderItem.ItemStatus = status;         // đồng bộ OrderItems
await _context.SaveChangesAsync();
// Tất cả món của đơn done → Orders.Status = 'done', CompletedAt = bây giờ
```

#### Chuyện đã xảy ra: doanh thu Admin "đứng yên"

Khi demo, thanh toán 3 đơn xong mà màn Admin vẫn chỉ báo **128.000 đ**, đúng bằng đơn mẫu trong script. Lần theo code thì thấy:
- `ReportsController.GetReportSummary` chỉ cộng các đơn có `Status == "done"`.
- Đơn tạo ra luôn là `"preparing"`, và **không có chỗ nào chuyển sang `"done"`**: bếp chỉ cập nhật `KitchenQueue` và `OrderItems`.

Cách sửa: thêm bước cuối vào `UpdateStatus`. Nếu mọi `OrderItems` của đơn đã `done` thì cập nhật `Orders.Status = "done"`. Kiểm tra lại: bấm xong món cuối của đơn #3 thì doanh thu tăng từ 128.000 lên 163.000 đ.
Bài học: **lần ngược từ con số sai về câu truy vấn sinh ra nó**, rồi hỏi "trạng thái này được ai ghi?".

### 5. Chuyện đã xảy ra khi chạy API

| Hiện tượng | Nguyên nhân | Cách xử lý |
|---|---|---|
| `A network-related error... server was not found` | Chuỗi kết nối trỏ tới máy `TRUNGPC` | Đổi sang `(localdb)\MSSQLLocalDB` |
| `Cannot open database "CafeDB"` | Chưa chạy script tạo CSDL | Chạy `CafeDB_LocalDB.sql` |
| `address already in use` (cổng 5049) | Đã có một API khác đang chạy (cửa sổ cũ) | Tắt tiến trình cũ hoặc dùng cổng khác |
| App gọi được Swagger nhưng app báo lỗi kết nối | Chạy profile `https` (cổng khác) | Chọn profile **http** |

### ✅ Tự kiểm tra (dùng Swagger)

1. Gọi `GET /api/menuitems` và chỉ ra `success`, `data`.
2. Gọi `GET /api/kitchen/queue`, chọn một `queueId`, rồi `PUT /api/kitchen/status/{queueId}` với body `"done"` (có dấu ngoặc kép, vì đây là một chuỗi JSON).
3. Giải thích: nếu bỏ `transaction` trong `PostOrder` thì chuyện gì có thể xảy ra?
4. DI là gì? Vì sao Controller không tự `new CafeDbContext()`?

---

## GIỜ 3 (2:30 – 3:30): Nền tảng Flutter của app

### 1. Cấu trúc `cafe_order_app/lib`

```
main.dart                         điểm vào
providers/   device_provider.dart  vai trò + mã bàn (SharedPreferences)
             cart_provider.dart    giỏ hàng (RAM + SQLite)
             menu_provider.dart    thực đơn dùng chung
models/      menu_item.dart, order.dart, report.dart, api_response.dart
services/    api_service.dart      mọi lời gọi HTTP
             email_service.dart    gửi hoá đơn qua Gmail SMTP
             pdf_service.dart      tạo hoá đơn PDF
data/        database_helper.dart + 3 repository (SQLite) → Giờ 5
screens/     setup/  order/  kitchen/  admin/
widgets/     payment_popup.dart, doi_vai_tro_button.dart
utils/       money.dart            định dạng 45.000 đ
theme/       app_theme.dart        bảng màu, font, theme dùng chung (giao diện)
```
Nguyên tắc chia lớp: **màn hình (screens) không tự viết HTTP hay SQL**. Màn hình gọi `ApiService` hoặc Repository. Như vậy đổi server hay đổi CSDL thì không phải sửa giao diện.

### 2. Kiến thức Dart cần nắm (đều có trong code)

| Khái niệm | Ví dụ trong repo |
|---|---|
| `async` / `await` / `Future` | `Future<void> loadConfig() async { final prefs = await SharedPreferences.getInstance(); ... }` |
| Null safety `?`, `??`, `!` | `prefs.getString('role') ?? ''` (không có thì lấy chuỗi rỗng) |
| `factory` constructor | `MenuItem.fromJson(json)`, `CartItem.fromMap(m)` |
| Getter | `double get totalAmount { ... }` |
| Spread `...` | `Map<int, CartItem> get items => {..._items};` (trả về **bản sao** để bên ngoài không sửa lén) |
| Cascade `..` | `CartProvider()..loadFromDb()` (tạo đối tượng rồi gọi hàm ngay trên nó) |
| Record (Dart 3) | `Future<(List<LocalOrder>, double)>` trong `local_history_screen.dart` |
| Extension | `extension TienViet on num` trong `utils/money.dart` |
| `const String.fromEnvironment` | `ApiService.baseUrl`, `EmailService` (đọc tham số `--dart-define` lúc build) |

### 3. `main.dart`: Provider và điều hướng theo vai trò

```dart
MultiProvider(
  providers: [
    ChangeNotifierProvider(create: (_) => DeviceProvider()..loadConfig()),
    ChangeNotifierProvider(create: (_) => CartProvider()..loadFromDb()),
    ChangeNotifierProxyProvider<CartProvider, MenuProvider>(...),
  ],
  child: MyApp(),
)
...
home: Consumer<DeviceProvider>(builder: (context, device, _) {
  if (!device.isConfigured) return SetupScreen();
  if (device.role == 'order')   return OrderMainScreen();
  if (device.role == 'kitchen') return KitchenScreen();
  if (device.role == 'admin')   return AdminScreen();
  return SetupScreen();
})
```
**Provider vận hành ra sao:**
- `DeviceProvider` là một `ChangeNotifier`. Khi dữ liệu đổi, nó gọi `notifyListeners()`.
- `Consumer<DeviceProvider>` "nghe" provider đó. Mỗi lần có thông báo, `builder` chạy lại và **tự chuyển màn hình**.
- Vì vậy SetupScreen chỉ cần gọi `setConfig('kitchen', '')` là app tự nhảy sang màn bếp, không cần `Navigator.push`.
- Trong code dùng hai cách lấy provider: `context.read<T>()` (lấy ra để gọi hàm, không nghe) và `context.watch<T>()` hoặc `Consumer` (nghe để vẽ lại).

**`ChangeNotifierProxyProvider`**: `MenuProvider` cần tham chiếu tới `CartProvider`. Khi Admin đổi giá một món, giá đó trong giỏ hàng cũng phải đổi theo (`updatePrice`).

### 4. SharedPreferences: `device_provider.dart`

Kiểu lưu trữ **khoá → giá trị** đơn giản, hợp với cấu hình nhỏ:
```dart
await prefs.setString('role', role);          // ghi
_role = prefs.getString('role') ?? '';        // đọc
await prefs.remove('role');                   // xoá (resetConfig)
```
Vì sao vai trò dùng SharedPreferences còn giỏ hàng dùng SQLite? Vai trò chỉ là **1 chuỗi**. Giỏ hàng là **danh sách có cấu trúc**, cần thêm/sửa/xoá từng dòng và có ràng buộc (`quantity > 0`), nên dùng SQLite. (Đây là ý của giáo trình: chọn công cụ lưu trữ theo dạng dữ liệu.)

**Đổi vai trò:** mỗi màn hình có nút ⎋ (biểu tượng logout) ở thanh tiêu đề. Bấm vào, nhập mật khẩu `123456`, rồi `resetConfig()` xoá vai trò đã lưu và `notifyListeners()`. `main.dart` thấy `isConfigured == false` nên quay về SetupScreen.

> Chuyện đã xảy ra: code gốc có sẵn hàm `checkExitPassword` nhưng **không nút nào gọi tới**, nên một khi đã chọn vai trò thì muốn đổi chỉ còn cách xoá dữ liệu app. Mật khẩu gốc lại là một từ không phù hợp. Mình đổi mật khẩu thành `123456`, thêm `resetConfig()` và widget `DoiVaiTroButton` gắn vào cả 3 màn hình.
>
> Lần chạy thử đầu tiên của nút này cho ra **màn hình đỏ**: `A TextEditingController was used after being disposed`. Lý do: mình gọi `ctrl.dispose()` ngay sau `await showDialog(...)`. `showDialog` trả kết quả ngay lúc `Navigator.pop`, nhưng hộp thoại **vẫn còn chạy hiệu ứng đóng** khoảng 200ms, và trong lúc đó `TextField` vẫn dùng controller vừa bị huỷ. Cách sửa: bỏ dòng `dispose()` (controller cục bộ sẽ được thu gom rác), hoặc đưa hộp thoại vào một `StatefulWidget` riêng rồi dispose trong `dispose()` của nó.

### 5. Chuyện đã xảy ra khi build lần đầu (Windows)

| Lỗi | Nguyên nhân | Cách gỡ |
|---|---|---|
| `'C:\Users\Hoang' is not recognized as an internal or external command` | Đường dẫn Flutter SDK / pub cache có **dấu cách** (`C:\Users\Hoang Vinh`). Bản mới của vài package Android (path_provider, shared_preferences) chạy "native assets hook" và hook này không xử lý được dấu cách | Ghim phiên bản cũ hơn trong `pubspec.yaml` → `dependency_overrides` (path_provider_android 2.2.17, shared_preferences_android 2.4.10, path_provider_foundation 2.4.1) |
| `Could not close incremental caches` (Kotlin) | Project nằm ổ **D:**, pub cache nằm ổ **C:**. Bộ biên dịch Kotlin tăng dần không xử lý được hai ổ khác nhau | `android/gradle.properties`: `kotlin.incremental=false` |
| App báo "Mất kết nối" dù API đang chạy | Trong máy ảo, `localhost` là **chính máy ảo** chứ không phải máy tính | Dùng `10.0.2.2`, địa chỉ đặc biệt trỏ về máy tính chủ |
| `CLEARTEXT communication not permitted` | Android 9+ chặn HTTP không mã hoá | `AndroidManifest.xml`: `android:usesCleartextTraffic="true"` và quyền `INTERNET` |

Bài học: **đọc dòng lỗi đầu tiên** có tên file hoặc tên package, đừng đọc dòng cuối ("BUILD FAILED") vì dòng đó không nói gì.

### ✅ Tự kiểm tra

1. Vì sao app tự chuyển sang màn bếp ngay sau khi bấm "Lưu" ở SetupScreen, dù không có `Navigator.push`?
2. Khác nhau giữa `context.read` và `context.watch`?
3. `10.0.2.2` là gì? Chạy trên điện thoại thật thì phải đổi thành gì?
4. Vì sao vai trò lưu bằng SharedPreferences mà giỏ hàng lại lưu bằng SQLite?

---

## GIỜ 4 (3:30 – 4:30): Gọi API và 3 màn hình chính

### 1. `ApiService`: mẫu một lời gọi API

```dart
static const String baseUrl = String.fromEnvironment('API_URL',
    defaultValue: 'http://10.0.2.2:5049/api');

static Future<List<MenuItem>> getMenuItems() async {
  final response = await http.get(Uri.parse('$baseUrl/menuitems'))
                             .timeout(const Duration(seconds: 10));
  if (response.statusCode == 200) {
    final json = jsonDecode(response.body);              // String → Map
    return (json['data'] as List)
        .map((e) => MenuItem.fromJson(e))                 // Map → đối tượng Dart
        .toList();
  }
  throw Exception('...');
}
```
Bốn bước lặp lại ở mọi hàm: **gửi request → kiểm tra statusCode → `jsonDecode` → `fromJson`**.
`timeout` rất quan trọng: không có nó thì khi mất mạng, app có thể **đứng chờ rất lâu**.

### 2. Màn Order (`screens/order/order_main_screen.dart`)

- `initState` gọi `_fetchMenu()` rồi đặt `Timer.periodic(5 giây)` để **tự cập nhật thực đơn**. Admin tắt một món thì vài giây sau bàn khách không còn thấy món đó.
- `dispose()` **bắt buộc** gọi `_menuTimer?.cancel()`. Quên thì timer vẫn chạy sau khi màn hình đã đóng, `setState` trên widget đã huỷ sẽ gây lỗi và rò bộ nhớ.
- Mọi `setState` sau một `await` đều phải kiểm tra `if (mounted)` trước, vì trong lúc chờ mạng thì màn hình có thể đã bị đóng.
- Danh mục món được tách từ danh sách: `items.map((e) => e.categoryName).toSet().toList()`.
- Thêm món → `context.read<CartProvider>().addItemWithQuantity(item, sl, ghiChu)`.

### 3. Thanh toán (`widgets/payment_popup.dart`)

```
QR hiển thị chuỗi 'PAYMENT|B01|93000'   ← mô phỏng, KHÔNG phải QR ngân hàng/ZaloPay thật
Bấm "Xác nhận đã thanh toán" → _handlePaymentSuccess():
  1. ApiService.postOrder(...)          tìm tableId → mở phiên nếu cần → POST /api/orders
  2. LocalOrderRepository().them(...)   lưu lịch sử vào SQLite (try/catch riêng: lỗi SQLite
                                        KHÔNG được làm hỏng một đơn đã thanh toán thành công)
  3. EmailService.sendInvoiceEmail()    chỉ khi có nhập email (không chờ kết quả)
  4. phát âm thanh tingting.mp3
  5. cart.clearCart()                   xoá giỏ (cả RAM lẫn SQLite)
  6. Navigator.pop(createdOrder)        trả đơn về cho màn Order để theo dõi
```
Câu hỏi hay gặp: *Tại sao thanh toán là mô phỏng?* Tích hợp ZaloPay hay VNPay thật cần **tài khoản merchant, khoá bí mật, server có HTTPS công khai để nhận callback**, những thứ vượt phạm vi môn học. Nhóm mô phỏng đúng **vị trí** của bước thanh toán trong luồng: bảng `Payments` và trường `ZaloPayOrderId` đã sẵn sàng để nối cổng thật sau này.

### 4. Theo dõi món xong: polling

Sau khi thanh toán, `_startTrackingOrder(orderId)` đặt một timer 5 giây gọi `GET /api/orders/{id}`:
- món nào vừa chuyển `itemStatus == 'done'` → SnackBar "… đã pha xong" kèm tiếng ting;
- **tất cả** món đã done → huỷ timer, hiện hộp thoại "Đồ uống đã sẵn sàng!".

**Polling vs WebSocket/SignalR.** Polling là cứ 5 giây **hỏi** server một lần. Cách này đơn giản và dễ hiểu, nhưng tốn request và có độ trễ tối đa 5 giây. Cách tốt hơn là **đẩy** (push) qua WebSocket/SignalR: server báo ngay khi có thay đổi. Đây là hướng phát triển nên nêu trong báo cáo.

### 5. Màn Bếp (`screens/kitchen/kitchen_screen.dart`)

- Timer 5 giây gọi `GET /api/kitchen/queue`. Server đã lọc `Status != 'done'` và **sắp xếp theo `OrderedAt`**, nên ai gọi trước được làm trước (FIFO).
- Món được gom theo **đơn** (`GridView`, mỗi thẻ là một đơn có ghi số bàn). Chạm thẻ để mở chi tiết, bấm xong từng món → `PUT /api/kitchen/status/{queueId}` → lần làm mới sau món đó biến mất.

### 6. Màn Admin (`screens/admin/admin_screen.dart`)

`DefaultTabController` có 3 tab:
- **Revenue**: `showDateRangePicker` chọn khoảng ngày → `GET /api/reports/summary` → hiện tổng doanh thu, số đơn, số nguyên liệu sắp hết.
- **Menu CRUD**: thêm/sửa (POST/PUT) và xoá (DELETE = xoá mềm). Sau khi sửa, `MenuProvider.updateItemLocally()` cập nhật danh sách ngay, không đợi tải lại.
- **Inventory**: `GET /api/ingredients`.

### 7. Chuyện đã xảy ra ở tầng giao diện

| Hiện tượng | Nguyên nhân | Cách sửa |
|---|---|---|
| Giá hiện `$45000.00` | Code gốc viết `\$${price.toStringAsFixed(2)}` (kiểu đô la) | Viết `utils/money.dart`, dùng `NumberFormat` với locale `vi_VN` → `45.000 đ` |
| `NoSuchMethodError: 'vnd'` | Gọi extension `.vnd` trên biến kiểu `dynamic`. **Extension không hoạt động với `dynamic`**, vì Dart chỉ tìm extension theo kiểu tĩnh | Thêm hàm thường `formatVnd(dynamic x)` |
| Màn hình đỏ vì assertion của `audioplayers` khi phát tiếng | Phiên bản mới đòi `options` là **Set** `{...}` chứ không phải List `[...]`, và category phải là `playAndRecord` khi có `defaultToSpeaker` | Sửa `AudioContextIOS(category: playAndRecord, options: const {...})` |
| Nội dung bị tai thỏ/thanh trạng thái che | Thiếu `SafeArea` | Bọc `body` bằng `SafeArea` |

### ✅ Tự kiểm tra

1. Kể 6 bước của `_handlePaymentSuccess` theo đúng thứ tự. Vì sao bước lưu SQLite có `try/catch` riêng?
2. Vì sao phải `cancel()` timer trong `dispose()`?
3. Polling khác WebSocket thế nào? Ưu và nhược điểm của mỗi cách?
4. Tại sao server tự tính tổng tiền thay vì dùng `totalAmount` app gửi lên?

---

## GIỜ 5 (4:30 – 5:30): SQLite (sqflite), phần bám giáo trình

Đây là phần **thầy chú ý nhất** vì đúng nội dung môn học. Phải nói được *vì sao* dùng SQLite ở từng chỗ.

### 1. Ba công dụng của SQLite trong app

| Bảng | Dùng để | Nếu không có SQLite thì |
|---|---|---|
| `menu_cache` | Lưu bản sao thực đơn mỗi lần tải thành công | Mất mạng → màn hình trống |
| `cart_items` | Lưu giỏ hàng mỗi lần thêm/sửa/xoá | Tablet sập nguồn → khách phải chọn lại từ đầu |
| `local_orders` + `local_order_items` | Lịch sử thanh toán trên chính máy này | Muốn xem lại phải gọi server |

### 2. `data/database_helper.dart`: mẫu Singleton

```dart
class DatabaseHelper {
  DatabaseHelper._();                          // constructor private: bên ngoài không new được
  static final instance = DatabaseHelper._();  // đối tượng duy nhất

  static const tenFile = 'cafe_order.db';
  static const phienBan = 2;                   // TĂNG mỗi lần đổi cấu trúc bảng

  Future<Database>? _dangMo;
  Future<Database> get database => _dangMo ??= _mo()...;   // mở đúng 1 lần

  Future<Database> _mo() async => openDatabase(
    join(await getDatabasesPath(), tenFile),
    version: phienBan,
    onCreate: _taoMoi,            // máy chưa có file .db → tạo mọi bảng
    onUpgrade: _nangCap,          // máy có .db phiên bản cũ → chỉ thêm phần mới
    onOpen: (db) => db.execute('PRAGMA foreign_keys = ON'),
  );
}
```
**Vì sao dùng singleton?** Mở CSDL nhiều lần cùng lúc dễ gây lỗi `database is locked` và tốn tài nguyên. Cả app dùng chung một kết nối.

**Vì sao lưu `Future<Database>` mà không lưu `Database`?** Nếu hai nơi gọi `database` *cùng lúc* trước khi mở xong, cả hai sẽ nhận chung một `Future` nên CSDL không bị mở hai lần. Nếu mở lỗi thì `_dangMo = null` để lần sau thử lại.

### 3. `onUpgrade`: chuyện thật khi thêm tính năng lịch sử

Bản đầu (`phienBan = 1`) chỉ có `menu_cache` và `cart_items`, và đã được cài lên máy ảo để dùng thử. Tính năng lịch sử làm sau, cần thêm hai bảng `local_orders`, `local_order_items`. Đây là cái bẫy kinh điển: nếu chỉ thêm `CREATE TABLE` vào `onCreate` rồi chạy lại, app sẽ báo:
```
DatabaseException(no such table: local_orders)
```
Lý do: **`onCreate` chỉ chạy khi file `.db` chưa tồn tại**. Máy ảo đã có file từ bản 1 nên `onCreate` không chạy lại.

Cách đúng (chính là cách giáo trình dạy):
```dart
static const phienBan = 2;                         // tăng version

Future<void> _taoMoi(Database db, int v) async {   // máy mới: tạo đủ cả bản 1 + bản 2
  await _taoBanMot(db);
  await _lenBan2(db);
}

Future<void> _nangCap(Database db, int banCu, int banMoi) async {
  if (banCu < 2) await _lenBan2(db);               // máy cũ: chỉ thêm phần của bản 2
  // sau này: if (banCu < 3) await _lenBan3(db);
}
```
Vì sao không xoá app rồi cài lại cho nhanh? Ngoài đời, máy của khách đang có **dữ liệu thật**. Xoá đi là mất giỏ hàng và lịch sử của họ. `onUpgrade` giữ lại dữ liệu cũ.

### 4. Repository: mỗi bảng (hoặc nhóm bảng) một lớp

**`cart_repository.dart`**
```dart
Future<void> luu(CartItem item) async =>
  (await _db).insert('cart_items', item.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace);   // có rồi thì ghi đè = "upsert"
```

**`cart_provider.dart`: ghi đồng thời (write-through)**
Giỏ hàng nằm trong RAM (`Map<int, CartItem>`) để giao diện phản hồi tức thì. Mỗi lần thay đổi thì gọi `_luu(id)` để ghi xuống SQLite. Lúc mở app, `CartProvider()..loadFromDb()` đọc lại.
> Kiểm chứng: thêm 3 món (93.000 đ) → *Force stop* app → mở lại → giỏ vẫn còn đủ 93.000 đ.

**`menu_cache_repository.dart`: transaction + batch**
```dart
await db.transaction((txn) async {
  final batch = txn.batch();
  batch.delete('menu_cache');
  for (final m in items) batch.insert('menu_cache', m.toMap()..['cached_at'] = now);
  await batch.commit(noResult: true);
});
```
`batch` gom 30 lệnh insert thành **một lần gửi** nên nhanh hơn hẳn. `transaction` bảo đảm không bao giờ còn lại một thực đơn bị **xoá dở mà chưa chèn xong**.
Trong `_fetchMenu`: thành công thì lưu cache. Thất bại và đang chưa có gì để hiện thì đọc cache và báo "Đang ngoại tuyến — hiển thị thực đơn đã lưu trên máy".

**`local_order_repository.dart`: SQL đầy đủ nhất**
```sql
-- Danh sách đơn + tổng số món: LEFT JOIN + GROUP BY + SUM
SELECT o.*, COALESCE(SUM(i.quantity), 0) AS so_mon
FROM local_orders o
LEFT JOIN local_order_items i ON i.local_order_id = o.id
GROUP BY o.id
ORDER BY o.created_at DESC;

-- Doanh thu hôm nay trên máy: tham số ? chống SQL injection
SELECT COALESCE(SUM(total), 0) AS tong FROM local_orders
WHERE created_at >= ? AND created_at < ?;
```
- **LEFT JOIN** (không phải JOIN thường): đơn chưa có dòng món nào vẫn hiện, với `so_mon = 0`.
- **`COALESCE`**: `SUM` của tập rỗng là `NULL`, đổi thành 0.
- **Ngày giờ lưu dạng `INTEGER`** (millisecondsSinceEpoch). SQLite không có kiểu DATETIME riêng; lưu số giúp so sánh và sắp xếp nhanh, đúng tuyệt đối.
- **`ON DELETE CASCADE`** + `PRAGMA foreign_keys = ON`: xoá một đơn thì các món của nó tự xoá theo. **SQLite mặc định TẮT khoá ngoại**; thiếu dòng PRAGMA thì CASCADE không có tác dụng và để lại "món mồ côi".
- Hàm `them(...)` chạy trong `transaction`: lưu đơn rồi lưu từng món; lỗi giữa chừng thì không còn đơn thiếu món.

### 5. `local_history_screen.dart`: hiển thị dữ liệu SQLite

- `FutureBuilder<(List<LocalOrder>, double)>`: chờ đọc **cả** danh sách **và** doanh thu hôm nay. Kiểu record `(a, b)` của Dart 3 cho phép trả hai giá trị một lúc.
- `Dismissible` vuốt trái để xoá, có `confirmDismiss` hỏi lại trước khi xoá.
- Chạm vào đơn → `showModalBottomSheet` hiện chi tiết (`layMon`).

> Chuyện đã xảy ra: bản đầu viết `setState(() => _duLieu = _tai());`. Khi vuốt xoá thì màn hình đỏ báo **"setState() callback argument returned a Future"**. Lý do: hàm mũi tên `=>` **trả về giá trị của phép gán**, mà giá trị đó là một `Future`. Flutter cấm callback của `setState` trả về Future. Sửa thành thân hàm có ngoặc `{ _duLieu = _tai(); }`.

### 6. Gửi email hoá đơn: chạy như thế nào?

`services/email_service.dart` dùng package `mailer` gửi qua **SMTP của Gmail**, tức là app tự đăng nhập Gmail như một chương trình gửi thư.

Code gốc có dòng:
```dart
static const String _senderEmail = 'xxx@gmail.com';
static const String _appPassword = 'xxxx xxxx xxxx xxxx';   // mật khẩu ứng dụng Gmail THẬT
```
Ghi thẳng mật khẩu vào mã nguồn rồi đưa lên GitHub thì **ai đọc repo cũng gửi thư được bằng tài khoản đó**. Đây là lỗi bảo mật kinh điển ("hard-coded secret"). Mình đổi sang:
```dart
static const String _senderEmail = String.fromEnvironment('SMTP_EMAIL');
static const String _appPassword = String.fromEnvironment('SMTP_APP_PASSWORD');
static bool get daCauHinh => _senderEmail.isNotEmpty && _appPassword.isNotEmpty;
```
`String.fromEnvironment` đọc giá trị **truyền vào lúc build** bằng cờ `--dart-define`. Mã nguồn không chứa bí mật nào.

**Muốn bật gửi email khi demo:**
1. Dùng Gmail của nhóm, bật **Xác minh 2 bước**.
2. Vào https://myaccount.google.com/apppasswords → tạo mật khẩu ứng dụng (16 ký tự). Mật khẩu này khác mật khẩu đăng nhập Gmail.
3. Android Studio → *Run → Edit Configurations… → Additional run args*:
   ```
   --dart-define=SMTP_EMAIL=nhom14@gmail.com --dart-define=SMTP_APP_PASSWORD="abcd efgh ijkl mnop"
   ```
   (hoặc chạy lệnh `flutter run` với hai cờ đó)
4. Lúc thanh toán, nhập email khách → hộp thư nhận được hoá đơn HTML.

**Không cấu hình** thì `sendInvoiceEmail` ném lỗi "Chưa cấu hình SMTP…". `payment_popup.dart` gọi hàm này với `.catchError(...)` và **không `await`**, nên lỗi chỉ in ra log. Đơn vẫn lên bếp và thanh toán vẫn báo thành công. Khi demo không cần email thì cứ để trống ô email.

### 7. Thực hành trên sqliteonline.com

1. Mở https://sqliteonline.com → chọn **SQLite** ở cột trái.
2. Dán toàn bộ `cafe_order_app/docs/sqlite_schema.sql` → **Run**.
3. Thử: xoá một đơn trong `local_orders` rồi `SELECT` lại `local_order_items`. Các món của đơn đó đã biến mất (CASCADE, vì file có `PRAGMA foreign_keys = ON`).
4. Thử chèn `quantity = 0` vào `cart_items` → bị **CHECK** chặn.

### ✅ Tự kiểm tra

1. `onCreate` và `onUpgrade` chạy khi nào? Muốn thêm bảng mới thì phải làm những gì?
2. Vì sao cần `PRAGMA foreign_keys = ON`?
3. Vì sao dùng `LEFT JOIN` mà không dùng `JOIN`? `COALESCE` để làm gì?
4. `ConflictAlgorithm.replace` có tác dụng gì trong `cart_repository`?
5. Ngắt API rồi mở app: điều gì xảy ra và đoạn code nào xử lý?
6. Giải thích cơ chế `--dart-define` và vì sao không ghi mật khẩu vào code.

---

## GIỜ 6 (5:30 – 6:00): Demo, vấn đáp, giới hạn

### 1. Chuẩn bị trước giờ demo (làm trước 15 phút)

- [ ] Visual Studio: chạy API (profile **http**) → mở http://localhost:5049/swagger thấy trang Swagger.
- [ ] Android Studio: mở `cafe_order_app`, bật máy ảo, bấm ▶.
- [ ] Muốn demo từ đầu: *Settings → Apps → Cafe Order → Clear storage* (hoặc dùng nút đổi vai trò, mật khẩu 123456).

### 2. Kịch bản demo 5 phút

1. **Setup**: chọn *Customer Tablet*, chọn bàn B01. (Nói: "vai trò lưu bằng SharedPreferences".)
2. **Gọi món**: chọn 2–3 món, ghi chú "ít đá". Mở giỏ, chỉ tổng tiền.
3. **Chứng minh SQLite giỏ hàng**: vuốt tắt hẳn app rồi mở lại, giỏ vẫn còn.
4. **Thanh toán**: QR hiện → "Xác nhận đã thanh toán" → tiếng ting, giỏ trống.
5. **Lịch sử SQLite**: bấm biểu tượng 🧾 → đơn vừa trả + doanh thu hôm nay. Vuốt xoá thử một đơn cũ.
6. **Bếp**: nút ⎋ → mật khẩu 123456 → chọn *Kitchen Display* → thấy món của B01 → bấm xong.
   (Hoặc dùng Swagger `PUT /api/kitchen/status/{id}` để vẫn giữ máy ảo ở màn bàn và thấy thông báo "Đồ uống đã sẵn sàng!".)
7. **Admin**: đổi vai trò → *Admin* → Revenue, chọn hôm nay → doanh thu đã tăng.
8. **Offline**: dừng API trong Visual Studio → đổi lại về vai trò bàn → thực đơn vẫn hiện từ SQLite, có thông báo "Đang ngoại tuyến".

### 3. Câu hỏi vấn đáp thường gặp

| Câu hỏi | Ý trả lời |
|---|---|
| Tại sao chọn Flutter? | Một mã nguồn chạy Android/iOS; hot reload; widget phong phú; là nội dung môn học |
| Provider là gì? | Quản lý trạng thái dùng `ChangeNotifier` + `notifyListeners`; widget nghe bằng `Consumer`/`watch` |
| SharedPreferences khác SQLite thế nào? | Key-value cho cấu hình nhỏ ↔ CSDL quan hệ cho dữ liệu có cấu trúc, cần truy vấn và ràng buộc |
| SQLite trong app để làm gì? | Cache thực đơn (offline), giữ giỏ hàng, lịch sử thanh toán trên máy |
| onUpgrade dùng khi nào? | Khi tăng `version` để đổi cấu trúc mà không mất dữ liệu cũ |
| Transaction là gì, dùng ở đâu? | Một nhóm lệnh "tất cả hoặc không gì"; dùng ở `PostOrder` (server) và `them`, `luuTatCa` (SQLite) |
| Vì sao app không kết nối thẳng SQL Server? | Lộ chuỗi kết nối/mật khẩu CSDL trong app; không kiểm soát được nghiệp vụ; API là lớp trung gian an toàn |
| Các máy đồng bộ dữ liệu bằng cách nào? | Mọi máy dùng chung API/SQL Server; app hỏi lại mỗi 5 giây (polling) |
| Mất mạng thì sao? | Vẫn xem thực đơn (cache) và giữ giỏ; **không** đặt được đơn vì đơn phải lên server cho bếp thấy |
| Bảo mật? | Đã gỡ mật khẩu Gmail khỏi code (`--dart-define`); vai trò có mật khẩu; tổng tiền do server tính |
| 10.0.2.2 là gì? | Địa chỉ máy ảo Android dùng để gọi về máy tính chủ |

### 4. Giới hạn: nói thật, kèm hướng phát triển

| Giới hạn | Hướng phát triển |
|---|---|
| Thanh toán QR là **mô phỏng** | Tích hợp ZaloPay/VNPay sandbox + callback |
| Polling 5 giây | SignalR/WebSocket để đẩy thông báo tức thì |
| API **chưa có xác thực** (ai biết địa chỉ cũng gọi được); Admin không đăng nhập | JWT, phân quyền theo vai trò; dùng `sp_Admin_Login` sẵn có |
| Mật khẩu đổi vai trò cố định `123456` trong code | Lưu mã PIN đã băm, cho Admin đổi |
| Thông báo món xong so theo `menuItemId`, nên nếu một đơn có hai dòng cùng món thì chỉ báo một lần | So theo `orderItemId` |
| Nhiều stored procedure trong CSDL chưa được API dùng | Chuẩn hoá: hoặc dùng EF hoặc dùng SP, không để thừa |
| Mất mạng thì không đặt món được | Hàng đợi đơn offline trong SQLite, có mạng thì gửi |

---

## Phụ lục A: Bảng tra lỗi nhanh

| Lỗi / hiện tượng | Xem |
|---|---|
| Tiếng Việt thành "?" | Giờ 1b mục 3 |
| API không kết nối CSDL / cổng bận | Giờ 2 mục 5 |
| Doanh thu không tăng | Giờ 2 mục 4 |
| Build lỗi dấu cách trong đường dẫn / Kotlin cache | Giờ 3 mục 5 |
| App báo mất kết nối dù API chạy | Giờ 3 mục 5 (`10.0.2.2`, cleartext) |
| `$45000.00`, `NoSuchMethodError: vnd`, lỗi audio | Giờ 4 mục 7 |
| `no such table` sau khi thêm bảng | Giờ 5 mục 3 |
| `setState() callback argument returned a Future` | Giờ 5 mục 5 |
| Email không gửi | Giờ 5 mục 6 |

## Phụ lục B: Bảng thuật ngữ

| Thuật ngữ | Nghĩa ngắn |
|---|---|
| REST API | Giao tiếp qua HTTP: GET đọc, POST tạo, PUT sửa, DELETE xoá; dữ liệu JSON |
| DTO | Data Transfer Object: lớp chỉ dùng để gửi/nhận dữ liệu qua API |
| EF Core | Thư viện ORM của .NET: thao tác CSDL bằng lớp C# thay vì viết SQL |
| DI | Dependency Injection: framework tạo và "tiêm" đối tượng cần dùng |
| CORS | Cơ chế cho phép trang web ở domain khác gọi API (không ảnh hưởng app mobile) |
| ChangeNotifier | Lớp của Flutter có `notifyListeners()` để báo giao diện vẽ lại |
| Singleton | Lớp chỉ có đúng một đối tượng trong toàn chương trình |
| Repository | Lớp gom mọi thao tác dữ liệu của một bảng, tách khỏi giao diện |
| Transaction | Nhóm lệnh hoặc thành công hết, hoặc huỷ hết |
| CASCADE | Xoá cha thì con tự xoá theo |
| Polling | Định kỳ hỏi server xem có gì mới |
| Soft delete | Đánh dấu "không dùng" thay vì xoá dòng |
