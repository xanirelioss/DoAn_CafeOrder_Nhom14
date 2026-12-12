# KỊCH BẢN THUYẾT TRÌNH – NHÓM 14 – CAFE ORDER

File slide: `bao_cao/Slide_DoAn_LapTrinhDiDong.pptx` (27 slide). Bản PDF dự phòng: `Slide_DoAn_LapTrinhDiDong.pdf`.

**Trình tự:** thuyết trình hết phần slide → demo trực tiếp → **demo xong là kết thúc buổi trình bày**.

## 0. Chia việc

Nhóm tự chọn ai nhận vai nào.

| Vai | Slide | Nội dung | Thời lượng |
|---|---|---|---|
| **Thuyết trình 1** | 1 – 13 | Mở đầu, Chương 1 Tổng quan, Chương 2 Cơ sở lý thuyết & công nghệ | ~7 phút |
| **Thuyết trình 2** | 14 – 21 | Chương 3 Phân tích & thiết kế, Chương 4 Kiểm thử & kết luận | ~6 phút |
| **Demo** | 22 – 27 | Chạy ứng dụng thật trên máy ảo, sau đó chào kết thúc | ~8 phút |

Tổng khoảng 21 phút. Nếu bị giới hạn 15 phút thì: Thuyết trình 1 nói lướt slide 8 và 13, Thuyết trình 2 nói lướt slide 17, Demo bỏ phần "tắt app mở lại" ở Demo 02.

Người nhận vai **Demo** nên là người đã chạy app trên máy ảo nhiều lần. Vai này cần thao tác nhanh và biết cách xử lý khi app lỗi.

### Cách bấm slide

- Mọi slide có **hiệu ứng chuyển Fade 0,5 giây**.
- Nội dung trong slide **tự hiện lần lượt** sau khi chuyển (khung trước, chữ sau), **không cần bấm thêm**.
- → **Mỗi slide chỉ bấm 1 lần** (mũi tên phải / Enter / chuột trái) để sang slide sau.
- Nói câu đầu của slide ngay trong lúc nội dung đang hiện, không đứng chờ.
- Ai đang nói thì người đó cầm chuột. Khi đổi người: người cũ nói **câu chuyển giao** rồi đưa chuột cho người sau.

### Chuẩn bị trước buổi (người Demo làm, trước giờ trình bày ~30 phút)

0. **Chỉ làm 1 lần** (CSDL `CafeDB` tạo từ trước khi có chức năng hủy món): `sqlcmd -S "(localdb)\MSSQLLocalDB" -d CafeDB -f 65001 -i backend\CapNhat_HuyMon.sql`. Chạy lại nhiều lần cũng không sao.
1. Chạy backend vào **CSDL demo `CafeDB`**: `cd backend/DoAnFlutterAPI` → `dotnet run --launch-profile http` → mở thử `http://localhost:5049/swagger`.
2. Mở Android Studio → máy ảo **Pixel 7 (API 33)** → `flutter run`.
3. Dữ liệu sạch: vào Quản lý → tab **Bàn** phải là "0/12 bàn đang có khách". Nếu còn bàn có khách thì bấm **Dọn bàn**.
4. Xoá cấu hình app để demo từ màn "Thiết lập thiết bị": Settings → Apps → cafe_order_app → Storage → **Clear data**.
5. Mở PowerPoint ở chế độ trình chiếu (F5). Máy ảo để sẵn, khi đến phần demo thì Alt+Tab qua.
6. Tắt thông báo Zalo/Windows (Focus Assist) để không bị popup lúc trình chiếu.
7. Mật khẩu quản lý: **123456**.

---

## PHẦN 1 – THUYẾT TRÌNH 1 (Slide 1 → 13)

### Slide 1 – Trang bìa (~30 giây)

**Hành động:** Đứng giữa, nhìn hội đồng. Slide đã mở sẵn.

1. "Chúng em xin kính chào thầy và các bạn."
2. "Hôm nay nhóm 14 xin trình bày đồ án học phần Lập trình di động với đề tài: *Ứng dụng hỗ trợ nhà hàng, quán cà phê – quản lý order, tính tiền và phục vụ*."
3. "Ứng dụng được xây dựng bằng Flutter, lưu dữ liệu trên máy bằng SQLite, kết nối máy chủ qua REST API và SQL Server."
4. "Đồ án được thực hiện dưới sự hướng dẫn của thầy Trần Xuân Thanh Phúc."

**Bấm →**

### Slide 2 – Thành viên (~20 giây)

**Hành động:** Khi tên từng người hiện ra, đưa tay về phía bạn đó; bạn đó gật đầu chào.

