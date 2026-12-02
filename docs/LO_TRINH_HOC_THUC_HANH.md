# Lộ trình học thực hành: tự tay sửa code để hiểu đề tài

> Dành cho thành viên Nhóm 14. Đọc xong [Lộ trình 6 giờ](LO_TRINH_6_GIO.md) là **nghe giảng**: biết app làm gì, code nằm đâu.
> File này là **giờ thực hành**: mỗi buổi bạn tự sửa code thật, chạy lên máy ảo, thấy kết quả, rồi tự trả lời câu hỏi vấn đáp.
> Học xong 7 buổi, thầy hỏi chỗ nào bạn cũng chỉ được dòng code đó và giải thích được vì sao viết vậy.

## Cách học

| | |
|---|---|
| **Thời lượng** | 7 buổi, mỗi buổi 1 – 1,5 giờ. Có thể gộp 2 buổi một ngày. |
| **Thứ tự** | Đọc phần giờ tương ứng trong Lộ trình 6 giờ trước, rồi làm buổi ở đây. |
| **Nơi làm bài** | Luôn làm trên **nhánh riêng** (Buổi 0 hướng dẫn). Không đẩy bài tập lên `main`. |
| **Đáp án** | Nằm trong các khối ▸ *Đáp án* có thể bấm mở. **Tự làm ít nhất 10 phút rồi mới mở.** |
| **Bí quá** | Hỏi Claude kèm đoạn code và lỗi đang gặp, hoặc gửi bài làm để được chấm. |
| **Cuối buổi** | Đánh dấu ☑ vào mục *Mang về* của buổi đó. Chưa tick đủ thì chưa sang buổi sau. |

Bảng tiến độ (chép vào sổ, tick dần):

| Buổi | Chủ đề | Liên quan Lộ trình 6 giờ | Xong |
|---|---|---|---|
| 0 | Cài đặt, chạy được cả hệ thống, Git làm việc nhóm | Giờ 1a, README | ☐ |
| 1 | Lần theo "một ly cà phê" từ lúc chạm đến doanh thu | Giờ 1a, 2 | ☐ |
| 2 | Dart và Flutter qua chính code của app | Giờ 3 | ☐ |
| 3 | Provider và SharedPreferences | Giờ 3 | ☐ |
| 4 | SQLite (sqflite): phần trọng tâm của giáo trình | Giờ 5 | ☐ |
| 5 | Gọi API và backend ASP.NET Core | Giờ 2, 4 | ☐ |
| 6 | Giao diện (theme), tập demo và vấn đáp | Giờ 6 | ☐ |

---

## Buổi 0: Chạy được cả hệ thống và làm việc nhóm với Git

**Mục tiêu:** trên máy *của bạn* chạy được API, CSDL và app; biết lấy code mới và đẩy bài làm mà không giẫm chân người khác.

### 0.1. Lấy code về

```bash
git clone https://github.com/xanirelioss/DoAn_CafeOrder_Nhom14.git
cd DoAn_CafeOrder_Nhom14
```

Sau đó làm đúng 3 bước trong phần **Chạy demo** của [README](../README.md): tạo CSDL → chạy API → chạy app.

**Kiểm tra đã xong:**
- Mở http://localhost:5049/swagger, gọi `GET /api/MenuItems` thấy danh sách món có dấu tiếng Việt đúng.
- Trên máy ảo, chọn **Máy gọi món tại bàn** → chọn bàn → thấy thực đơn.

Nếu tiếng Việt hiện thành `?` → bạn quên `-f 65001` khi chạy sqlcmd (xem Lộ trình 6 giờ, Giờ 1b mục 3).
Nếu app quay mãi không có món → API chưa chạy hoặc chạy sai cổng (phải là **5049**, profile **http**).

### 0.2. Git cho nhóm: 5 lệnh là đủ

```bash
git pull                          # 1. Đầu mỗi buổi: lấy code mới nhất của nhóm
git switch -c hoc/ten-ban         # 2. Tạo nhánh riêng để làm bài (chỉ làm 1 lần)
git add <file đã sửa>             # 3. Chọn file muốn lưu (KHÔNG dùng "git add ." bừa bãi)
git commit -m "Buổi 3: thêm getter tongSoLuong"   # 4. Lưu lại một mốc
git push -u origin hoc/ten-ban    # 5. Đẩy nhánh của bạn lên GitHub
```

Quy ước nhóm:
- `main` là bản **nộp và demo được**. Chỉ đưa vào `main` những sửa đổi cả nhóm đã thống nhất.
- Thư mục `bin/`, `obj/`, `build/`, `.dart_tool/` đã nằm trong `.gitignore`. Nếu `git status` vẫn liệt kê hàng trăm file trong đó, đừng commit, hỏi lại.
- Muốn bỏ hết thay đổi chưa commit trên một file: `git restore <file>`.

