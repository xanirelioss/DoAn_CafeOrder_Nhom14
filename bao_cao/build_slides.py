# -*- coding: utf-8 -*-
"""Sửa slide mẫu: giữ thiết kế, thay nội dung cho đúng với ứng dụng thật."""
import copy, sys
import pptx
from pptx.util import Emu, Inches
from PIL import Image

SRC, OUT = sys.argv[1], sys.argv[2]
import os
H = os.path.join(os.path.dirname(os.path.abspath(__file__)), "hinh")
pr = pptx.Presentation(SRC)
S = lambda n: pr.slides[n - 1]


def shape(slide, sid):
    for sh in slide.shapes:
        if sh.shape_id == sid:
            return sh
    raise KeyError(sid)


def set_lines(slide_no, sid, lines):
    """Thay nội dung, giữ định dạng đoạn/ký tự của đoạn đầu tiên (hoặc đoạn cùng vị trí)."""
    if isinstance(lines, str):
        lines = [lines]
    tf = shape(S(slide_no), sid).text_frame
    paras = list(tf.paragraphs)
    tmpl = [copy.deepcopy(p._p) for p in paras]
    txBody = tf._txBody
    for p in paras:
        txBody.remove(p._p)
    for i, line in enumerate(lines):
        src = tmpl[min(i, len(tmpl) - 1)]
        newp = copy.deepcopy(src)
        txBody.append(newp)
        para = tf.paragraphs[-1]
        runs = para.runs
        if runs:
            runs[0].text = line
            for r in runs[1:]:
                r._r.getparent().remove(r._r)
        else:
            para.add_run().text = line
        # bỏ ngắt dòng mềm còn sót
        for br in newp.findall('{http://schemas.openxmlformats.org/drawingml/2006/main}br'):
            newp.remove(br)


def remove(slide_no, sid):
    sh = shape(S(slide_no), sid)
    sh._element.getparent().remove(sh._element)


def put_images(slide_no, paths, box, gap=0.15):
    """Đặt các ảnh điện thoại cạnh nhau, vừa khít trong box=(left, top, width, height) theo inch."""
    l, t, w, h = box
    n = len(paths)
    ratios = [Image.open(p).size for p in paths]
    # chiều cao chung để tổng chiều rộng vừa box
    hh = h
    total_w = sum(hh * a / b for a, b in ratios) + gap * (n - 1)
    if total_w > w:
        hh = hh * (w - gap * (n - 1)) / (total_w - gap * (n - 1))
        total_w = w
    x = l + (w - total_w) / 2
    for p, (a, b) in zip(paths, ratios):
        ww = hh * a / b
        S(slide_no).shapes.add_picture(p, Inches(x), Inches(t + (h - hh) / 2), Inches(ww), Inches(hh))
        x += ww + gap


def remove_pictures(slide_no):
    for sh in list(S(slide_no).shapes):
        if sh.shape_type == 13:
            sh._element.getparent().remove(sh._element)


# ---------------------------------------------------------------- 1. Bìa
set_lines(1, 8, 'NHÀ HÀNG, QUÁN CÀ PHÊ')
set_lines(1, 9, 'QUẢN LÝ ORDER, TÍNH TIỀN & PHỤC VỤ')
set_lines(1, 10, 'Flutter  ·  SQLite (sqflite)  ·  REST API  ·  SQL Server')
set_lines(1, 12, 'Nhóm 14  ·  GVHD: TS. Trần Xuân Thanh Phúc')
set_lines(2, 2, 'Thành viên nhóm 14')

# ---------------------------------------------------------------- 2. Thành viên
set_lines(2, 9, 'Cù Văn Vĩ An');      set_lines(2, 10, 'MSSV: 2001230005  |  Thành viên')
set_lines(2, 16, 'Nguyễn Hữu Thiện'); set_lines(2, 17, 'MSSV: 2001230925  |  Thành viên')
set_lines(2, 23, 'Nguyễn Đức Tài');   set_lines(2, 24, 'MSSV: 2001230770  |  Thành viên')
set_lines(2, 29, 'GV');               set_lines(2, 30, 'TS. Trần Xuân Thanh Phúc')
set_lines(2, 31, 'Giảng viên hướng dẫn')

# ---------------------------------------------------------------- 5-8. Chương 1
set_lines(5, 14, ['Ghi order bằng giấy → nhầm món, thất lạc phiếu giờ cao điểm',
                  'Máy POS chuyên dụng: chi phí phần cứng và bản quyền cao',
                  'Bếp và bàn khó theo dõi món nào đã xong'])