1. "Nhóm gồm ba thành viên như trên màn hình." *(lần lượt đưa tay về phía từng bạn)*
2. "Buổi trình bày hôm nay gồm hai phần: hai bạn trình bày lý thuyết và thiết kế trên slide, sau đó một bạn sẽ demo trực tiếp ứng dụng trên máy ảo Android."

**Bấm →**

### Slide 3 – Mục lục (~25 giây)

**Hành động:** Đọc theo nhịp từng dòng hiện ra.

1. "Bài trình bày gồm năm phần."
2. "Thứ nhất là tổng quan đề tài. Thứ hai là cơ sở lý thuyết và công nghệ."
3. "Thứ ba là phân tích và thiết kế hệ thống, gồm cơ sở dữ liệu trên máy chủ và trên thiết bị."
4. "Thứ tư là kiểm thử và kết luận."
5. "Cuối cùng, nhóm sẽ demo trực tiếp ứng dụng."

**Bấm →**

### Slide 4 – Chương 1 (~5 giây)

"Đầu tiên là chương 1 – tổng quan đề tài." **Bấm →**

### Slide 5 – Đặt vấn đề (~45 giây)

**Hành động:** Chỉ ô trái khi nó hiện → ô phải → khung xanh đậm phía dưới.

1. "Hiện nay ở Việt Nam có hàng trăm nghìn quán ăn, quán cà phê quy mô vừa và nhỏ."
2. "Phần lớn vẫn vận hành thủ công, hoặc dùng phần mềm chưa phù hợp."
3. *(chỉ ô phải)* "Cách làm hiện tại có ba hạn chế. Ghi order bằng giấy thì giờ cao điểm dễ nhầm món, thất lạc phiếu."
4. "Máy POS chuyên dụng thì chi phí phần cứng và bản quyền cao."
5. "Và giữa bếp với bàn rất khó biết món nào đã làm xong."
6. *(chỉ khung xanh)* "Vì vậy cần một ứng dụng di động gọn nhẹ, chạy ngay trên máy tính bảng Android sẵn có, để số hoá cả quy trình: gọi món, báo bếp, thanh toán và thống kê."

**Bấm →**

### Slide 6 – Lý do chọn đề tài (~40 giây)

**Hành động:** Nói mỗi mục khi nó vừa hiện.

1. "Nhóm chọn đề tài này vì ba lý do."
2. "Một là nhu cầu thực tế: hệ thống bám sát luồng làm việc ở quán – chọn bàn, gọi món, tính tiền."
3. "Hai là Flutter cho phép một mã nguồn Dart chạy cả Android và iOS, giao diện hiển thị giống nhau trên mọi máy."
4. "Ba là đề tài giúp vận dụng trực tiếp kiến thức học phần: widget và bố cục, Provider, SharedPreferences, SQLite và gọi API RESTful."

**Bấm →**

### Slide 7 – Mục tiêu (~50 giây)

**Hành động:** Chỉ khung "Mục tiêu tổng quát" → các gạch đầu dòng → quét tay qua 4 ô số liệu ở dưới.

1. "Mục tiêu tổng quát là số hoá quy trình phục vụ tại quán: khách gọi món tại bàn, bếp nhận món, khách thanh toán QR, và quản lý xem được doanh thu."
2. "Cụ thể, nhóm xây dựng một ứng dụng Flutter duy nhất nhưng có ba vai trò: máy gọi món tại bàn, màn hình quầy pha chế và trang quản lý."
3. "Ứng dụng có thực đơn theo danh mục, tìm món, giỏ hàng có ghi chú, thanh toán QR, báo món đã xong và hủy món."
4. "SharedPreferences lưu cấu hình thiết bị, SQLite lưu thực đơn, giỏ hàng và lịch sử thanh toán ngay trên máy; còn ASP.NET Core Web API và SQL Server là dữ liệu dùng chung cho mọi máy."
5. *(chỉ 4 ô)* "Tóm lại bằng con số: 3 vai trò trong một ứng dụng, 15 bảng trên SQL Server, 4 bảng SQLite trên mỗi máy, và cứ 5 giây bếp với bàn lại tự cập nhật một lần."

**Bấm →**

### Slide 8 – Phạm vi (~40 giây)

**Hành động:** Chỉ khung trái → khung cam → khung phải dưới.