### 0.3. Bài tập

**BT 0.1.** Chạy `git log --oneline` và cho biết commit nào đã sửa lỗi "doanh thu không tăng". Mở commit đó ra xem (`git show <mã>`): đã sửa ở file nào?

<details><summary>▸ Đáp án</summary>

Commit `580cda2` ("Giao diện tiếng Việt…; sửa doanh thu và nút đổi vai trò"). Phần sửa doanh thu nằm ở `backend/DoAnFlutterAPI/Controllers/KitchenController.cs`, hàm `UpdateStatus`: khi mọi món của đơn đã `done` thì đơn cũng chuyển `Status = "done"`. Buổi 5 sẽ mổ xẻ kỹ.
</details>

### ☑ Mang về
- [ ] Chạy được Swagger và app trên máy mình.
- [ ] Đã có nhánh `hoc/<tên>` và push được lên GitHub.

---

## Buổi 1: Lần theo "một ly cà phê"

**Mục tiêu:** biết chính xác một thao tác của khách đi qua những file nào. Đây là câu thầy hay hỏi nhất: *"Em bấm nút này thì chuyện gì xảy ra?"*

### 1.1. Chơi thử với 3 vai trò

Mở **2 máy ảo** (hoặc 1 máy ảo, đổi vai trò bằng nút thoát + mật khẩu `123456`):

1. Máy A là **Máy gọi món tại bàn**, bàn B01: thêm 2 Cà phê sữa đá, thanh toán, bấm **Xác nhận đã thanh toán**.
2. Máy B là **Màn hình quầy pha chế**: thấy món của B01 sau tối đa 5 giây, tick xong từng món, bấm **Hoàn tất**.
3. Quay lại máy A: hiện thông báo món đã sẵn sàng.
4. Đổi sang **Quản lý cửa hàng**: tab Doanh thu đã cộng thêm tiền đơn vừa rồi.

### 1.2. Bài tập: vẽ đường đi

**BT 1.1.** Mở code và điền tên **file + hàm** cho từng bước. Gợi ý: dùng *Ctrl+Shift+F* trong VS Code / Android Studio để tìm chữ hiển thị trên màn hình, ví dụ tìm `"Xác nhận đã thanh toán"`.

| # | Việc xảy ra | File / hàm |
|---|---|---|
| 1 | Bấm thêm món vào giỏ | ? |
| 2 | Giỏ hàng được ghi xuống SQLite | ? |
| 3 | Bấm xác nhận thanh toán | ? |
| 4 | App gửi đơn lên server | ? |
| 5 | Server lưu đơn, tạo hàng đợi bếp | ? |
| 6 | Quầy pha chế tự thấy món mới | ? |
| 7 | Pha chế bấm xong món | ? |
| 8 | Máy ở bàn biết món đã xong | ? |
| 9 | Doanh thu được tính | ? |

<details><summary>▸ Đáp án</summary>

| # | File / hàm |
|---|---|
| 1 | `screens/order/order_main_screen.dart` → gọi `CartProvider.addItemWithQuantity` (`providers/cart_provider.dart`) |
| 2 | `CartProvider._luu` → `CartRepository.luu` (`data/cart_repository.dart`), `insert` với `ConflictAlgorithm.replace` |
| 3 | `widgets/payment_popup.dart` → `_handlePaymentSuccess` |
| 4 | `ApiService.postOrder` (`services/api_service.dart`): mở phiên bàn (`tablesessions/open`) rồi `POST /api/orders` |
| 5 | `backend/.../Controllers/OrdersController.cs` → `PostOrder` |
| 6 | `screens/kitchen/kitchen_screen.dart`: `Timer.periodic(5 giây)` gọi `ApiService.getKitchenQueue` → `GET /api/kitchen/queue` |
| 7 | `ApiService.updateKitchenStatus` → `KitchenController.UpdateStatus` (`PUT /api/kitchen/status/{queueId}`) |
| 8 | `order_main_screen.dart` → `_startTrackingOrder`: cứ 5 giây gọi `ApiService.getOrder`, món nào `itemStatus == 'done'` thì báo |
| 9 | `ReportsController.GetReportSummary`: chỉ cộng các đơn có `Status == "done"` |

Thêm một nhánh phụ ở bước 3: sau khi server nhận đơn, `payment_popup.dart` lưu đơn vào SQLite bằng `LocalOrderRepository().them(...)`, phát tiếng "ting ting", xoá giỏ (`cart.clearCart()`).
</details>