set_lines(5, 16, '→  Cần một ứng dụng di động gọn nhẹ, chạy trên máy tính bảng Android sẵn có, số hoá quy trình gọi món – báo bếp – thanh toán – thống kê.')
set_lines(6, 11, '02  Một mã nguồn, nhiều nền tảng')
set_lines(6, 12, 'Flutter dùng một mã nguồn Dart chạy được trên Android và iOS; giao diện tự vẽ nên hiển thị giống nhau trên mọi thiết bị.')
set_lines(6, 15, 'Vận dụng trực tiếp nội dung học phần: widget & bố cục, Provider, SharedPreferences, SQLite (sqflite), gọi API RESTful.')
set_lines(7, 9, 'Số hoá quy trình phục vụ tại quán: khách gọi món tại bàn → bếp nhận món → khách thanh toán QR → quản lý xem doanh thu.')
set_lines(7, 11, ['Một app Flutter, 3 vai trò: máy tại bàn, màn hình bếp (KDS), trang quản trị',
                  'Thực đơn theo danh mục, giỏ hàng có ghi chú, thanh toán QR, báo món đã xong',
                  'SharedPreferences lưu cấu hình thiết bị; SQLite lưu cache thực đơn, giỏ hàng, lịch sử thanh toán',
                  'ASP.NET Core Web API + SQL Server làm dữ liệu dùng chung cho mọi thiết bị'])
set_lines(8, 10, ['Gọi món tại bàn, ghi chú món',
                  'Thực đơn theo danh mục',
                  'Thanh toán QR (mô phỏng)',
                  'Bếp: món chờ theo bàn, báo xong',
                  'Admin: doanh thu, CRUD món, kho',
                  'SQLite: cache, giỏ hàng, lịch sử'])
set_lines(8, 14, ['Chưa có cổng thanh toán thật',
                  'Đồng bộ polling 5 giây',
                  'Chưa đặt bàn online, in hoá đơn'])
set_lines(8, 18, ['KiotViet / CukCuk: thu phí, nặng',
                  'Đề tài: gọn, Flutter + SQLite + API'])

# ---------------------------------------------------------------- 9-13. Chương 2
set_lines(9, 5, 'Dart & Flutter  ·  Provider  ·  SharedPreferences & SQLite  ·  REST API')
set_lines(10, 2, 'Dart & Flutter: Nền tảng phát triển ứng dụng')
set_lines(10, 8, ['Framework mã nguồn mở của Google, ngôn ngữ Dart',
                  'Dart: null safety, async/await, Future, mixin, extension',
                  'Mọi thứ là widget: StatelessWidget / StatefulWidget',
                  'Hot reload: thấy thay đổi ngay khi lập trình'])
set_lines(10, 10, ['Một mã nguồn → chạy Android & iOS',
                   'Widget dùng trong đồ án: Scaffold, GridView, ListView, BottomNavigationBar, TabBar, BottomSheet, AlertDialog, Dismissible',
                   'Provider quản lý trạng thái dùng chung (giỏ hàng, thiết bị, thực đơn)'])
set_lines(10, 12, 'Môi trường kiểm thử')
set_lines(10, 14, 'Pixel 7 (máy ảo)');     set_lines(10, 15, 'Android 13 – API 33')
set_lines(10, 17, 'Android Studio');       set_lines(10, 18, '2026.2.1 + Flutter plugin')
set_lines(10, 20, 'Flutter 3.47');         set_lines(10, 21, 'Dart 3 – kênh stable')
set_lines(10, 23, 'Swagger / Postman');    set_lines(10, 24, 'Kiểm thử REST API')

set_lines(11, 2, 'Lưu trữ dữ liệu: trên máy và trên máy chủ')
set_lines(11, 9, 'SharedPreferences')
set_lines(11, 10, ['Lưu cặp khoá – giá trị nhỏ',
                   'Lưu role (order / kitchen / admin) và tableCode',
                   'Mở app là vào đúng màn hình của thiết bị'])
set_lines(11, 13, 'SQLite (sqflite)')
set_lines(11, 14, ['DatabaseHelper singleton, version, onCreate / onUpgrade',
                   'Repository cho từng bảng; transaction, JOIN, SUM',
                   'Cache thực đơn, giỏ hàng, lịch sử thanh toán – dùng được khi mất mạng',
                   'Thiết kế & chạy thử SQL trên sqliteonline.com'])