1. "Về phạm vi, nhóm đã làm: gọi món tại bàn có ghi chú, thực đơn theo danh mục, thanh toán QR mô phỏng, màn hình bếp báo món xong và duyệt hủy món, trang quản lý doanh thu, bàn, đơn hàng, món, kho, và SQLite trên máy."
2. "Ngoài ra còn có quản lý bàn theo phiên, dọn bàn khi khách về, và đổi vai trò máy phải nhập mật khẩu quản lý."
3. *(chỉ khung cam)* "Còn giới hạn: chưa có cổng thanh toán thật; đồng bộ giữa các máy chưa tức thì, vì app đang hỏi lại máy chủ mỗi 5 giây; và chưa có đặt bàn online hay in hoá đơn."
4. *(chỉ khung dưới)* "So với KiotViet hay CukCuk – vốn tính phí và khá nặng – đề tài của nhóm hướng tới giải pháp gọn nhẹ hơn."

**Bấm →**

### Slide 9 – Chương 2 (~5 giây)

"Tiếp theo là chương 2 – cơ sở lý thuyết và công nghệ." **Bấm →**

### Slide 10 – Dart & Flutter (~50 giây)

**Hành động:** Chỉ cột trái → cột phải → quét qua 4 ô "Môi trường kiểm thử".

1. "Flutter là framework mã nguồn mở của Google, viết bằng ngôn ngữ Dart."
2. "Dart hỗ trợ null safety, lập trình bất đồng bộ với async/await và Future."
3. "Trong Flutter mọi thứ đều là widget, chia làm StatelessWidget và StatefulWidget. Nhờ hot reload, sửa code là thấy kết quả ngay."
4. *(cột phải)* "Trong đồ án, nhóm dùng các widget như Scaffold, ListView, TabBar, TextField cho ô tìm món, BottomSheet, AlertDialog và Dismissible để vuốt."
5. "Provider dùng để quản lý trạng thái dùng chung: giỏ hàng, thiết bị và thực đơn."
6. *(4 ô dưới)* "Ứng dụng được kiểm thử trên máy ảo Pixel 7 Android 13, viết bằng Android Studio với Flutter 3.47; còn API được kiểm thử bằng Swagger và Postman."

**Bấm →**

### Slide 11 – Lưu trữ dữ liệu (~50 giây)

**Hành động:** Chỉ ba cột cam → xanh dương → xanh lá, cuối cùng chỉ thanh tóm tắt bên dưới.

1. "Ứng dụng lưu dữ liệu ở ba nơi."
2. *(cột cam)* "SharedPreferences lưu các cặp khoá – giá trị nhỏ, ở đây là vai trò của máy và mã bàn, nên mở app là vào đúng màn hình của máy đó."
3. *(cột xanh dương)* "SQLite, qua thư viện sqflite, có lớp DatabaseHelper dạng singleton, quản lý phiên bản bằng onCreate và onUpgrade."
4. "Mỗi bảng có một Repository riêng, dùng transaction, JOIN và SUM. SQLite lưu thực đơn, giỏ hàng, lịch sử thanh toán, nên mất mạng vẫn dùng được."
5. *(cột xanh lá)* "REST API: app dùng gói http gọi GET, POST, PUT, DELETE với dữ liệu JSON, tới máy chủ ASP.NET Core 8, Entity Framework Core và SQL Server."
6. *(thanh dưới)* "Nguyên tắc chung: dữ liệu riêng của từng máy thì lưu trên máy, dữ liệu dùng chung thì lưu trên máy chủ."

**Bấm →**

### Slide 12 – Kiến trúc Client – Server (~50 giây)

**Hành động:** Chỉ theo đường đi dữ liệu từ trái sang phải, cuối cùng chỉ dòng chữ nghiêng phía dưới.

1. "Đây là kiến trúc tổng thể của hệ thống."
2. *(3 ô trái)* "Bên trái là ba vai trò của cùng một ứng dụng: máy gọi món tại bàn; màn hình quầy pha chế nhận món, báo xong và duyệt hủy món; và quản lý cửa hàng với doanh thu, bàn, đơn hàng, thực đơn, kho."
3. *(ô cam)* "Mỗi máy có SQLite riêng để lưu thực đơn, giỏ hàng và đơn đã thanh toán."
4. *(ô xanh lá)* "Tất cả kết nối về một REST API viết bằng ASP.NET Core 8, dữ liệu nằm trong SQL Server gồm 15 bảng."
5. *(dòng dưới)* "Luồng chạy: khách gọi món, giỏ lưu trong SQLite; khi thanh toán, app gửi POST /api/orders lên máy chủ; màn hình bếp cứ 5 giây tải hàng đợi một lần; bếp báo xong thì máy tại bàn nhận thông báo; và quản lý xem thống kê."

**Bấm →**

### Slide 13 – Môi trường & UI/UX (~35 giây)

**Hành động:** Chỉ khung trái → khung phải → quét 8 ô công nghệ.