**BT 1.2.** App không dùng WebSocket hay thông báo đẩy. Vậy bằng cách nào quầy pha chế "biết" có món mới? Nhược điểm của cách này là gì?

<details><summary>▸ Đáp án</summary>

Dùng **polling**: cứ 5 giây hỏi lại server một lần (`Timer.periodic`). Ưu điểm: đơn giản, server không cần gì thêm. Nhược điểm: chậm tối đa 5 giây, và tốn request kể cả khi không có gì mới. Hướng phát triển: SignalR (WebSocket của ASP.NET Core).
</details>

### ☑ Mang về
- [ ] Nói được 9 bước ở trên mà không cần nhìn bảng.
- [ ] Giải thích được "polling" bằng một câu.

---

## Buổi 2: Dart và Flutter qua chính code của app

**Mục tiêu:** đọc code không bị vấp cú pháp. Không học lý thuyết rời rạc. Mỗi khái niệm đều chỉ ra chỗ nó nằm trong app.

### 2.1. Bảng tra khái niệm

| Khái niệm | Xem ở đâu | Ý chính |
|---|---|---|
| `StatelessWidget` / `StatefulWidget` | `DoiVaiTroButton` / `LocalHistoryScreen` | Có dữ liệu thay đổi theo thời gian thì dùng Stateful + `setState` |
| `async` / `await` / `Future` | mọi hàm trong `ApiService`, các Repository | Việc tốn thời gian (mạng, đĩa) trả về `Future`, `await` để đợi |
| Null safety `?`, `!`, `??` | `prefs.getString('role') ?? ''` trong `DeviceProvider` | Không có giá trị thì lấy chuỗi rỗng |
| `factory ... fromMap` / `toMap` | `CartItem`, `LocalOrder` | Đổi qua lại giữa object Dart và một dòng SQLite |
| `extension` | `utils/money.dart` (`TienViet`) | "Gắn thêm" getter `.vnd` cho mọi số: `29000.vnd` → `29.000 đ` |
| Record `(A, B)` | `local_history_screen.dart`: `Future<(List<LocalOrder>, double)>` | Trả về 2 giá trị một lúc, rồi tách: `final (ds, homNay) = snap.data!;` |
| `FutureBuilder` | `local_history_screen.dart` | Vẽ giao diện theo 3 trạng thái: đang tải / lỗi / có dữ liệu |
| `mounted` | sau mỗi `await` trong các màn hình | Màn hình có thể đã bị đóng trong lúc chờ, phải kiểm tra trước khi `setState` |

### 2.2. Bài tập

**BT 2.1. Extension.** Thêm vào `utils/money.dart` một getter `vndNgan` để `29000.vndNgan` ra `29k`. In thử bằng `debugPrint` ở đâu đó rồi xoá đi.

<details><summary>▸ Đáp án</summary>

```dart
extension TienViet on num {
  String get vnd => '${_vnd.format(this)} đ';
  String get vndPdf => '${_vnd.format(this)} VND';
  String get vndNgan => '${(this / 1000).round()}k';   // thêm dòng này
}
```
Lưu ý `round()` làm tròn: `29500.vndNgan` ra `30k`. Muốn giữ lẻ thì dùng `toStringAsFixed(1)`.
</details>

**BT 2.2. Định dạng ngày tiếng Việt.** Ở `local_history_screen.dart`, đổi `_gio` để hiện cả thứ trong tuần, ví dụ `Thứ Tư, 14:05`. Chạy lại, mở màn **Lịch sử thanh toán**.

<details><summary>▸ Đáp án</summary>

```dart
final _gio = DateFormat('EEEE, HH:mm', 'vi_VN');
```
Chạy được là nhờ trong `main.dart` đã gọi `await initializeDateFormatting('vi_VN');` trước `runApp`. Thử xoá dòng đó: app báo lỗi `LocaleDataException`. Đây là lý do nó phải nằm trong `main()`, và vì sao `main` là `async` và gọi `WidgetsFlutterBinding.ensureInitialized()` đầu tiên.
</details>

**BT 2.3. Câu hỏi.** Trong `_xemChiTiet` của `local_history_screen.dart` có dòng `if (!mounted) return;` ngay sau `await _repo.layMon(o.id);`. Bỏ dòng đó thì có thể xảy ra chuyện gì?

<details><summary>▸ Đáp án</summary>

Trong lúc đợi đọc SQLite, người dùng có thể đã bấm quay lại, màn hình bị huỷ. Lúc đó dùng `context` để `showModalBottomSheet` sẽ lỗi ("Looking up a deactivated widget's ancestor is unsafe"). Quy tắc: **sau mỗi `await`, muốn dùng `context` hoặc `setState` thì kiểm tra `mounted` trước.**
</details>