set_lines(11, 17, 'REST API + SQL Server')
set_lines(11, 18, ['Gói http: GET / POST / PUT / DELETE, JSON',
                   'ASP.NET Core 8 + EF Core + SQL Server',
                   'Dữ liệu dùng chung: thực đơn, đơn, bếp, doanh thu'])

set_lines(12, 8, 'Máy gọi món tại bàn')
set_lines(12, 9, 'Gọi món · Giỏ hàng · Thanh toán QR')
set_lines(12, 12, 'Màn hình quầy pha chế')
set_lines(12, 13, 'Nhận món · Báo món đã xong')
set_lines(12, 16, 'Quản lý cửa hàng')
set_lines(12, 20, 'SQLite trên máy')
set_lines(12, 21, ['menu_cache', 'cart_items', 'local_orders'])
set_lines(12, 24, ['REST API', '(ASP.NET Core 8)'])
set_lines(12, 25, ['SQL Server', 'CafeDB – 15 bảng'])
set_lines(12, 26, 'Luồng: Gọi món (lưu giỏ SQLite) → POST /api/orders → SQL Server → Bếp tải hàng đợi 5s/lần → báo xong → máy tại bàn thông báo → Admin thống kê')

set_lines(13, 10, ['Hệ điều hành: Windows 11',
                   'Flutter 3.47 / Dart 3',
                   'IDE: Android Studio (máy ảo Pixel 7) + VS Code',
                   'Máy chủ: Visual Studio 2022, .NET 8, SQL Server',
                   'Quản lý mã nguồn: Git / GitHub'])
set_lines(13, 14, ['Mỗi vai trò chỉ thấy chức năng của mình',
                   'Thực đơn lưới 2 cột, nút bấm lớn dễ chạm',
                   'Giá tiền định dạng Việt: 29.000 đ',
                   'Hộp thoại xác nhận trước khi xoá'])
set_lines(13, 15, 'Stack công nghệ sử dụng')
for sid, t in zip([17, 19, 21, 23, 25, 27, 29, 31],
                  ['Flutter / Dart', 'Provider', 'sqflite (SQLite)', 'SharedPreferences',
                   'ASP.NET Core API', 'SQL Server', 'http + JSON', 'qr_flutter']):
    set_lines(13, sid, t)

# ---------------------------------------------------------------- 14-18. Chương 3
set_lines(14, 5, 'Nghiệp vụ  ·  Tác nhân  ·  CSDL SQL Server  ·  CSDL SQLite')
set_lines(15, 21, ['5', 'Báo xong'])
set_lines(15, 24, ['5', 'Báo xong'])
set_lines(15, 32, ['Khách hàng', '(máy tại bàn)'])
set_lines(15, 36, ['Nhân viên', 'phục vụ'])
set_lines(15, 40, ['Nhân viên', 'pha chế (KDS)'])
set_lines(15, 44, ['Quản trị viên', '(quản lý)'])
set_lines(15, 37, ['Gọi món giúp khách', 'Theo dõi trạng thái món', '→ Dùng chung máy gọi món tại bàn'])
set_lines(15, 41, ['Xem món chờ theo đơn', 'Đánh dấu món đã xong', '→ Không thấy thông tin tài chính'])
set_lines(15, 45, ['Thực đơn, Kho, Doanh thu', '→ Đổi vai trò thiết bị cần mật khẩu'])

set_lines(16, 8, ' ')
set_lines(16, 9, '15 bảng    4 cụm nghiệp vụ')
set_lines(16, 18, 'Tables, TableSessions, TabletConfig, Admins')

set_lines(17, 2, 'Thiết kế CSDL máy chủ (SQL Server)')
set_lines(17, 9, 'Cụm Order & Thực đơn / Kho')
set_lines(17, 10, ['Orders – OrderItems (1-N); KitchenQueue: mỗi món một dòng chờ bếp',
                   'OrderItems lưu ItemName, UnitPrice tại lúc đặt → lịch sử không đổi khi sửa giá',
                   'MenuItems – Ingredients (N-N) qua ItemIngredients (AmountPerServing)',
                   'MinStock: ngưỡng cảnh báo tồn kho trong Admin'])
set_lines(17, 13, 'Cụm Thiết bị & Phiên  ·  Thanh toán & Báo cáo')
set_lines(17, 14, ['TableSessions: gom các đơn của một lượt khách ngồi bàn',
                   'Payments, DailyRevenue, PrintLog: thanh toán, doanh thu theo ngày, nhật ký in',
                   'View + Stored Procedure: vw_KitchenQueue, sp_Order_CreatePending, sp_Stats_Revenue…'])