1. "Môi trường phát triển là Windows 11, Flutter 3.47, Android Studio với máy ảo Pixel 7 và VS Code; máy chủ dùng Visual Studio 2022, .NET 8 và SQL Server; mã nguồn quản lý bằng Git và GitHub."
2. *(khung phải)* "Về giao diện, nhóm theo nguyên tắc mobile-first: mỗi vai trò chỉ thấy chức năng của mình, thực đơn trình bày như một tờ menu với nút lớn dễ chạm, giá tiền định dạng kiểu Việt Nam, và luôn hỏi xác nhận trước khi xoá."
3. *(8 ô)* "Đây là toàn bộ công nghệ nhóm sử dụng."
4. **Câu chuyển giao:** "Tiếp theo, mời bạn trình bày phần phân tích và thiết kế hệ thống." *(đưa chuột cho Thuyết trình 2)*

---

## PHẦN 2 – THUYẾT TRÌNH 2 (Slide 14 → 21)

### Slide 14 – Chương 3 (~5 giây)

"Em xin trình bày chương 3 – phân tích và thiết kế hệ thống." **Bấm →**

### Slide 15 – Nghiệp vụ & Tác nhân (~60 giây)

**Hành động:** 7 vòng tròn hiện lần lượt từ trái sang phải, chỉ theo từng vòng. Sau đó chỉ lần lượt 4 thẻ tác nhân.

1. "Quy trình nghiệp vụ là một vòng khép kín 7 bước."
2. "Bước 1, cấu hình: mỗi máy tính bảng được gán vai trò và gán bàn."
3. "Bước 2, khách gọi món. Bước 3, khách thanh toán."
4. "Bước 4, quầy pha chế làm món. Bước 5, báo món đã xong cho bàn."
5. "Bước 6, khách có thể xin hủy món chưa pha và quầy duyệt. Bước 7, quản lý xem doanh thu và dọn bàn khi khách về để đóng phiên."
6. *(thẻ 1)* "Hệ thống có bốn tác nhân. Khách hàng dùng máy tại bàn để xem và tìm món, gọi món, thanh toán QR, và xin hủy món chưa pha; không cần đăng nhập."
7. *(thẻ 2)* "Nhân viên phục vụ dùng chung máy tại bàn để gọi món giúp khách và theo dõi trạng thái món."
8. *(thẻ 3)* "Nhân viên pha chế xem món chờ theo từng đơn, báo món xong, bấm nhầm thì hoàn tác, và duyệt hoặc từ chối yêu cầu hủy món; màn hình này không hiện tiền."
9. *(thẻ 4)* "Quản trị viên xem doanh thu và đơn hàng, dọn bàn khi khách về, quản lý thực đơn và kho. Muốn đổi vai trò của máy phải nhập mật khẩu quản lý."

**Bấm →**

### Slide 16 – Sơ đồ ERD (~40 giây)

**Hành động:** Chỉ vào sơ đồ (không đọc chi tiết), rồi chỉ lần lượt 4 ô bên phải.

1. "Đây là sơ đồ ERD của cơ sở dữ liệu trên máy chủ: 15 bảng chia thành 4 cụm nghiệp vụ."
2. "Cụm Order gồm Orders, OrderItems và KitchenQueue."
3. "Cụm Thực đơn và Kho gồm MenuItems, Categories, Ingredients, ItemIngredients và StockTransactions."
4. "Cụm Thiết bị và Phiên gồm Tables, TableSessions, TabletConfig và Admins."
5. "Cụm Thanh toán và Báo cáo gồm Payments, DailyRevenue và PrintLog."

**Bấm →**

### Slide 17 – CSDL máy chủ (~45 giây)

**Hành động:** Chỉ khung trên, rồi khung dưới.

1. "Đi sâu vào một số thiết kế đáng chú ý."
2. "Orders và OrderItems quan hệ một – nhiều; mỗi món trong đơn tạo một dòng trong KitchenQueue để bếp xử lý."
3. "OrderItems lưu tên món và đơn giá tại lúc đặt, nên sau này có sửa giá thì lịch sử đơn cũ vẫn giữ nguyên. Bảng này còn có cột CancelStatus để phục vụ chức năng hủy món: đang chờ, đã đồng ý hoặc bị từ chối."
4. "MenuItems và Ingredients quan hệ nhiều – nhiều qua ItemIngredients, ghi lượng nguyên liệu cho mỗi phần; MinStock là ngưỡng cảnh báo sắp hết."
5. *(khung dưới)* "TableSessions gom tất cả đơn của một lượt khách ngồi bàn; khi khách về, quản lý bấm Dọn bàn để đóng phiên."
6. "Payments, DailyRevenue, PrintLog lưu thanh toán, doanh thu theo ngày và nhật ký in; ngoài ra có các view và stored procedure như vw_KitchenQueue, sp_Order_CreatePending, sp_Stats_Revenue."
7. "TabletConfig lưu cấu hình từng máy tính bảng, Admins lưu tài khoản quản trị."