### ☑ Mang về
- [ ] Giải thích được Stateful khác Stateless bằng ví dụ trong app.
- [ ] Biết `extension` và record là gì, chỉ được chỗ dùng.

---

## Buổi 3: Provider và SharedPreferences

**Mục tiêu:** hiểu dữ liệu dùng chung giữa các màn hình nằm ở đâu và vì sao giao diện tự vẽ lại.

### 3.1. Ôn nhanh

- `main.dart` đăng ký 3 provider bằng `MultiProvider`: `DeviceProvider`, `CartProvider`, `MenuProvider`.
- Provider giữ dữ liệu. Khi dữ liệu đổi, nó gọi `notifyListeners()`. Widget nào đang "nghe" thì vẽ lại.
- Có 3 cách lấy provider trong widget:

| Cách viết | Vẽ lại khi dữ liệu đổi? | Dùng khi |
|---|---|---|
| `context.watch<T>()` / `Consumer<T>` | Có | Hiển thị dữ liệu |
| `context.read<T>()` / `Provider.of<T>(context, listen: false)` | Không | Gọi hàm trong sự kiện bấm nút |

- **Điều hướng theo vai trò** không dùng `Navigator.push`. `home:` của `MaterialApp` là một `Consumer<DeviceProvider>`: `isConfigured` là `false` thì hiện `SetupScreen`, có `role` thì hiện màn hình tương ứng. Đổi vai trò = đổi dữ liệu, giao diện tự chạy theo.
- `DeviceProvider` lưu `role` và `tableCode` bằng **SharedPreferences** (dạng khoá–giá trị, hợp với vài thiết lập nhỏ). Tắt app mở lại vẫn nhớ máy này là bàn nào.

### 3.2. Bài tập

**BT 3.1. Getter trong Provider.** Trong `order_main_screen.dart`, hàm `_thanhGioHang` tự tính:
```dart
final tongMon = cart.items.values.fold<int>(0, (s, e) => s + e.quantity);
```
Hãy chuyển phép tính này thành getter `tongSoLuong` trong `CartProvider`, rồi sửa `_thanhGioHang` dùng getter đó.
Câu hỏi phụ: vì sao không dùng luôn `cart.itemCount` có sẵn?

<details><summary>▸ Đáp án</summary>

`providers/cart_provider.dart`:
```dart
int get itemCount => _items.length;
int get tongSoLuong => _items.values.fold(0, (s, e) => s + e.quantity);
```
`order_main_screen.dart`:
```dart
final tongMon = cart.tongSoLuong;
```
`itemCount` đếm **số loại món** (2 Cà phê sữa + 1 Trà đào = 2), còn thanh giỏ hàng cần **tổng số ly** (= 3). Đặt phép tính trong provider thì màn hình nào cần cũng dùng chung được, không phải chép lại.
</details>

**BT 3.2. Thí nghiệm `notifyListeners`.** Trong `DeviceProvider.resetConfig()`, tạm comment dòng `notifyListeners();`. Chạy app, bấm nút thoát, nhập `123456`. Chuyện gì xảy ra? Tắt hẳn app rồi mở lại thì sao? Giải thích. Nhớ bỏ comment sau khi thử.

<details><summary>▸ Đáp án</summary>

Bấm xác nhận xong **không có gì thay đổi**, vẫn ở màn cũ, vì `Consumer<DeviceProvider>` trong `main.dart` không được báo để vẽ lại. Nhưng SharedPreferences đã bị xoá thật, nên tắt app mở lại thì `loadConfig()` đọc thấy rỗng và vào thẳng màn chọn vai trò. Bài học: **đổi dữ liệu ≠ đổi giao diện**, phải `notifyListeners()`.
</details>

**BT 3.3. Câu hỏi.** `DoiVaiTroButton` lấy provider bằng `context.read<DeviceProvider>()` ở **đầu** hàm, trước `await showDialog(...)`. Sao không đợi hộp thoại đóng rồi mới lấy?

<details><summary>▸ Đáp án</summary>

Hai lý do. (1) Chỉ gọi hàm, không cần vẽ lại, nên dùng `read`. (2) Sau một `await`, `context` có thể không còn hợp lệ (xem BT 2.3). Lấy sẵn trước khi `await` là an toàn. File này còn một bài học nữa: **không** `ctrl.dispose()` ngay sau `showDialog`, vì hộp thoại còn đang chạy hiệu ứng đóng và vẫn dùng controller. Đây là lỗi màn hình đỏ đã gặp thật (xem chú thích trong file).
</details>