set_lines(18, 2, 'Thiết kế CSDL trên thiết bị (SQLite – sqflite)')
set_lines(18, 9, 'cafe_order.db – 4 bảng')
set_lines(18, 10, ['menu_cache (v1): bản sao thực đơn → mất mạng vẫn hiện món',
                   'cart_items (v1): giỏ hàng, quantity CHECK > 0 → tắt app không mất',
                   'local_orders (v2): đơn đã thanh toán trên máy này',
                   'local_order_items (v2): FK → local_orders ON DELETE CASCADE'])
set_lines(18, 13, 'DatabaseHelper & Repository (theo giáo trình)')
set_lines(18, 14, ['DatabaseHelper.instance: chỉ mở CSDL một lần (singleton)',
                   'phienBan = 2: onCreate cho máy mới, onUpgrade nâng từ bản 1 → 2 không mất dữ liệu',
                   'onOpen: PRAGMA foreign_keys = ON',
                   'Lưu đơn + món trong transaction; lịch sử dùng JOIN + GROUP BY, doanh thu dùng SUM'])

# ---------------------------------------------------------------- 19-24. Demo
set_lines(19, 5, 'Cấu hình  ·  Gọi món  ·  Thanh toán QR  ·  SQLite  ·  Quầy pha chế  ·  Quản lý')

remove_pictures(20)
put_images(20, [H + r'\01_chon_vai_tro.png', H + r'\02_chon_ban.png'], (0.45, 1.0, 5.2, 4.3))
set_lines(20, 8, ' '); set_lines(20, 10, ' ')
set_lines(20, 12, ['Mở app → DeviceProvider đọc SharedPreferences',
                   'Chưa có cấu hình → chọn 1 trong 3 vai trò',
                   'Máy gọi món tại bàn → chọn bàn (GET /api/tables)',
                   'Hoàn tất → lưu role + tableCode',
                   'Consumer<DeviceProvider> chuyển ngay sang màn hình đúng vai trò',
                   'Đổi vai trò cần mật khẩu quản lý'])

remove_pictures(21)
put_images(21, [H + r'\03_thuc_don.png', H + r'\04_gio_hang.png'], (0.5, 0.95, 5.4, 4.4))
set_lines(21, 8, ' ')
set_lines(21, 12, ['Thực đơn dạng tờ menu, danh mục nằm ngang',
                   'Nút + thêm nhanh, hiện số lượng đã chọn',
                   'BottomSheet chọn số lượng + ghi chú',
                   'CartProvider + bảng cart_items (SQLite)',
                   'Tắt hẳn app mở lại: giỏ vẫn còn',
                   'Thực đơn lưu vào menu_cache để dùng offline'])

remove_pictures(22)
set_lines(22, 2, 'Demo 03 Thanh toán QR & Lịch sử trên máy (SQLite)')
put_images(22, [H + r'\05_thanh_toan_qr.png', H + r'\06_lich_su_sqlite.png'], (1.5, 0.95, 7.0, 3.8))
set_lines(22, 14, 'Luồng: Thanh toán → QR (qr_flutter) → Xác nhận đã thanh toán → POST /api/orders → lưu đơn vào SQLite (transaction) → xoá giỏ → âm thanh “ting ting” → theo dõi trạng thái món')

set_lines(23, 2, 'Demo 04 Màn hình quầy pha chế (KDS)')
remove_pictures(23)
put_images(23, [H + r'\07_bep_kds.png', H + r'\09_bao_mon_xong.png'], (0.5, 0.95, 5.8, 4.4))
set_lines(23, 12, ['Timer.periodic 5 giây gọi GET /api/kitchen/queue',
                   'Thẻ theo đơn: số bàn, số phút chờ, ghi chú',
                   'Chạm từng món để báo xong: PUT /api/kitchen/status/{id}',
                   'Máy tại bàn kiểm tra trạng thái 5 giây/lần',
                   'Báo từng món + hộp thoại “Đồ uống đã sẵn sàng”'])

set_lines(24, 2, 'Demo 05 Quản lý cửa hàng')
remove_pictures(24)
put_images(24, [H + r'\08_admin_doanh_thu.png', H + r'\10_admin_menu_crud.png', H + r'\11_admin_kho.png'],
           (0.8, 0.95, 8.4, 3.75))