**Bấm →**

### Slide 18 – CSDL trên thiết bị – SQLite (~45 giây)

**Hành động:** Chỉ từng dòng khung trên, rồi khung dưới.

1. "Trên thiết bị, app dùng file cafe_order.db gồm 4 bảng."
2. "menu_cache là bản sao thực đơn, nên mất mạng vẫn hiện món."
3. "cart_items là giỏ hàng, khoá chính là món cộng ghi chú, nên cùng một món khác ghi chú được tách dòng riêng; có ràng buộc CHECK số lượng lớn hơn 0; tắt app mở lại vẫn còn giỏ."
4. "local_orders và local_order_items lưu đơn đã thanh toán, có khoá ngoại ON DELETE CASCADE."
5. *(khung dưới)* "Theo giáo trình, DatabaseHelper là singleton, chỉ mở CSDL một lần."
6. "Phiên bản CSDL hiện là 3: máy mới chạy onCreate, máy cũ chạy onUpgrade nâng từng bước 1 lên 2 rồi lên 3 mà không mất lịch sử thanh toán."
7. "Khi lưu đơn, app dùng transaction; lịch sử dùng JOIN với GROUP BY, còn doanh thu dùng SUM."

**Bấm →**

### Slide 19 – Chương 4 (~5 giây)

"Tiếp theo là chương 4 – kiểm thử và kết luận." **Bấm →**

### Slide 20 – Kiểm thử (~50 giây)

**Hành động:** Chỉ dòng phương pháp → từng dòng TC01 – TC06 → phần "Đánh giá tổng thể".

1. "Nhóm kiểm thử theo phương pháp hộp đen trên máy ảo Pixel 7, API và SQL Server chạy cùng máy."
2. "TC01: thêm món vào giỏ rồi tắt hẳn app; mở lại, giỏ hàng vẫn còn 93.000 đồng. Đạt."
3. "TC02: thanh toán đơn bàn B02; đơn lên máy chủ, bếp thấy món và lịch sử SQLite có đơn. Đạt."
4. "TC03: tắt API rồi mở lại app; thực đơn vẫn hiện từ menu_cache, kèm thông báo đang ngoại tuyến. Đạt."
5. "TC04: bếp đánh dấu món xong; máy tại bàn báo đồ uống đã sẵn sàng trong khoảng 5 giây. Đạt."
6. "TC05: khách xin hủy món, quầy đồng ý; món chuyển đã hủy, tổng đơn giảm từ 64.000 còn 35.000 đồng và số phần được trả lại. Đạt."
7. "TC06: quản lý bấm Dọn bàn ở bàn B07; phiên đóng lại, khách sau không thấy đơn của khách trước. Đạt."
8. "Tổng cộng 15 trên 15 trường hợp kiểm thử trong báo cáo đều đạt."
9. "Hạn chế là đồng bộ bằng polling nên trễ tối đa khoảng 5 giây, và thanh toán QR mới ở mức mô phỏng."

**Bấm →**

### Slide 21 – Kết luận & Hướng phát triển (~50 giây)

**Hành động:** Chỉ cột trái, rồi lần lượt 4 ô bên phải.

1. "Tóm lại, nhóm đã hoàn thành ứng dụng Flutter có ba vai trò: bàn, bếp và quản lý; phần quản lý gồm doanh thu, bàn, đơn hàng, thực đơn và kho."
2. "Đồ án vận dụng widget, Provider, SharedPreferences, SQLite với onUpgrade, transaction và CASCADE, cùng REST API."
3. "Ứng dụng vẫn hoạt động khi mất kết nối máy chủ nhờ cache SQLite. Nhờ phiên bàn và chức năng hủy món có quầy duyệt, doanh thu luôn khớp với số món thực bán."
4. "Nhóm làm việc qua Git và GitHub, mỗi tính năng phát triển trên một nhánh riêng."
5. *(cột phải)* "Hướng phát triển: một là dùng SignalR hoặc WebSocket để cập nhật tức thì thay cho polling."
6. "Hai là đồng bộ offline hai chiều: đơn đặt khi mất mạng lưu tạm trong SQLite và tự gửi khi có mạng."
7. "Ba là tích hợp thanh toán thật như VietQR, MoMo, ZaloPay."
8. "Và bốn là thông báo cục bộ, cùng kiểm thử tự động bằng unit test và widget test."
9. **Câu chuyển giao:** "Phần thuyết trình đến đây là hết. Tiếp theo, mời bạn demo trực tiếp ứng dụng." *(đưa chuột cho Demo)*