**BT 3.4. Câu hỏi.** `CartProvider` vừa giữ giỏ hàng trong `Map` (bộ nhớ) vừa ghi xuống SQLite. Sao không chỉ đọc/ghi SQLite?

<details><summary>▸ Đáp án</summary>

Đọc SQLite là việc bất đồng bộ (`await`), mỗi lần bấm +/− mà đợi đĩa thì giao diện bị trễ. Giữ trong bộ nhớ để cập nhật **tức thì**, còn ghi xuống SQLite chạy ngầm (`_luu` không `await`) để **tắt app không mất giỏ**. Mở app lại thì `loadFromDb()` nạp vào bộ nhớ một lần.
</details>

### ☑ Mang về
- [ ] Phân biệt `watch` và `read`.
- [ ] Giải thích được app đổi màn hình theo vai trò mà không dùng `Navigator`.
- [ ] Biết khi nào dùng SharedPreferences, khi nào dùng SQLite.

---

## Buổi 4: SQLite (sqflite), phần thầy chấm kỹ nhất

**Mục tiêu:** tự thêm được một bảng mới đúng quy trình nâng cấp phiên bản CSDL, viết Repository cho nó, và viết SQL có `JOIN` / `GROUP BY`.

### 4.1. Ôn nhanh: 4 mảnh ghép

1. **`DatabaseHelper` (singleton):** constructor private `DatabaseHelper._()`, chỉ có một `instance`. Cả app mở CSDL ở đúng một chỗ.
2. **`phienBan` + `onCreate` + `onUpgrade`:**
   - Cài mới: chạy `_taoMoi`, tạo **tất cả** bảng của mọi phiên bản.
   - Máy đang có bản cũ: chạy `_nangCap(banCu, banMoi)`, chỉ thêm phần còn thiếu.
3. **Repository:** mỗi nhóm bảng một lớp (`CartRepository`, `MenuCacheRepository`, `LocalOrderRepository`). Màn hình không viết SQL trực tiếp.
4. **Transaction:** `MenuCacheRepository.luuTatCa` (xoá rồi chèn lại) và `LocalOrderRepository.them` (đơn + các món): lỗi giữa chừng thì không lưu gì.

### 4.2. Bài tập lớn: thêm bảng "món yêu thích" (phiên bản 3)

**Yêu cầu:**
- Bảng `favorites(menu_item_id INTEGER PRIMARY KEY, added_at INTEGER NOT NULL)`.
- Lớp `FavoriteRepository` trong `lib/data/favorite_repository.dart` với 3 hàm: `them(int id)`, `xoa(int id)`, `layTatCa()` trả về `Set<int>`.
- **Phải chạy đúng cả 2 trường hợp:**
  - (a) Máy đang cài bản 2: **không gỡ app**, chỉ chạy lại. Bảng mới phải xuất hiện nhờ `onUpgrade`, lịch sử thanh toán cũ vẫn còn.
  - (b) Cài mới: gỡ app rồi chạy lại. Bảng mới xuất hiện nhờ `onCreate`.

<details><summary>▸ Gợi ý</summary>

Sửa 4 chỗ trong `database_helper.dart`: số `phienBan`, chú thích lịch sử phiên bản, `_taoMoi`, `_nangCap`. Thêm một hàm `_lenBan3`. Repository thì chép cấu trúc của `CartRepository`.
</details>

<details><summary>▸ Đáp án</summary>

`lib/data/database_helper.dart`:
```dart
  ///   Bản 3: thêm favorites (món yêu thích)
  static const phienBan = 3;

  Future<void> _taoMoi(Database db, int version) async {
    await _taoBanMot(db);
    await _lenBan2(db);
    await _lenBan3(db);
  }

  Future<void> _nangCap(Database db, int banCu, int banMoi) async {
    if (banCu < 2) await _lenBan2(db);
    if (banCu < 3) await _lenBan3(db);
  }

  static Future<void> _lenBan3(Database db) async {
    await db.execute('''
      CREATE TABLE favorites (
        menu_item_id INTEGER PRIMARY KEY,
        added_at     INTEGER NOT NULL
      )
    ''');
  }
```

`lib/data/favorite_repository.dart`:
```dart
import 'package:sqflite/sqflite.dart';
import 'database_helper.dart';

class FavoriteRepository {
  Future<Database> get _db => DatabaseHelper.instance.database;

  Future<void> them(int menuItemId) async {
    await (await _db).insert(
      'favorites',
      {'menu_item_id': menuItemId, 'added_at': DateTime.now().millisecondsSinceEpoch},
      conflictAlgorithm: ConflictAlgorithm.ignore, // đã có thì bỏ qua
    );
  }

  Future<void> xoa(int menuItemId) async {
    await (await _db).delete('favorites', where: 'menu_item_id = ?', whereArgs: [menuItemId]);
  }

  Future<Set<int>> layTatCa() async {
    final dong = await (await _db).query('favorites', orderBy: 'added_at DESC');
    return dong.map((m) => m['menu_item_id'] as int).toSet();
  }
}
```