set_lines(24, 14, '3 tab: Doanh thu (theo khoảng ngày)  ·  Thực đơn (thêm / sửa / ngừng bán món)  ·  Kho nguyên liệu (tồn kho, cảnh báo sắp hết)')

# ---------------------------------------------------------------- 25. Kiểm thử
set_lines(25, 7, 'Phương pháp: kiểm thử hộp đen trên máy ảo Pixel 7 (Android 13), API + SQL Server chạy trên cùng máy')
tbl = shape(S(25), 26).table
rows = [
    ['TC01', 'Thêm 2 Cà phê đen + 1 Cà phê sữa, tắt hẳn app rồi mở lại', 'Giỏ hàng vẫn còn 93.000 đ (đọc từ cart_items)', '✓  ĐẠT'],
    ['TC02', 'Thanh toán đơn bàn B02', 'Đơn lên máy chủ, bếp thấy món, lịch sử SQLite có đơn', '✓  ĐẠT'],
    ['TC03', 'Tắt API rồi mở lại app', 'Thực đơn hiện từ menu_cache, có thông báo “Đang ngoại tuyến”', '✓  ĐẠT'],
    ['TC04', 'Bếp đánh dấu món đã xong', 'Máy tại bàn hiện “Đồ uống đã sẵn sàng” trong ~5 giây', '✓  ĐẠT'],
]
for r, vals in zip(list(tbl.rows)[1:], rows):
    for c, v in zip(r.cells, vals):
        tf = c.text_frame
        p = tf.paragraphs[0]
        if p.runs:
            p.runs[0].text = v
            for x in p.runs[1:]:
                x._r.getparent().remove(x._r)
        else:
            p.add_run().text = v
set_lines(25, 10, ['10/10 trường hợp kiểm thử trong báo cáo đạt (cấu hình, thực đơn, giỏ hàng, thanh toán, lịch sử, xoá, offline, bếp, admin)',
                   'SQLite giúp app chịu lỗi tốt: giỏ hàng không mất, thực đơn xem được khi máy chủ gặp sự cố',
                   'Hạn chế: đồng bộ bằng polling (trễ tối đa ~5 giây), thanh toán QR ở mức mô phỏng'])

# ---------------------------------------------------------------- 26. Kết luận
set_lines(26, 8, ['Hoàn thành app Flutter 3 vai trò: bàn, bếp, quản trị',
                  'Vận dụng: widget, Provider, SharedPreferences, SQLite (onUpgrade, transaction, CASCADE), REST API',
                  'Chạy được khi mất kết nối máy chủ nhờ cache SQLite',
                  'Demo trên Android Studio với máy ảo Pixel 7'])
set_lines(26, 11, 'Real-time (SignalR / WebSocket)')
set_lines(26, 12, 'Cập nhật tức thì thay cho polling')
set_lines(26, 14, 'Đồng bộ offline hai chiều')
set_lines(26, 15, 'Đơn chờ trong SQLite, tự gửi khi có mạng')
set_lines(26, 17, 'Thanh toán thật')
set_lines(26, 18, 'VietQR / MoMo / ZaloPay')
set_lines(26, 20, 'Local notification & kiểm thử tự động')
set_lines(26, 21, 'Unit test, widget test')

# ---------------------------------------------------------------- 27. Cảm ơn
set_lines(27, 5, 'Ứng dụng Hỗ trợ Nhà hàng & Quán Cà Phê Quản lý Order  –  GVHD: TS. Trần Xuân Thanh Phúc')
set_lines(27, 6, 'Cù Văn Vĩ An  ·  Nguyễn Hữu Thiện  ·  Nguyễn Đức Tài')
set_lines(27, 7, 'ĐH Công Thương TP. HCM  |  Khoa CNTT  |  Tháng 12/2026')

pr.save(OUT)

# Sửa tên phông bị gõ sai trong file mẫu ("Time s New Roman" -> "Times New Roman")
import zipfile, shutil, os
tmp = OUT + '.tmp'
with zipfile.ZipFile(OUT) as zin, zipfile.ZipFile(tmp, 'w', zipfile.ZIP_DEFLATED) as zout:
    for item in zin.infolist():
        data = zin.read(item.filename)
        if item.filename.endswith('.xml'):
            data = data.replace('Time s New Roman'.encode(), b'Times New Roman')
        zout.writestr(item, data)
shutil.move(tmp, OUT)
print('saved', OUT)