---

## PHẦN 3 – DEMO (Slide 22 → 27) – PHẦN CUỐI CÙNG

**Nguyên tắc:**
- Mỗi slide demo chiếu **5–10 giây** để giới thiệu, sau đó **Alt+Tab sang máy ảo** thao tác thật. Làm xong thì Alt+Tab về PowerPoint, bấm sang slide sau.
- Nếu app hoặc máy ảo lỗi giữa chừng, **không sửa trước hội đồng**. Ở lại trên slide và giải thích bằng ảnh chụp có sẵn, rồi đi tiếp.

### Slide 22 – Demo ứng dụng (~10 giây)

1. "Em xin demo ứng dụng trên máy ảo Pixel 7, Android 13; máy chủ API và SQL Server đang chạy trên cùng laptop."
2. "Em đi theo đúng quy trình vừa trình bày: cấu hình, gọi món, thanh toán, hủy món, quầy pha chế và quản lý."

**Bấm →**

### Slide 23 – Demo 01: Khởi tạo & phân quyền (~1 phút 15 giây)

**Trên slide:** "Đầu tiên là khởi tạo thiết bị. Lần đầu mở app chưa có cấu hình, nên app hiện màn hình chọn vai trò."

**Alt+Tab sang máy ảo** (app đang ở màn "Thiết lập thiết bị").

| Hành động trên máy ảo | Lời nói |
|---|---|
| Chỉ vào 3 lựa chọn vai trò | "Có ba vai trò: máy gọi món tại bàn, màn hình quầy pha chế và quản lý cửa hàng." |
| Bấm **Máy gọi món tại bàn** | "Em chọn máy gọi món tại bàn." |
| Bấm ô **Chọn bàn** | "Danh sách bàn này lấy từ máy chủ qua API GET /api/tables." |
| Chọn **Bàn 02 · B02** | "Em chọn bàn 02." |
| Bấm **Hoàn tất** | "Bấm Hoàn tất, app lưu vai trò và mã bàn vào SharedPreferences; Provider báo thay đổi nên app chuyển ngay sang thực đơn." |
| (không thao tác) | "Từ giờ mở app là vào thẳng thực đơn bàn 02. Muốn đổi vai trò phải nhập mật khẩu quản lý, để khách không tự đổi được." |

**Alt+Tab về PowerPoint → Bấm →**

### Slide 24 – Demo 02: Thực đơn & giỏ hàng (~1 phút 30 giây)

**Trên slide:** "Tiếp theo là gọi món và giỏ hàng."

**Alt+Tab sang máy ảo.**

| Hành động trên máy ảo | Lời nói |
|---|---|
| Bấm vài danh mục trên thanh ngang, rồi bấm **Tất cả** | "Thực đơn trình bày như tờ menu, danh mục nằm ngang để chuyển nhanh." |
| Gõ **sua** vào ô **Tìm món…**, rồi bấm **x** để xoá | "Ô tìm món không phân biệt dấu: gõ *sua* vẫn ra các món có sữa." |
| Bấm **+** ở **Cà phê đen** 2 lần | "Bấm dấu cộng để thêm nhanh, số lượng đã chọn hiện ngay cạnh món." |
| Bấm vào tên **Cà phê sữa** → BottomSheet hiện | "Bấm vào tên món sẽ mở BottomSheet để chọn số lượng và ghi chú." |
| Gõ ghi chú **ít đá** → thêm vào giỏ | "Ví dụ khách muốn ít đá; ghi chú này sẽ được gửi xuống bếp." |
| Mở **giỏ hàng** | "Giỏ hàng quản lý bằng CartProvider và lưu trong bảng cart_items của SQLite." |
| Vuốt **tắt hẳn app** (nút vuông → vuốt lên), mở lại, mở giỏ hàng | "Em tắt hẳn ứng dụng rồi mở lại… giỏ hàng vẫn còn nguyên, vì được đọc lại từ SQLite." |
| (không thao tác) | "Thực đơn cũng được lưu vào menu_cache, nên nếu máy chủ gặp sự cố khách vẫn xem được món." |

**Alt+Tab về PowerPoint → Bấm →**

### Slide 25 – Demo 03: Thanh toán QR & lịch sử (~1 phút 30 giây)

**Trên slide:** "Tiếp theo là thanh toán, luồng xử lý như bên phải, em làm thật trên máy ảo."