Vì sao `_nangCap` dùng **nhiều `if` nối tiếp** chứ không phải `switch`? Vì một máy có thể nhảy từ bản 1 lên thẳng bản 3: phải chạy cả bước lên 2 lẫn lên 3, đúng thứ tự.

Kiểm tra (a): dùng `debugPrint(await FavoriteRepository().layTatCa())` ở đâu đó trong `initState`, chạy không lỗi `no such table` là đạt. Mở **Lịch sử thanh toán** thấy đơn cũ vẫn còn.
</details>

> **Nâng cao (không bắt buộc):** thêm nút trái tim ở mỗi món trong `order_main_screen.dart`, bấm thì gọi `them` / `xoa`, món yêu thích hiện lên đầu danh sách.
> Đây là bài đánh giá thật sự: nó đi qua cả SQLite lẫn `setState`.

### 4.3. Bài tập SQL trên sqliteonline.com

Mở https://sqliteonline.com, dán nội dung `cafe_order_app/docs/sqlite_schema.sql`, bấm Run. Sau đó tự viết:

**BT 4.2.** 5 món bán chạy nhất trên máy (theo tổng số lượng), kèm doanh thu từng món.

<details><summary>▸ Đáp án</summary>

```sql
SELECT name,
       SUM(quantity)         AS so_ly,
       SUM(quantity * price) AS doanh_thu
FROM local_order_items
GROUP BY menu_item_id
ORDER BY so_ly DESC
LIMIT 5;
```
</details>

**BT 4.3.** Đọc câu SQL trong `LocalOrderRepository.layTatCa()`. Nếu đổi `LEFT JOIN` thành `JOIN` thì đơn nào biến mất khỏi danh sách? Vì sao có `COALESCE(..., 0)`?

<details><summary>▸ Đáp án</summary>

`JOIN` chỉ giữ đơn **có ít nhất một món**. Đơn không có món nào (dữ liệu lỗi) sẽ mất. `LEFT JOIN` giữ mọi đơn. Với đơn không có món, `SUM(i.quantity)` ra `NULL`, nên `COALESCE` đổi `NULL` thành `0` để Dart đọc ra số.
</details>

**BT 4.4. Câu hỏi về cấu hình.**
1. Bỏ `onOpen: (db) => db.execute('PRAGMA foreign_keys = ON')` thì vuốt xoá một đơn trong lịch sử, chuyện gì xảy ra với bảng `local_order_items`?
2. Vì sao `DatabaseHelper` lưu `Future<Database>? _dangMo` (một **Future**) chứ không lưu `Database`?

<details><summary>▸ Đáp án</summary>

1. SQLite **mặc định tắt** khoá ngoại, và phải bật lại cho mỗi lần mở kết nối. Không bật thì `ON DELETE CASCADE` không chạy: đơn bị xoá nhưng các món của nó vẫn nằm lại ("dữ liệu mồ côi").
2. Lúc khởi động, `CartProvider.loadFromDb()` và màn thực đơn có thể cùng gọi `database` gần như cùng lúc. Nếu chỉ lưu `Database` sau khi mở xong thì cả hai đều thấy `null` và **mở CSDL hai lần**. Lưu ngay cái `Future` đang mở thì người gọi sau dùng chung lần mở đó. Có thêm `catchError` đặt lại `null`: mở hỏng thì lần sau còn thử lại.
</details>

### ☑ Mang về
- [ ] Tự nâng CSDL lên phiên bản 3 và chạy đúng cả 2 trường hợp (a) và (b).
- [ ] Viết được câu SQL có `GROUP BY` mà không nhìn đáp án.
- [ ] Trả lời được: singleton là gì, `onUpgrade` chạy khi nào, transaction dùng ở đâu.

---

## Buổi 5: Gọi API và backend ASP.NET Core

**Mục tiêu:** đọc được một lời gọi API từ đầu (Flutter) đến cuối (SQL Server), và dùng Swagger để thử mà không cần app.

### 5.1. Ôn nhanh

- `ApiService.baseUrl` mặc định là `http://10.0.2.2:5049/api`. Trong máy ảo Android, `10.0.2.2` là **máy tính đang chạy máy ảo**. Đổi bằng `--dart-define=API_URL=...`.
- Mỗi hàm trong `ApiService` cùng một khuôn: `http.get/post(...)` → `.timeout(10 giây)` → kiểm tra `statusCode` → `jsonDecode` → `fromJson`. Lỗi mạng thì `_handleError` đổi thành câu tiếng Việt dễ hiểu.
- Backend trả mọi thứ trong một vỏ chung `ApiResponse<T>` (`success`, `message`, `data`).
- Controller dùng **EF Core** (`_context.Orders.Where(...)`) thay vì viết SQL tay.