**Alt+Tab sang máy ảo.**

| Hành động trên máy ảo | Lời nói |
|---|---|
| Trong giỏ hàng bấm **Thanh toán** → mã QR hiện | "App tạo mã QR bằng thư viện qr_flutter; hiện thanh toán đang ở mức mô phỏng." |
| (Có thể bỏ qua ô email) | "Khách có thể nhập email nếu muốn nhận hoá đơn." |
| Bấm **Xác nhận đã thanh toán** → nghe "ting ting" | "Khi xác nhận, app gửi POST /api/orders lên máy chủ, lưu đơn vào SQLite trong một transaction, xoá giỏ hàng và phát âm thanh báo thành công." |
| Bấm biểu tượng **Đơn hiện tại** (hình hoá đơn, chỉ hiện khi bàn còn món chưa xong) | "Mục Đơn hiện tại hiện các món bàn đã gọi mà quầy chưa làm xong, lấy từ máy chủ qua GET /api/orders/table/B02/active." |
| **Vuốt món Cà phê đen sang trái** → bấm **Yêu cầu hủy** | "Nếu khách đổi ý, vuốt món sang trái để gửi yêu cầu hủy xuống quầy, qua POST /api/orders/items/{id}/cancel-request. Món chuyển sang trạng thái chờ quầy duyệt." |
| Đóng lại, bấm biểu tượng **Lịch sử thanh toán trên máy** | "Còn đây là lịch sử thanh toán lưu ngay trên máy, đọc từ SQLite bằng JOIN và SUM, không cần mạng." |

**Alt+Tab về PowerPoint → Bấm →**

### Slide 26 – Demo 04: Quầy pha chế (KDS) (~1 phút 30 giây)

**Trên slide:** "Đơn vừa đặt được gửi xuống quầy pha chế. Em chuyển máy này sang vai trò quầy pha chế."

**Alt+Tab sang máy ảo.**

| Hành động trên máy ảo | Lời nói |
|---|---|
| Bấm **Back** của điện thoại (hoặc nút đổi vai trò) → nhập **123456** | "Để đổi vai trò, em nhập mật khẩu quản lý." |
| Chọn **Màn hình quầy pha chế** → **Hoàn tất** | — |
| Chỉ vào thẻ **Bàn B02** | "Quầy pha chế thấy đơn của bàn 02, có số phút đã chờ và ghi chú *ít đá*. Màn hình tự tải lại mỗi 5 giây bằng Timer.periodic gọi GET /api/kitchen/queue." |
| Chạm từng món để đánh dấu **xong** | "Pha chế xong món nào thì chạm vào món đó, app gửi PUT /api/kitchen/status để cập nhật." |
| Chỉ vào dòng đỏ **1 yêu cầu hủy đang chờ** và khung **Phục vụ yêu cầu hủy món này** | "Yêu cầu hủy vừa gửi từ bàn hiện ngay ở đây. Quy tắc: món chưa pha thì đồng ý, đang pha thì từ chối." |
| Bấm **Đồng ý hủy** | "Đồng ý thì máy chủ đánh dấu món đã hủy, trừ tiền món đó khỏi tổng đơn và trả lại số phần cho thực đơn, qua PUT /api/kitchen/cancel." |
| Khi đủ món, thẻ biến mất | "Khi đủ món, đơn rời khỏi hàng đợi." |
| Alt+Tab về PowerPoint, **chỉ ảnh bên phải** slide 26 | "Phía bàn, máy tại bàn cũng kiểm tra trạng thái mỗi 5 giây; khi món xong, khách nhận hộp thoại *Đồ uống đã sẵn sàng* như trong ảnh." |

> Chỉ có 1 máy ảo nên không thấy cùng lúc hộp thoại phía bàn. Nếu có thêm điện thoại thật hoặc máy ảo thứ hai chạy vai trò bàn thì demo song song sẽ trọn vẹn hơn.

**Bấm →**

### Slide 27 – Demo 05: Quản lý cửa hàng (~2 phút) – KẾT THÚC

**Trên slide:** "Cuối cùng là trang quản lý, gồm năm tab: Doanh thu, Bàn, Đơn hàng, Thực đơn và Kho nguyên liệu."

**Alt+Tab sang máy ảo.** Đổi vai trò: Back → **123456** → **Quản lý cửa hàng** → Hoàn tất.