### 5.2. Bài tập trên Swagger

Mở http://localhost:5049/swagger.

**BT 5.1.** Không dùng app, chỉ dùng Swagger: xem hàng đợi bếp (`GET /api/Kitchen/queue`), chọn một `queueId`, đánh dấu xong (`PUT /api/Kitchen/status/{queueId}`, body là chuỗi `"done"` **có dấu ngoặc kép**). Gọi lại hàng đợi: món đó còn không?

<details><summary>▸ Đáp án</summary>

Không còn, vì `GetQueue` lọc `.Where(q => q.Status != "done")`. Body phải là `"done"` có ngoặc kép vì tham số khai báo `[FromBody] string status`: ASP.NET Core đọc body như một **chuỗi JSON**.
</details>

**BT 5.2. Đọc lỗi cũ.** Đọc `KitchenController.UpdateStatus`, đoạn có chú thích "Tất cả món của đơn đã xong → đơn chuyển sang 'done'". Rồi đọc `ReportsController.GetReportSummary`.
Nếu xoá đoạn đó, pha chế vẫn làm xong mọi món, thì tab **Doanh thu** hiện bao nhiêu? Vì sao?

<details><summary>▸ Đáp án</summary>

Doanh thu **không tăng**: đơn mới không được cộng vào. Báo cáo chỉ cộng đơn có `Status == "done"`, mà không có đoạn đó thì không ai chuyển đơn sang `done`: từng món đã xong nhưng đơn vẫn giữ trạng thái lúc mới tạo. Đây đúng là lỗi có thật trong code gốc của bạn kia, nhóm đã sửa ở commit `580cda2`. Khi vấn đáp, kể chuyện này rất "ăn điểm": nó cho thấy bạn hiểu luồng dữ liệu xuyên 2 controller.
</details>

**BT 5.3. Sửa thử phía app.** Màn quầy pha chế đang hỏi server mỗi 5 giây (`kitchen_screen.dart`, `Timer.periodic`). Đổi thành 2 giây, chạy thử. Nêu một lợi và một hại. Xong thì trả về 5.

<details><summary>▸ Đáp án</summary>

Lợi: món mới hiện nhanh hơn. Hại: số request tăng 2,5 lần; 10 máy tính bảng thì server nhận 5 request/giây chỉ để hỏi "có gì mới không". Nhớ là `_timer` phải được `cancel()` trong `dispose()`, nếu không thì rời màn hình rồi timer vẫn chạy và `setState` trên màn hình đã huỷ.
</details>

**BT 5.4. Câu hỏi.** Trong `payment_popup.dart`, gửi đơn lên server thì `await`, nhưng gửi email thì **không** `await` mà dùng `.catchError(...)`. Vì sao?

<details><summary>▸ Đáp án</summary>

Đơn hàng là việc **bắt buộc**: server không nhận thì phải báo lỗi và không xoá giỏ. Email là việc **phụ**: chậm hoặc lỗi (chưa cấu hình SMTP, mất mạng) cũng không được làm khách đứng chờ hay làm hỏng thanh toán. Không `await` thì nó chạy ngầm, `catchError` để lỗi chỉ ghi log. Lưu lịch sử SQLite cũng được bọc `try/catch` riêng vì lý do tương tự.
</details>

### ☑ Mang về
- [ ] Gọi được API bằng Swagger.
- [ ] Giải thích `10.0.2.2` và cách chạy trên điện thoại thật.
- [ ] Kể được câu chuyện lỗi doanh thu và cách sửa.

---

## Buổi 6: Giao diện, tập demo và vấn đáp

**Mục tiêu:** hiểu vì sao đổi một file là cả app đổi giao diện; tập nói demo 5 phút trôi chảy.

### 6.1. Hệ thống giao diện nằm trong một file

`lib/theme/app_theme.dart` gồm:
- `AppColors`: bảng màu (nâu espresso, nền kem, điểm nhấn vàng đồng `brass`, xanh `sage` cho "xong", đỏ gạch `rust` cho lỗi). Ít màu, không gradient.
- `AppText`: 4 kiểu chữ. **Playfair Display** cho tiêu đề (có `FontFeature.liningFigures()`, vì mặc định font này viết số kiểu cổ, `B02` nhìn như `Bo2`). **Be Vietnam Pro** cho nội dung (font thiết kế cho tiếng Việt, dấu không bị đè).
- `AppTheme.light`: gán màu và chữ cho **mọi** thành phần Material (nút, ô nhập, hộp thoại, tab…), nên màn hình chỉ cần dùng `ElevatedButton`, `TextField` bình thường là tự đúng phong cách.
- Hai widget dùng chung: `NutIcon` (nút icon có viền mảnh trên thanh tiêu đề) và `NhanTrangThai` (nhãn "Đang pha", "Đã xong"…).

### 6.2. Bài tập

**BT 6.1.** Đổi `AppColors.brass` sang `Color(0xFF7A8B6F)` (xanh rêu). Hot reload. Liệt kê ít nhất 4 chỗ trên app đổi màu theo. Xong thì trả lại màu cũ.

<details><summary>▸ Đáp án</summary>

Các dòng chữ nhỏ in hoa phía trên tiêu đề (`AppText.eyebrow`), gạch chân tab đang chọn (`tabBarTheme.indicatorColor`), viền ô nhập khi đang gõ (`focusedBorder`), vòng xoay đang tải (`progressIndicatorTheme`), số lượng `2×` trong chi tiết hoá đơn… Ý chính: **màu không viết rải rác trong từng màn hình** mà đi qua `AppColors` / `AppTheme`, nên sửa một chỗ là đồng bộ toàn app.
</details>

**BT 6.2.** Trong màn **Lịch sử thanh toán**, thêm nhãn `NhanTrangThai('Có email', ...)` cạnh dòng giờ của những đơn có `customerEmail`. Dùng cặp màu `sage` / `sageSoft`.

<details><summary>▸ Đáp án</summary>

Trong `_dongDon` của `local_history_screen.dart`, thay dòng `Text(_gio.format(o.createdAt), ...)` bằng:
```dart
Row(
  children: [
    Text(_gio.format(o.createdAt), style: AppText.body(12.5, color: AppColors.muted)),
    if (o.customerEmail != null) ...[
      const SizedBox(width: 8),
      const NhanTrangThai('Có email', fg: AppColors.sage, bg: AppColors.sageSoft),
    ],
  ],
),
```
`customerEmail` đã có sẵn trong bảng `local_orders` và trong lớp `LocalOrder`, không cần đổi CSDL.
</details>

### 6.3. Tập demo

Kịch bản 5 phút và chuẩn bị trước giờ demo: xem **Lộ trình 6 giờ, Giờ 6**. Ở đây chỉ thêm cách tập:

1. Bấm giờ, demo một mình trước gương hoặc quay màn hình. Quá 6 phút thì cắt bớt lời, không cắt bước.
2. Mỗi người trong nhóm nhận **một phần** để nói chính (ví dụ: luồng gọi món – quầy pha chế; SQLite; backend và doanh thu), nhưng **ai cũng phải trả lời được câu hỏi của phần khác**. Thầy thường hỏi người ít nói nhất.
3. Đổi vai: một người làm "thầy", hỏi bất kỳ câu nào trong các khối *Đáp án* của file này.

### 6.4. Câu hỏi vấn đáp bổ sung

Ngoài bộ câu hỏi ở Lộ trình 6 giờ, luyện thêm các câu sau (đều đã có câu trả lời trong các buổi trên):

| Câu hỏi | Xem lại |
|---|---|
| Đổi vai trò máy mà không dùng `Navigator` thì làm thế nào? | BT 3.2 |
| Giỏ hàng lưu ở đâu? Sao lưu cả bộ nhớ lẫn SQLite? | BT 3.4 |
| Muốn thêm bảng mới mà không làm mất dữ liệu cũ của người dùng? | BT 4.1 |
| Khoá ngoại trong SQLite có gì đặc biệt? | BT 4.4 |
| Vì sao email không `await`? | BT 5.4 |
| Vì sao doanh thu từng không tăng? | BT 5.2 |
| Giao diện được thiết kế theo nguyên tắc gì? Đổi màu toàn app thế nào? | 6.1, BT 6.1 |

### ☑ Mang về
- [ ] Demo trọn vẹn trong 5 phút.
- [ ] Trả lời được mọi câu trong bảng 6.4 mà không nhìn tài liệu.

---

## Sau khi học xong

Nộp lại cho nhóm (hoặc gửi Claude chấm) nhánh `hoc/<tên>` có:
- BT 3.1 (getter `tongSoLuong`),
- BT 4.1 (phiên bản CSDL 3 + `FavoriteRepository`),
- BT 6.2 (nhãn "Có email").

Ba bài này đi qua đủ Provider, SQLite và giao diện, đúng ba phần thầy chấm. Làm được cả ba là bạn đã nắm đề tài.