| Hành động trên máy ảo | Lời nói |
|---|---|
| Tab **Doanh thu** | "Tab Doanh thu cho xem tổng tiền, số đơn hoàn tất, số nguyên liệu và số nguyên liệu sắp hết; doanh thu chỉ tính đơn bếp đã làm xong." |
| Bấm **Đổi ngày** → chọn khoảng ngày → OK | "Có thể lọc theo khoảng ngày bất kỳ." |
| Tab **Bàn** | "Tab Bàn cho biết bàn nào đang có khách, đã gọi bao nhiêu đơn, bao nhiêu tiền và vào lúc mấy giờ." |
| Bấm **Dọn bàn** ở Bàn 02 → xác nhận | "Khách về thì quản lý bấm Dọn bàn để đóng phiên; lượt khách sau sẽ không thấy đơn của khách trước." |
| Tab **Đơn hàng** | "Tab Đơn hàng liệt kê các đơn trong khoảng ngày, kèm bàn, giờ, số món, tổng tiền và trạng thái đang pha hay đã xong. Đơn bàn 02 lúc nãy đã được trừ tiền món vừa hủy." |
| Tab **Thực đơn** → bấm **bút** ở một món, rồi đóng | "Tab Thực đơn cho phép thêm và sửa món: tên, giá, danh mục và số phần còn bán." |
| Bấm **ngừng bán** (dấu trừ) ở một món → xác nhận | "Món hết thì bấm ngừng bán, máy tại bàn sẽ không hiện món đó nữa." |
| Kéo xuống cuối danh sách, bấm **Bán lại** | "Món ngừng bán vẫn nằm cuối danh sách và có thể bán lại bất cứ lúc nào." |
| Tab **Kho nguyên liệu** | "Tab Kho hiện tồn kho từng nguyên liệu và mức tối thiểu; nguyên liệu dưới mức tối thiểu được đánh dấu sắp hết." |

**Alt+Tab về PowerPoint** (để màn hình ở slide 27). Cả nhóm đứng lên cạnh nhau.

**Lời kết (người Demo nói):**
1. "Phần demo đã đi hết quy trình: cấu hình máy, gọi món, thanh toán, hủy món, quầy pha chế và quản lý."
2. "Đây cũng là phần cuối của bài trình bày nhóm 14."
3. "Nhóm em xin chân thành cảm ơn thầy đã hướng dẫn và cảm ơn các bạn đã lắng nghe." *(cả nhóm cúi chào)*

**HẾT.**

---

## PHỤ LỤC – Câu hỏi có thể gặp

Nếu thầy hỏi thêm sau khi demo xong, mỗi bạn trả lời phần mình đã trình bày.

| Câu hỏi | Vai nên trả lời | Gợi ý trả lời |
|---|---|---|
| Tại sao dùng cả SQLite lẫn SQL Server? | Thuyết trình 1 | SQL Server là dữ liệu dùng chung cho mọi máy. SQLite là cache và dữ liệu riêng của từng máy (giỏ hàng, lịch sử, thực đơn offline), giúp app chịu lỗi khi mất mạng. |
| Provider khác setState thế nào? | Thuyết trình 1 | setState chỉ cập nhật một widget. Provider chia sẻ trạng thái (giỏ hàng, thiết bị, thực đơn) cho nhiều màn hình, và notifyListeners cập nhật mọi nơi đang lắng nghe. |
| onUpgrade dùng để làm gì? | Thuyết trình 2 | Khi máy đã cài bản cũ, onUpgrade nâng từng bước: bản 2 thêm bảng local_orders và local_order_items; bản 3 tạo lại cart_items với khoá line_key (món + ghi chú). Lịch sử thanh toán không bị mất. |
| Sửa giá món thì đơn cũ có bị đổi không? | Thuyết trình 2 | Không, vì OrderItems lưu ItemName và UnitPrice tại lúc đặt. |
| Tại sao không dùng real-time? | Demo | Polling 5 giây đơn giản và đủ dùng cho quán nhỏ. Real-time bằng SignalR nằm trong hướng phát triển. |
| Hai khách gọi cùng lúc thì sao? | Demo | Mỗi đơn là một bản ghi riêng gắn với phiên ngồi bàn (TableSessions). Bếp nhận theo thứ tự thời gian đặt. |
| Khách hủy món đã thanh toán thì tiền xử lý sao? | Demo | Quầy đồng ý thì máy chủ trừ tiền món đó khỏi tổng đơn (TotalAmount) và cộng lại số phần (StockQty); ngoài thực tế quán sẽ hoàn tiền cho khách. Món đang pha thì quầy từ chối. |
| Đổi vai trò có an toàn không? | Demo | Đổi vai trò và nút Back ở màn chính đều hỏi mật khẩu quản lý. Đây là mức bảo vệ cơ bản; hướng phát triển là đăng nhập tài khoản quản trị qua API. |
