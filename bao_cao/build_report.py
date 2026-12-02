# -*- coding: utf-8 -*-
"""Dựng báo cáo đồ án từ file mẫu: giữ bìa + định dạng, viết lại nội dung."""
import copy, sys
import docx
from docx.shared import Cm, Pt, RGBColor
from docx.enum.text import WD_ALIGN_PARAGRAPH, WD_BREAK
from docx.oxml.ns import qn
from docx.oxml import OxmlElement
from docx.text.paragraph import Paragraph
from docx.table import Table

TEMPLATE = sys.argv[1]
OUT = sys.argv[2]
import os
HINH = os.path.join(os.path.dirname(os.path.abspath(__file__)), "hinh")

d = docx.Document(TEMPLATE)
body = d.element.body
W = qn  # alias
ch = list(body.iterchildren())

# ------------------------------------------------------------------ BÌA
MEMBERS = [("Cù Văn Vĩ An", "2001230005"),
           ("Nguyễn Hữu Thiện", "2001230925"),
           ("Nguyễn Đức Tài", "2001230770")]
GVHD = "TS. Trần Xuân Thanh Phúc"


def set_par_text(p, text):
    runs = p.runs
    runs[0].text = text
    for r in runs[1:]:
        r._r.getparent().remove(r._r)


for base in (0, 28):  # hai trang bìa (bìa cứng + bìa lót)
    p_sv = Paragraph(ch[base + 16], d)          # "SINH VIÊN THỰC HIỆN:"
    set_par_text(p_sv, "SINH VIÊN THỰC HIỆN (NHÓM 14):")
    # Dòng GVHD: sao chép định dạng dòng "SINH VIÊN THỰC HIỆN" vào ô trống ngay trên
    gv = copy.deepcopy(ch[base + 16])
    ch[base + 15].addprevious(gv)
    ch[base + 15].getparent().remove(ch[base + 15])
    set_par_text(Paragraph(gv, d), "GIẢNG VIÊN HƯỚNG DẪN: " + GVHD)
    for k, (ten, mssv) in enumerate(MEMBERS):
        set_par_text(Paragraph(ch[base + 17 + k], d), f"\t{k+1}. {ten}\t- {mssv}")
    ch[base + 20].getparent().remove(ch[base + 20])   # thành viên thứ 4 không còn
    # giữ số dòng của trang bìa: chèn lại một dòng trống
    ch[base + 21].addprevious(copy.deepcopy(ch[base + 21]))
    set_par_text(Paragraph(ch[base + 25], d), "TP. HỒ CHÍ MINH, tháng 12 năm 2026")

# ------------------------------------------------------------------ BẢNG PHÂN CÔNG
Paragraph(ch[56], d).runs  # noqa
set_par_text(Paragraph(ch[56], d),
             "Đề tài: Xây dựng ứng dụng hỗ trợ nhà hàng, quán cà phê quản lý việc order, tính tiền và phục vụ.")
tbl = Table(ch[57], d)
CONG_VIEC = [
    ("Cù Văn Vĩ An - 2001230005",
     "Phân tích nghiệp vụ; thiết kế CSDL SQL Server; xây dựng ASP.NET Core Web API; tích hợp app với API; Chương 1, 3.1–3.4.",
     "Chương 1, 3", "100%"),
    ("Nguyễn Hữu Thiện - 2001230925",
     "Giao diện gọi món, giỏ hàng, thanh toán QR; lưu trữ cục bộ SharedPreferences và SQLite (sqflite); Chương 2.",
     "Chương 2, 3", "100%"),
    ("Nguyễn Đức Tài - 2001230770",
     "Màn hình Bếp (KDS) và Admin; kiểm thử trên máy ảo Android; đánh giá kết quả; slide thuyết trình; Kết luận.",
     "Chương 3, KL", "100%"),
]
rows = tbl.rows
for i, (ten, cv, chg, ht) in enumerate(CONG_VIEC):
    cells = rows[i + 1].cells
    for c, val in zip(cells, [str(i + 1), ten, cv, chg, ht]):
        ps = c.paragraphs
        if ps[0].runs:
            set_par_text(ps[0], val)
        else:
            ps[0].add_run(val)
        for extra in ps[1:]:
            extra._p.getparent().remove(extra._p)
rows[4]._tr.getparent().remove(rows[4]._tr)

# ------------------------------------------------------------------ XOÁ NỘI DUNG CŨ
ch = list(body.iterchildren())
sect_par = None
for i, el in enumerate(ch):
    if el.tag == qn('w:p') and el.find('.//' + qn('w:sectPr')) is not None:
        sect_par = i
        break
final_sectpr = ch[-1]
assert final_sectpr.tag == qn('w:sectPr')
# tìm vị trí bảng phân công + 1 đoạn trống
tbl_idx = [i for i, el in enumerate(ch) if el is tbl._tbl][0]
for el in ch[tbl_idx + 1: sect_par]:      # mục lục cũ + danh mục hình cũ
    body.remove(el)
for el in ch[sect_par + 1: -1]:           # toàn bộ chương cũ
    body.remove(el)
sect_el = ch[sect_par]

# ------------------------------------------------------------------ HELPERS
BODY_PPR = OxmlElement('w:pPr')
_sp = OxmlElement('w:spacing'); _sp.set(qn('w:before'), '120'); _sp.set(qn('w:after'), '120')
_sp.set(qn('w:line'), '360'); _sp.set(qn('w:lineRule'), 'auto')
_jc = OxmlElement('w:jc'); _jc.set(qn('w:val'), 'both')
_ind = OxmlElement('w:ind'); _ind.set(qn('w:firstLine'), '567')
BODY_PPR.append(_sp); BODY_PPR.append(_ind); BODY_PPR.append(_jc)

anchor = [None]   # phần tử mà nội dung mới sẽ được chèn TRƯỚC nó


def _insert(el):
    anchor[0].addprevious(el)
    return el


def new_p(style=None):
    p = OxmlElement('w:p')
    _insert(p)
    para = Paragraph(p, d)
    if style:
        para.style = d.styles[style]
    return para


def add_runs(para, text, size=None):
    """Hỗ trợ **in đậm** và `code` đơn giản."""
    import re
    for part in re.split(r'(\*\*[^*]+\*\*|`[^`]+`)', text):
        if not part:
            continue
        if part.startswith('**'):
            r = para.add_run(part[2:-2]); r.bold = True
        elif part.startswith('`'):
            r = para.add_run(part[1:-1]); r.font.name = 'Consolas'
            r._r.get_or_add_rPr().get_or_add_rFonts().set(qn('w:hAnsi'), 'Consolas')
        else:
            r = para.add_run(part)
        if size:
            r.font.size = Pt(size)


def H1(t, page_break=True):
    if page_break:
        pb = new_p(); pb.add_run().add_break(WD_BREAK.PAGE)
    p = new_p('Heading 1'); p.add_run(t)


def H2(t):
    p = new_p('Heading 2'); p.add_run(t)


def H3(t):
    p = new_p('Heading 3'); p.add_run(t)


def P(t):
    p = new_p('Normal')
    p._p.insert(0, copy.deepcopy(BODY_PPR))
    add_runs(p, t)
    return p


def B(t):
    p = new_p('Normal')
    ppr = copy.deepcopy(BODY_PPR)
    ppr.remove(ppr.find(qn('w:ind')))
    num = OxmlElement('w:numPr')
    il = OxmlElement('w:ilvl'); il.set(qn('w:val'), '0')
    nid = OxmlElement('w:numId'); nid.set(qn('w:val'), '13')
    num.append(il); num.append(nid)
    ppr.insert(0, num)
    ppr.find(qn('w:spacing')).set(qn('w:before'), '0')
    ppr.find(qn('w:spacing')).set(qn('w:after'), '60')
    p._p.insert(0, ppr)
    add_runs(p, t)


def _field(para, instr, placeholder):
    def fc(t):
        r = OxmlElement('w:r'); f = OxmlElement('w:fldChar'); f.set(qn('w:fldCharType'), t); r.append(f); return r
    para._p.append(fc('begin'))
    r = OxmlElement('w:r'); it = OxmlElement('w:instrText'); it.set(qn('xml:space'), 'preserve'); it.text = f' {instr} '
    r.append(it); para._p.append(r)
    para._p.append(fc('separate'))
    para.add_run(placeholder)
    para._p.append(fc('end'))


_dem = {}


def CAPTION(t, kind='Hình'):
    p = new_p('Caption')
    p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    _dem[kind] = _dem.get(kind, 0) + 1
    r = p.add_run(kind + ' '); r.font.size = Pt(12); r.italic = True
    _field(p, f'SEQ {kind} \\* ARABIC', str(_dem[kind]))
    for rr in p.runs[1:]:
        rr.font.size = Pt(12); rr.italic = True
    r = p.add_run(': ' + t); r.font.size = Pt(12); r.italic = True
    # màu chữ đen cho chú thích
    for rr in p.runs:
        rr.font.color.rgb = RGBColor(0, 0, 0)


def IMG(path, width_cm, caption):
    p = new_p('Normal'); p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    p.paragraph_format.keep_with_next = True
    p.add_run().add_picture(path, width=Cm(width_cm))
    CAPTION(caption)


def _no_borders(table):
    tblPr = table._tbl.tblPr
    b = OxmlElement('w:tblBorders')
    for side in ('top', 'left', 'bottom', 'right', 'insideH', 'insideV'):
        e = OxmlElement(f'w:{side}'); e.set(qn('w:val'), 'nil'); b.append(e)
    tblPr.append(b)


def IMGS(paths, width_cm, caption):
    t = d.add_table(rows=1, cols=len(paths))
    _insert(t._tbl)
    _no_borders(t)
    t.alignment = 1
    for c, pth in zip(t.rows[0].cells, paths):
        cp = c.paragraphs[0]; cp.alignment = WD_ALIGN_PARAGRAPH.CENTER
        cp.add_run().add_picture(pth, width=Cm(width_cm))
    CAPTION(caption)


def _shade(cell, color):
    tcPr = cell._tc.get_or_add_tcPr()
    shd = OxmlElement('w:shd'); shd.set(qn('w:val'), 'clear'); shd.set(qn('w:color'), 'auto'); shd.set(qn('w:fill'), color)
    tcPr.append(shd)


def TABLE(headers, rows, widths_cm, caption=None, size=11):
    if caption:
        CAPTION(caption, 'Bảng')
    t = d.add_table(rows=1 + len(rows), cols=len(headers))
    _insert(t._tbl)
    t.style = d.styles['Table Grid']
    t.alignment = 1
    for i, row in enumerate([headers] + rows):
        for j, val in enumerate(row):
            c = t.rows[i].cells[j]
            c.width = Cm(widths_cm[j])
            p = c.paragraphs[0]
            add_runs(p, str(val), size=size)
            if i == 0:
                for r in p.runs:
                    r.bold = True
                p.alignment = WD_ALIGN_PARAGRAPH.CENTER
                _shade(c, 'D9E2F3')
    sp = new_p('Normal')  # khoảng trống sau bảng
    return t


def CODE(code):
    t = d.add_table(rows=1, cols=1)
    _insert(t._tbl)
    t.style = d.styles['Table Grid']
    c = t.rows[0].cells[0]
    _shade(c, 'F3F3F3')
    lines = code.strip('\n').split('\n')
    first = True
    for ln in lines:
        p = c.paragraphs[0] if first else c.add_paragraph()
        first = False
        p.paragraph_format.space_after = Pt(0)
        p.paragraph_format.space_before = Pt(0)
        p.paragraph_format.line_spacing = 1.0
        r = p.add_run(ln if ln else ' ')
        r.font.name = 'Consolas'; r.font.size = Pt(9.5)
        r._r.get_or_add_rPr().get_or_add_rFonts().set(qn('w:hAnsi'), 'Consolas')
    new_p('Normal')


# ------------------------------------------------------------------ PHẦN TRƯỚC SECTION BREAK
anchor[0] = sect_el
H1('LỜI CẢM ƠN')
P(f'Nhóm chúng em xin gửi lời cảm ơn chân thành đến thầy **{GVHD}**, giảng viên học phần Lập trình di động, '
  'Khoa Công nghệ Thông tin, Trường Đại học Công Thương TP. Hồ Chí Minh. Thông qua các bài giảng về Dart, '
  'Flutter, lưu trữ dữ liệu trên thiết bị, gọi API RESTful và kiểm thử, thầy đã giúp nhóm có nền tảng '
  'cần thiết để hoàn thành đồ án này.')
P('Trong quá trình thực hiện, do thời gian và kinh nghiệm còn hạn chế nên đồ án khó tránh khỏi thiếu sót. '
  'Nhóm rất mong nhận được những góp ý của thầy để hoàn thiện sản phẩm hơn. Nhóm xin chân thành cảm ơn!')

H1('MỤC LỤC')
p = new_p('Normal')
_field(p, 'TOC \\o "1-3" \\h \\z \\u', 'Nhấn chuột phải vào đây và chọn "Update Field" để cập nhật mục lục.')

H1('DANH MỤC HÌNH ẢNH')
p = new_p('Normal')
_field(p, 'TOC \\h \\z \\c "Hình"', 'Nhấn chuột phải vào đây và chọn "Update Field" để cập nhật danh mục hình.')

H1('DANH MỤC BẢNG')
p = new_p('Normal')
_field(p, 'TOC \\h \\z \\c "Bảng"', 'Nhấn chuột phải vào đây và chọn "Update Field" để cập nhật danh mục bảng.')

H1('DANH MỤC TỪ VIẾT TẮT')
TABLE(['Từ viết tắt', 'Ý nghĩa'], [
    ['API', 'Application Programming Interface – giao diện lập trình ứng dụng'],
    ['REST', 'Representational State Transfer – kiểu kiến trúc dịch vụ web dùng HTTP'],
    ['CRUD', 'Create – Read – Update – Delete (thêm, đọc, sửa, xoá)'],
    ['CSDL', 'Cơ sở dữ liệu'],
    ['KDS', 'Kitchen Display System – màn hình hiển thị cho bếp'],
    ['F&B', 'Food and Beverage – ngành dịch vụ ăn uống'],
    ['POS', 'Point of Sale – hệ thống bán hàng tại quầy'],
    ['EF Core', 'Entity Framework Core – thư viện ORM của .NET'],
    ['JSON', 'JavaScript Object Notation – định dạng trao đổi dữ liệu'],
    ['UI/UX', 'User Interface / User Experience – giao diện / trải nghiệm người dùng'],
], [3.5, 12.5])

# ------------------------------------------------------------------ CÁC CHƯƠNG (section có số trang)
anchor[0] = final_sectpr

H1('CHƯƠNG 1: TỔNG QUAN', page_break=False)
H2('1.1. ĐẶT VẤN ĐỀ')
H3('1.1.1. Hiện trạng chuyển đổi số ngành dịch vụ ăn uống (F&B)')
P('Ngành dịch vụ ăn uống tại Việt Nam có số lượng cơ sở rất lớn, phần đông là quán cà phê, quán ăn quy mô '
  'vừa và nhỏ. Cùng với sự phổ biến của điện thoại thông minh và máy tính bảng giá rẻ, khách hàng ngày càng '
  'quen với việc tự xem thực đơn, gọi món và thanh toán bằng mã QR. Việc số hoá quy trình phục vụ vì thế '
  'không còn là lựa chọn của riêng các chuỗi lớn mà đã trở thành nhu cầu của cả các quán nhỏ.')
H3('1.1.2. Hạn chế của quy trình thủ công và máy POS truyền thống')
P('Ở nhiều quán, nhân viên vẫn ghi order bằng giấy rồi chuyển vào bếp. Cách làm này dễ sai món, thất lạc phiếu '
  'vào giờ cao điểm, khó theo dõi món nào đã xong và mất thời gian tổng hợp doanh thu cuối ngày. Các hệ '
  'thống POS chuyên dụng giải quyết được phần nào nhưng chi phí phần cứng, bản quyền cao và thường gắn với '
  'một loại thiết bị cố định.')
H2('1.2. LÝ DO CHỌN ĐỀ TÀI')
B('**Nhu cầu thực tiễn:** các quán vừa và nhỏ cần một giải pháp gọn nhẹ, chạy trên máy tính bảng Android sẵn có, '
  'chi phí thấp nhưng vẫn đủ các chức năng gọi món, báo bếp, thanh toán và thống kê.')
B('**Phù hợp công nghệ của học phần:** Flutter cho phép viết một mã nguồn Dart duy nhất chạy trên Android và iOS, '
  'giúp nhóm vận dụng trực tiếp các nội dung đã học: widget và bố cục, quản lý màn hình, lưu trữ dữ liệu trên '
  'máy bằng SharedPreferences và SQLite, gọi API RESTful.')
B('**Tổng hợp kiến thức:** đề tài kết hợp kiến thức lập trình di động với cơ sở dữ liệu quan hệ và lập trình '
  'web API, sát với một sản phẩm thực tế.')
H2('1.3. MỤC TIÊU ĐỀ TÀI')
P('**Mục tiêu tổng quát:** xây dựng ứng dụng di động hỗ trợ quán cà phê số hoá quy trình phục vụ, từ lúc khách '
  'gọi món tại bàn, bếp nhận món, khách thanh toán cho đến lúc quản lý xem doanh thu.')
P('**Mục tiêu cụ thể:**')
B('Ứng dụng Flutter với ba vai trò thiết bị: máy gọi món đặt tại bàn, màn hình quầy pha chế và màn hình '
  'quản lý cửa hàng; giao diện hoàn toàn bằng tiếng Việt.')
B('Khách xem thực đơn theo danh mục, thêm món kèm ghi chú, xem giỏ hàng, thanh toán qua mã QR và theo dõi trạng '
  'thái món đang làm.')
B('Bếp nhận danh sách món chờ theo từng bàn, cập nhật trạng thái “đã xong” để báo lại cho khách.')
B('Quản trị viên xem doanh thu theo khoảng thời gian, thêm/sửa/xoá món và xem tồn kho nguyên liệu.')
B('Lưu trữ cục bộ trên thiết bị: SharedPreferences cho cấu hình thiết bị; SQLite (sqflite) cho bộ nhớ đệm '
  'thực đơn, giỏ hàng và lịch sử thanh toán, giúp ứng dụng vẫn dùng được khi mất kết nối máy chủ.')
B('Máy chủ ASP.NET Core Web API kết nối SQL Server, cung cấp dữ liệu dùng chung cho mọi thiết bị.')
H2('1.4. PHẠM VI VÀ GIỚI HẠN ĐỀ TÀI')
P('**Phạm vi:** quy trình phục vụ tại chỗ của một quán cà phê, gồm cấu hình thiết bị, gọi món, báo bếp, '
  'thanh toán, thống kê doanh thu và quản lý thực đơn. Ứng dụng được kiểm thử trên máy ảo Android (Pixel 7, '
  'Android 13) trong Android Studio.')
P('**Giới hạn:**')
B('Thanh toán QR ở mức mô phỏng: ứng dụng sinh mã QR chứa thông tin bàn và số tiền, nhân viên xác nhận '
  '“đã thanh toán”; chưa tích hợp cổng thanh toán của ngân hàng hay ví điện tử.')
B('Đồng bộ giữa các thiết bị dùng cơ chế hỏi lại máy chủ định kỳ (polling) mỗi 5 giây, chưa dùng kết nối '
  'thời gian thực như WebSocket.')
B('Chưa hỗ trợ đặt bàn trực tuyến, chưa kết nối máy in hoá đơn.')
H2('1.5. TỔNG QUAN CÁC CÔNG TRÌNH LIÊN QUAN')
P('Trên thị trường đã có nhiều phần mềm quản lý F&B như KiotViet, MISA CukCuk, iPOS hay Sapo FnB. Các sản '
  'phẩm này đầy đủ chức năng nhưng thu phí theo tháng và hướng tới cửa hàng có quy mô nhất định. Đồ án không '
  'nhằm thay thế các sản phẩm đó mà tập trung xây dựng một phiên bản gọn, mã nguồn rõ ràng, minh hoạ cách '
  'một ứng dụng Flutter kết hợp dữ liệu trên máy (SQLite) với dữ liệu trên máy chủ (REST API).')

# ================================================================== CHƯƠNG 2
H1('CHƯƠNG 2: CƠ SỞ LÝ THUYẾT VÀ CÔNG NGHỆ ÁP DỤNG')
H2('2.1. NGÔN NGỮ DART VÀ FRAMEWORK FLUTTER')
H3('2.1.1. Ngôn ngữ Dart')
P('Dart là ngôn ngữ lập trình hướng đối tượng do Google phát triển, có kiểu tĩnh và **null safety** (biến không '
  'được null trừ khi khai báo rõ bằng dấu `?`). Đồ án sử dụng các đặc điểm chính của Dart: lớp và đối tượng, '
  'factory constructor (`MenuItem.fromJson`, `MenuItem.fromMap`), mixin (`with ChangeNotifier`), extension '
  '(định dạng tiền `29000.vnd` → “29.000 đ”) và record (`(List<LocalOrder>, double)`).')
P('Lập trình **bất đồng bộ** là nền tảng của mọi thao tác mạng và cơ sở dữ liệu: một `Future` đại diện cho kết '
  'quả sẽ có trong tương lai, từ khoá `async`/`await` giúp viết mã chờ kết quả mà không làm đứng giao diện. '
  '`Timer.periodic` được dùng để tải lại hàng đợi bếp và trạng thái đơn hàng mỗi 5 giây.')
H3('2.1.2. Framework Flutter')
P('Flutter là bộ công cụ giao diện mã nguồn mở của Google, dùng một mã nguồn Dart để xây dựng ứng dụng cho '
  'Android, iOS, web và desktop. Mọi thành phần giao diện trong Flutter đều là **widget**: '
  '`StatelessWidget` cho phần không đổi, `StatefulWidget` kết hợp `setState()` cho phần thay đổi theo dữ liệu. '
  'Flutter tự vẽ giao diện bằng engine riêng nên hiển thị giống nhau trên mọi thiết bị, và hỗ trợ **hot reload** '
  'giúp thấy ngay thay đổi khi lập trình.')
P('Các widget bố cục và màn hình được dùng trong đồ án: `Scaffold`, `AppBar`, `Row`, `Column`, `Stack`, '
  '`GridView` (thực đơn lưới 2 cột), `ListView` (giỏ hàng, lịch sử), `BottomNavigationBar` (danh mục), '
  '`TabBar`/`TabBarView` (trang quản trị), `showModalBottomSheet`, `AlertDialog` (hộp thoại xác nhận), '
  '`Dismissible` (vuốt để xoá) và `Navigator.push` để chuyển màn hình.')
H2('2.2. QUẢN LÝ TRẠNG THÁI VỚI PROVIDER')
P('Khi nhiều màn hình cùng dùng chung dữ liệu (giỏ hàng hiển thị ở cả thực đơn, nút giỏ hàng và màn hình thanh '
  'toán), việc truyền dữ liệu qua tham số trở nên rườm rà. Đồ án dùng gói **provider**: lớp trạng thái kế thừa '
  '`ChangeNotifier` và gọi `notifyListeners()` khi dữ liệu đổi; widget dùng `Consumer` hoặc `Provider.of` để '
  'tự vẽ lại. Ba provider chính được khai báo trong `MultiProvider` ở `main.dart`:')
TABLE(['Provider', 'Vai trò'], [
    ['DeviceProvider', 'Đọc/ghi vai trò thiết bị và mã bàn bằng SharedPreferences; quyết định màn hình khởi động.'],
    ['CartProvider', 'Quản lý giỏ hàng (thêm, sửa số lượng, ghi chú, xoá); ghi xuống bảng SQLite `cart_items`.'],
    ['MenuProvider', 'Tải và giữ danh sách món; cập nhật giá trong giỏ khi quản trị viên đổi giá.'],
], [4, 12], 'Các provider trong ứng dụng')
H2('2.3. LƯU TRỮ DỮ LIỆU TRÊN THIẾT BỊ')
H3('2.3.1. SharedPreferences')
P('`shared_preferences` lưu các cặp khoá – giá trị đơn giản (chuỗi, số, bool) vào bộ nhớ của ứng dụng, phù hợp '
  'với cài đặt nhỏ. Trong đồ án, `DeviceProvider` lưu khoá `role` (order / kitchen / admin) và `tableCode`. '
  'Nhờ vậy, sau khi cấu hình một lần, máy tính bảng tự mở đúng màn hình mỗi lần khởi động.')
H3('2.3.2. SQLite và thư viện sqflite')
P('SQLite là hệ quản trị CSDL quan hệ nhúng: toàn bộ CSDL là một file nằm trong ứng dụng, không cần máy chủ. '
  'Gói **sqflite** cho phép Flutter tạo bảng, chạy câu lệnh SQL, truy vấn có tham số (`whereArgs`), batch và '
  'transaction. Theo đúng cách tổ chức trong giáo trình, đồ án gom việc mở CSDL vào **một lớp duy nhất** '
  '`DatabaseHelper` (singleton) và tách truy vấn của từng bảng ra các lớp **Repository**:')
B('`DatabaseHelper.instance.database` chỉ mở file `cafe_order.db` một lần, các lần sau dùng lại kết nối.')
B('Hằng `phienBan` là phiên bản cấu trúc CSDL. `onCreate` tạo bảng cho máy cài mới, `onUpgrade` nâng cấp từng '
  'bước cho máy đã cài bản cũ (bản 1 → bản 2 thêm bảng lịch sử) mà **không mất dữ liệu** của người dùng.')
B('`PRAGMA foreign_keys = ON` được bật trong `onOpen` để SQLite kiểm tra khoá ngoại và thực hiện '
  '`ON DELETE CASCADE`.')
B('Ghi nhiều dòng liên quan (một đơn và các món của đơn) được đặt trong `transaction`: lỗi giữa chừng thì '
  'không có dòng nào được ghi.')
P('Cấu trúc bảng SQLite được thiết kế và chạy thử trên công cụ trực tuyến **sqliteonline.com** trước khi đưa vào '
  'mã nguồn (file `docs/sqlite_schema.sql` trong project).')
H2('2.4. GIAO TIẾP VỚI MÁY CHỦ QUA REST API')
P('Dữ liệu dùng chung giữa nhiều thiết bị (thực đơn, đơn hàng, hàng đợi bếp, doanh thu) được đặt trên máy chủ. '
  'Ứng dụng dùng gói **http** gửi các yêu cầu GET/POST/PUT/DELETE tới API, nhận về JSON và chuyển thành đối '
  'tượng Dart bằng `jsonDecode` và các hàm `fromJson`. Mỗi yêu cầu có thời gian chờ tối đa 10 giây; khi lỗi mạng, '
  'ứng dụng hiển thị thông báo và chuyển sang dữ liệu đã lưu trong SQLite nếu có.')
P('Trên máy ảo Android, địa chỉ `10.0.2.2` trỏ về máy tính đang chạy máy ảo, nên ứng dụng gọi API qua '
  '`http://10.0.2.2:5049/api`. Khi chạy trên điện thoại thật, địa chỉ được đổi bằng tham số '
  '`--dart-define=API_URL=...` mà không cần sửa mã.')
H2('2.5. MÁY CHỦ ASP.NET CORE WEB API VÀ SQL SERVER')
P('Phía máy chủ được xây dựng bằng **ASP.NET Core 8 Web API**. Mỗi nhóm chức năng là một Controller '
  '(MenuItems, Tables, TableSessions, Orders, Kitchen, Reports, Ingredients…). **Entity Framework Core** ánh xạ '
  'bảng SQL Server thành lớp C#, kết hợp gọi thủ tục lưu trữ cho các nghiệp vụ nhiều bước như tạo đơn và cập '
  'nhật hàng đợi bếp. Mọi phản hồi có chung dạng `{ success, message, data }`. Swagger được bật để thử API '
  'trực tiếp trên trình duyệt.')
H2('2.6. MÔI TRƯỜNG PHÁT TRIỂN')
TABLE(['Thành phần', 'Phiên bản / Ghi chú'], [
    ['Hệ điều hành', 'Windows 11'],
    ['IDE ứng dụng di động', 'Android Studio 2026.2.1 (có plugin Flutter, Dart); Visual Studio Code'],
    ['Flutter SDK / Dart', 'Flutter 3.47 (kênh stable), Dart 3'],
    ['Thiết bị kiểm thử', 'Máy ảo Android Pixel 7 – Android 13 (API 33)'],
    ['IDE máy chủ', 'Visual Studio 2022, .NET 8 SDK'],
    ['CSDL máy chủ', 'Microsoft SQL Server (LocalDB / SQL Server 2019+)'],
    ['CSDL trên máy', 'SQLite qua gói sqflite; thiết kế thử trên sqliteonline.com'],
    ['Kiểm thử API', 'Swagger UI, Postman'],
], [5, 11], 'Môi trường phát triển')
TABLE(['Gói (pub.dev)', 'Công dụng trong đồ án'], [
    ['provider', 'Quản lý trạng thái dùng chung (giỏ hàng, thiết bị, thực đơn)'],
    ['shared_preferences', 'Lưu vai trò thiết bị và mã bàn'],
    ['sqflite, path', 'CSDL SQLite trên máy: cache thực đơn, giỏ hàng, lịch sử thanh toán'],
    ['http', 'Gọi REST API'],
    ['qr_flutter', 'Sinh mã QR thanh toán'],
    ['audioplayers', 'Phát âm thanh “ting ting” khi thanh toán xong / món đã làm xong'],
    ['mailer', 'Gửi hoá đơn qua email (tuỳ chọn cấu hình)'],
    ['pdf, printing', 'Tạo hoá đơn PDF'],
    ['intl', 'Định dạng tiền tệ, ngày giờ'],
    ['google_fonts', 'Phông chữ Playfair Display (tiêu đề) và Be Vietnam Pro (nội dung), hiển thị đúng dấu tiếng Việt'],
    ['flutter_localizations', 'Việt hoá các thành phần hệ thống như bộ chọn ngày'],
], [5, 11], 'Các thư viện Flutter sử dụng')
H2('2.7. KIẾN TRÚC TỔNG THỂ HỆ THỐNG')
P('Hệ thống theo mô hình **Client – Server** ba lớp:')
B('**Lớp ứng dụng (Flutter):** một ứng dụng duy nhất cài trên mọi máy tính bảng; vai trò được chọn lúc cài đặt. '
  'Bên trong chia thành `screens` (giao diện), `providers` (trạng thái), `services` (gọi API, email, PDF), '
  '`data` (SQLite) và `models` (lớp dữ liệu).')
B('**Lớp dịch vụ (ASP.NET Core Web API):** nhận yêu cầu HTTP, kiểm tra dữ liệu, thực thi nghiệp vụ.')
B('**Lớp dữ liệu (SQL Server):** lưu dữ liệu dùng chung cho cả quán.')
P('Bên cạnh đó, mỗi thiết bị có một CSDL SQLite riêng. Luồng dữ liệu: khi có mạng, ứng dụng lấy thực đơn từ API '
  'và đồng thời ghi một bản sao vào SQLite; khi mất mạng, ứng dụng đọc bản sao này. Giỏ hàng được ghi xuống '
  'SQLite ngay khi thay đổi; khi thanh toán thành công, đơn được gửi lên API và một bản lưu vào lịch sử trên máy.')
CODE('''
lib/
├── main.dart                  # MultiProvider + chọn màn hình theo vai trò
├── data/                      # SQLite (sqflite)
│   ├── database_helper.dart   # mở CSDL, onCreate / onUpgrade
│   ├── menu_cache_repository.dart
│   ├── cart_repository.dart
│   └── local_order_repository.dart
├── models/                    # MenuItem, Order, Report...
├── providers/                 # DeviceProvider, CartProvider, MenuProvider
├── services/                  # ApiService, EmailService, PdfService
├── screens/
│   ├── setup/                 # chọn vai trò, chọn bàn
│   ├── order/                 # thực đơn, giỏ hàng, lịch sử SQLite
│   ├── kitchen/               # màn hình bếp
│   └── admin/                 # doanh thu, CRUD món, kho
├── widgets/                   # payment_popup (thanh toán QR), doi_vai_tro_button
├── theme/app_theme.dart       # bảng màu, phông chữ, theme dùng chung
└── utils/money.dart           # định dạng tiền Việt
''')
CAPTION('Cấu trúc thư mục mã nguồn ứng dụng Flutter')

# ================================================================== CHƯƠNG 3
H1('CHƯƠNG 3: PHÂN TÍCH, THIẾT KẾ VÀ CÀI ĐẶT HỆ THỐNG')
H2('3.1. PHÂN TÍCH NGHIỆP VỤ')
H3('3.1.1. Quy trình nghiệp vụ tổng thể')
B('**Bước 1 – Cấu hình thiết bị:** lần đầu mở ứng dụng, nhân viên chọn vai trò; nếu là máy tại bàn thì chọn '
  'thêm mã bàn (danh sách bàn lấy từ API). Cấu hình được lưu bằng SharedPreferences.')
B('**Bước 2 – Khách gọi món:** khách xem thực đơn theo danh mục, chọn số lượng, ghi chú (ví dụ “ít đường”) và '
  'thêm vào giỏ. Giỏ hàng được lưu ngay xuống SQLite.')
B('**Bước 3 – Thanh toán:** khách mở giỏ hàng, bấm thanh toán; ứng dụng hiện mã QR và tổng tiền. Sau khi xác '
  'nhận, ứng dụng mở phiên bàn, gửi đơn lên API, lưu đơn vào lịch sử SQLite, phát âm thanh và (nếu có) gửi '
  'hoá đơn qua email.')
B('**Bước 4 – Bếp chế biến:** máy chủ tạo các dòng hàng đợi bếp cho từng món. Màn hình bếp tự tải lại mỗi 5 '
  'giây, gom món theo bàn; đầu bếp đánh dấu món đã xong.')
B('**Bước 5 – Báo món xong:** máy tại bàn theo dõi trạng thái đơn mỗi 5 giây và hiện thông báo kèm âm thanh '
  'khi món đã sẵn sàng.')
B('**Bước 6 – Quản lý:** quản trị viên xem doanh thu và số đơn theo khoảng ngày, quản lý món và tồn kho.')
H3('3.1.2. Tác nhân hệ thống')
TABLE(['Tác nhân', 'Chức năng chính'], [
    ['Khách hàng (máy gọi món tại bàn)', 'Xem thực đơn, quản lý giỏ hàng, thanh toán QR, xem trạng thái món, xem lịch sử thanh toán trên máy'],
    ['Nhân viên pha chế (màn hình quầy)', 'Xem các đơn chờ theo thứ tự và thời gian chờ, tích từng món đã xong'],
    ['Quản trị viên (quản lý cửa hàng)', 'Thống kê doanh thu, thêm/sửa/ngừng bán món, xem nguyên liệu tồn kho'],
], [5.5, 10.5], 'Tác nhân và chức năng')

H2('3.2. THIẾT KẾ CƠ SỞ DỮ LIỆU MÁY CHỦ (SQL SERVER)')
P('CSDL `CafeDB` gồm 15 bảng, chia thành bốn cụm nghiệp vụ. Sơ đồ quan hệ được trình bày ở Hình 2.')
IMG(HINH + r'\00_erd.png', 16, 'Sơ đồ quan hệ thực thể (ERD) của CSDL CafeDB')
TABLE(['Cụm', 'Bảng', 'Mô tả'], [
    ['Order', 'Orders, OrderItems, KitchenQueue', 'Đơn hàng, chi tiết món của đơn, hàng đợi chế biến của bếp'],
    ['Thực đơn & kho', 'Categories, MenuItems, Ingredients, ItemIngredients, StockTransactions',
     'Danh mục, món, nguyên liệu, định lượng nguyên liệu cho mỗi món, lịch sử nhập/xuất kho'],
    ['Thiết bị & phiên', 'Tables, TableSessions, TabletConfig, Admins',
     'Bàn, phiên phục vụ của bàn, cấu hình thiết bị, tài khoản quản trị'],
    ['Thanh toán & báo cáo', 'Payments, DailyRevenue, PrintLog', 'Thanh toán, doanh thu theo ngày, nhật ký in hoá đơn'],
], [3.2, 5.8, 7], 'Các cụm bảng trong CSDL máy chủ')
P('Ngoài bảng, CSDL có các **view** (`vw_TableStatus`, `vw_KitchenQueue`, `vw_MenuWithStock`, '
  '`vw_LowStockIngredients`, `vw_RevenueThisMonth`) và **thủ tục lưu trữ** (`sp_Session_OpenOrGet`, '
  '`sp_Order_CreatePending`, `sp_Kitchen_ItemDone`, `sp_Stats_Revenue`…) để API gọi lại các nghiệp vụ phức tạp.')

H2('3.3. THIẾT KẾ CƠ SỞ DỮ LIỆU TRÊN THIẾT BỊ (SQLITE)')
P('CSDL SQLite `cafe_order.db` nằm trên từng máy tính bảng, gồm 4 bảng. Tên bảng và cột dùng dạng '
  '`snake_case`; kiểu bool được lưu bằng INTEGER 0/1 và thời gian bằng số mili giây (vì SQLite không có kiểu '
  'BOOLEAN và DATETIME riêng).')
TABLE(['Bảng', 'Phiên bản', 'Cột chính', 'Mục đích'], [
    ['menu_cache', '1', 'menu_item_id (PK), name, price, category_name, is_available, cached_at',
     'Bản sao thực đơn; dùng khi mất kết nối máy chủ'],
    ['cart_items', '1', 'menu_item_id (PK), name, price, quantity (CHECK > 0), note',
     'Giỏ hàng hiện tại; tắt ứng dụng không mất'],
    ['local_orders', '2', 'id (PK, AUTOINCREMENT), server_order_id, table_code, total, created_at',
     'Lịch sử đơn đã thanh toán trên máy'],
    ['local_order_items', '2', 'id (PK), local_order_id (FK → local_orders, ON DELETE CASCADE), name, price, quantity',
     'Các món của từng đơn trong lịch sử'],
], [3.3, 1.8, 6.4, 4.5], 'Các bảng SQLite trên thiết bị')
P('Lớp `DatabaseHelper` (rút gọn):')
CODE('''
class DatabaseHelper {
  DatabaseHelper._();
  static final instance = DatabaseHelper._();
  static const tenFile = 'cafe_order.db';
  static const phienBan = 2;   // tăng khi đổi cấu trúc bảng

  Future<Database>? _dangMo;
  Future<Database> get database => _dangMo ??= _mo();

  Future<Database> _mo() async {
    final duongDan = join(await getDatabasesPath(), tenFile);
    return openDatabase(duongDan,
      version: phienBan,
      onCreate: _taoMoi,          // máy cài mới: tạo bản mới nhất
      onUpgrade: _nangCap,        // máy đã có bản cũ: nâng từng bước
      onOpen: (db) => db.execute('PRAGMA foreign_keys = ON'));
  }

  Future<void> _nangCap(Database db, int banCu, int banMoi) async {
    if (banCu < 2) await _lenBan2(db);   // thêm local_orders, local_order_items
  }
}
''')
CAPTION('Lớp DatabaseHelper quản lý kết nối và phiên bản CSDL SQLite')
P('Lưu một đơn thanh toán cùng các món trong một transaction (`LocalOrderRepository.them`):')
CODE('''
return (await _db).transaction((txn) async {
  final id = await txn.insert('local_orders', {
    'server_order_id': serverOrderId, 'table_code': tableCode,
    'total': total, 'created_at': DateTime.now().millisecondsSinceEpoch,
  });
  for (final it in items) {
    await txn.insert('local_order_items', {
      'local_order_id': id, 'menu_item_id': it.menuItemId,
      'name': it.name, 'price': it.price, 'quantity': it.quantity,
    });
  }
  return id;
});
''')
CAPTION('Ghi đơn hàng vào SQLite bằng transaction')

H2('3.4. THIẾT KẾ API')
TABLE(['Phương thức', 'Đường dẫn', 'Chức năng'], [
    ['GET', '/api/menuitems', 'Lấy thực đơn (kèm tên danh mục)'],
    ['POST / PUT / DELETE', '/api/menuitems/{id}', 'Thêm / sửa / xoá món (Admin)'],
    ['GET', '/api/categories', 'Danh sách danh mục'],
    ['GET', '/api/tables', 'Danh sách bàn và trạng thái'],
    ['POST', '/api/tablesessions/open', 'Mở (hoặc lấy) phiên phục vụ của bàn'],
    ['POST', '/api/orders', 'Tạo đơn hàng, sinh hàng đợi bếp'],
    ['GET', '/api/orders/{id}, /api/orders/session/{id}', 'Xem đơn, xem các đơn của một phiên'],
    ['GET', '/api/kitchen/queue', 'Hàng đợi món của bếp'],
    ['PUT', '/api/kitchen/status/{queueId}', 'Cập nhật trạng thái món (done)'],
    ['GET', '/api/reports/summary?from=&to=', 'Tổng doanh thu, số đơn theo khoảng ngày'],
    ['GET', '/api/ingredients', 'Danh sách nguyên liệu và tồn kho'],
], [3.5, 6, 6.5], 'Các API ứng dụng sử dụng')

H2('3.5. GIAO DIỆN VÀ CÀI ĐẶT CHỨC NĂNG')
H3('3.5.1. Cấu hình thiết bị')
P('Màn hình đầu tiên cho chọn một trong ba vai trò. Với vai trò “Máy gọi món tại bàn”, ứng dụng gọi `GET /api/tables` '
  'để hiện danh sách bàn. Khi bấm “Hoàn tất”, `DeviceProvider.setConfig()` lưu vai trò và mã bàn vào '
  'SharedPreferences; `main.dart` dùng `Consumer<DeviceProvider>` để chuyển ngay sang màn hình tương ứng. '
  'Muốn đổi vai trò, bấm nút thoát ở góc trên và nhập mật khẩu quản lý.')
IMGS([HINH + r'\01_chon_vai_tro.png', HINH + r'\02_chon_ban.png'], 6, 'Màn hình chọn vai trò và chọn bàn')
H3('3.5.2. Thực đơn và giỏ hàng')
P('Thực đơn được trình bày như một tờ menu: món chia theo danh mục, mỗi dòng gồm tên, mô tả, giá và nút “+” để '
  'thêm nhanh (nút chuyển thành số lượng khi món đã có trong giỏ); thanh danh mục nằm ngang phía trên. Chạm vào '
  'một món mở `BottomSheet` để chọn số lượng và ghi chú cho quầy pha chế. Thanh giỏ hàng cố định ở cuối màn hình '
  'hiện số món và tổng tiền; giỏ hàng cho tăng/giảm số lượng. Mỗi thay '
  'đổi trong `CartProvider` được ghi xuống bảng `cart_items`; khi mở lại ứng dụng, `loadFromDb()` khôi phục '
  'giỏ hàng. Danh sách món lấy từ API cũng được lưu vào `menu_cache`; nếu không kết nối được máy chủ, ứng dụng '
  'hiển thị thực đơn đã lưu kèm thông báo “Đang ngoại tuyến”.')
IMGS([HINH + r'\03_thuc_don.png', HINH + r'\04_gio_hang.png'], 6, 'Màn hình thực đơn và giỏ hàng')
H3('3.5.3. Thanh toán QR và lịch sử thanh toán trên máy')
P('Màn hình thanh toán sinh mã QR (mô phỏng) bằng `qr_flutter`, hiện tổng tiền và ô nhập email nhận hoá đơn. Khi '
  'bấm “Xác nhận đã thanh toán”, '
  'ứng dụng gửi đơn lên API (`POST /api/orders`), lưu đơn vào SQLite, xoá giỏ hàng, phát âm thanh và bắt đầu '
  'theo dõi trạng thái món. Màn hình “Lịch sử thanh toán” đọc trực tiếp từ CSDL trên máy: danh sách '
  'đơn (truy vấn `JOIN` + `GROUP BY` để đếm số món), doanh thu hôm nay (`SUM`), chạm để xem chi tiết và vuốt '
  'để xoá (có hộp thoại xác nhận, các món tự xoá theo nhờ `ON DELETE CASCADE`).')
IMGS([HINH + r'\05_thanh_toan_qr.png', HINH + r'\06_lich_su_sqlite.png'], 6,
     'Màn hình thanh toán QR và lịch sử thanh toán lưu trong SQLite')
H3('3.5.4. Màn hình quầy pha chế (KDS)')
P('Màn hình quầy pha chế gọi `GET /api/kitchen/queue` mỗi 5 giây bằng `Timer.periodic`, gom các món theo đơn thành '
  'từng thẻ, ghi số bàn và số phút khách đã chờ (quá 10 phút nhãn chuyển sang màu đỏ). Nhân viên chạm vào từng món '
  'để đánh dấu đã xong (`PUT /api/kitchen/status/{id}`); khi mọi món của đơn đã xong, máy chủ chuyển đơn sang '
  'trạng thái hoàn tất. Máy tại bàn nhận thông tin ở lần kiểm tra kế tiếp: báo từng món “đã pha xong” và hiện '
  'hộp thoại “Đồ uống đã sẵn sàng” kèm âm thanh.')
H3('3.5.5. Màn hình quản lý cửa hàng')
P('Màn hình quản lý gồm ba tab: **Doanh thu** (tổng doanh thu, số đơn hoàn tất, số nguyên liệu và số nguyên liệu '
  'sắp hết theo khoảng ngày chọn bằng `showDateRangePicker`), **Thực đơn** (thêm, sửa món có chọn danh mục và ngừng '
  'bán món – xoá mềm, giữ nguyên hoá đơn cũ) và **Kho nguyên liệu** (tồn kho từng nguyên liệu, nhãn “Sắp hết” / '
  '“Đủ dùng”).')
IMGS([HINH + r'\07_bep_kds.png', HINH + r'\09_bao_mon_xong.png'], 6,
     'Màn hình bếp (KDS) và thông báo món đã xong trên máy tại bàn')
IMGS([HINH + r'\08_admin_doanh_thu.png', HINH + r'\10_admin_menu_crud.png', HINH + r'\11_admin_kho.png'], 4.9,
     'Màn hình quản lý – tab doanh thu, thực đơn và kho nguyên liệu')
H3('3.5.6. Thiết kế giao diện')
P('Giao diện theo hướng tối giản, trang nhã, phù hợp không gian quán cà phê. Toàn bộ màu sắc, phông chữ và kiểu '
  'thành phần được khai báo tập trung trong `theme/app_theme.dart`, các màn hình chỉ dùng lại nên giao diện đồng '
  'nhất và dễ thay đổi:')
B('**Màu sắc:** ba tông chính – nâu espresso cho chữ và nút chính, nền kem, điểm nhấn vàng đồng; thêm xanh rêu và '
  'đỏ gạch cho trạng thái “đã xong” và cảnh báo. Không dùng gradient hay bóng đổ đậm.')
B('**Phông chữ:** Playfair Display (có chân) cho tiêu đề và con số lớn, Be Vietnam Pro cho nội dung – hai phông hiển '
  'thị đầy đủ dấu tiếng Việt.')
B('**Bố cục:** đường kẻ mảnh, khoảng trắng rộng, bo góc vừa phải; nhãn nhỏ in hoa phía trên tiêu đề giúp định hướng '
  '(ví dụ “BÀN B01”, “QUẦY PHA CHẾ”).')

H2('3.6. KIỂM THỬ VÀ ĐÁNH GIÁ')
H3('3.6.1. Phương pháp kiểm thử')
P('Nhóm kiểm thử hộp đen trên máy ảo Android Pixel 7 (Android 13) chạy từ Android Studio, máy chủ API và SQL '
  'Server chạy trên cùng máy tính. Dữ liệu trên SQLite được kiểm tra bằng thao tác trên ứng dụng; dữ liệu trên '
  'máy chủ được kiểm tra qua Swagger.')
H3('3.6.2. Các trường hợp kiểm thử')
TABLE(['STT', 'Trường hợp', 'Kết quả mong đợi', 'Kết quả'], [
    ['1', 'Chọn vai trò “Máy gọi món tại bàn”, chọn bàn B02', 'Lưu cấu hình, mở màn hình thực đơn; mở lại app vẫn vào thẳng thực đơn', 'Đạt'],
    ['2', 'Tải thực đơn từ API', 'Hiện 32 món, chia 6 danh mục, giá định dạng “29.000 đ”', 'Đạt'],
    ['3', 'Thêm 2 Cà phê đen + 1 Cà phê sữa', 'Giỏ hàng 93.000 đ', 'Đạt'],
    ['4', 'Tắt hẳn ứng dụng rồi mở lại', 'Giỏ hàng vẫn còn 93.000 đ (đọc từ cart_items)', 'Đạt'],
    ['5', 'Thanh toán đơn', 'Đơn được tạo trên máy chủ, giỏ hàng trống, bếp thấy 2 món của bàn B02', 'Đạt'],
    ['6', 'Mở Lịch sử thanh toán (SQLite)', 'Hiện đơn #2 – 3 món – 93.000 đ; doanh thu hôm nay 93.000 đ', 'Đạt'],
    ['7', 'Vuốt xoá đơn trong lịch sử', 'Hỏi xác nhận; xoá đơn và các món (CASCADE)', 'Đạt'],
    ['8', 'Tắt máy chủ API rồi mở thực đơn', 'Hiện thực đơn từ menu_cache kèm thông báo “Đang ngoại tuyến”', 'Đạt'],
    ['9', 'Bếp đánh dấu món đã xong', 'Máy tại bàn nhận thông báo và âm thanh trong vòng ~5 giây', 'Đạt'],
    ['10', 'Admin xem doanh thu theo tháng', 'Hiện tổng doanh thu, số đơn đúng với dữ liệu máy chủ', 'Đạt'],
], [1.2, 4.8, 7.8, 2.2], 'Kết quả kiểm thử', size=10.5)
H3('3.6.3. Đánh giá')
P('Các luồng nghiệp vụ chính hoạt động đúng trên máy ảo. Việc bổ sung SQLite giúp ứng dụng chịu lỗi tốt hơn: '
  'giỏ hàng không mất khi tắt ứng dụng, thực đơn vẫn xem được khi máy chủ gặp sự cố, và mỗi máy có lịch sử '
  'thanh toán riêng để đối chiếu. Hạn chế còn lại là đồng bộ bằng polling nên có độ trễ tối đa khoảng 5 giây, '
  'và thanh toán QR mới ở mức mô phỏng.')

# ================================================================== KẾT LUẬN
H1('KẾT LUẬN VÀ HƯỚNG PHÁT TRIỂN')
H2('KẾT LUẬN')
P('Đồ án đã xây dựng được ứng dụng Flutter hỗ trợ quán cà phê quản lý order, tính tiền và phục vụ với ba vai '
  'trò: máy tại bàn, màn hình bếp và trang quản trị; kết nối máy chủ ASP.NET Core Web API và SQL Server. Qua đồ '
  'án, nhóm đã vận dụng các nội dung của học phần: ngôn ngữ Dart và lập trình bất đồng bộ; xây dựng giao diện '
  'bằng widget, danh sách, hộp thoại và chuyển màn hình; quản lý trạng thái bằng Provider; lưu trữ trên thiết '
  'bị bằng SharedPreferences và SQLite (thiết kế bảng, nâng cấp phiên bản, CRUD, transaction, khoá ngoại); '
  'và gọi API RESTful có xử lý lỗi.')
H2('HƯỚNG PHÁT TRIỂN')
B('Thay polling bằng kết nối thời gian thực (SignalR/WebSocket) để bếp và khách nhận cập nhật tức thì.')
B('Đồng bộ ngược: khi mất mạng vẫn cho đặt món, lưu đơn chờ trong SQLite và tự gửi lên khi có mạng lại.')
B('Tích hợp thanh toán thật qua VietQR, MoMo hoặc ZaloPay và xác nhận tự động.')
B('Thông báo cục bộ (local notification) khi món đã xong, kể cả khi ứng dụng chạy nền.')
B('Bổ sung đăng nhập cho quản trị viên, biểu đồ doanh thu và kiểm thử tự động (unit test, widget test).')

H1('TÀI LIỆU THAM KHẢO')
for ref in [
    '[1] Trần Xuân Thanh Phúc, Bài giảng Lập trình di động (Dart & Flutter), Khoa CNTT, Trường ĐH Công Thương TP.HCM, 2026.',
    '[2] Giáo trình Dart & Flutter, https://study.techera.vn/dart-flutter/, truy cập 12/2026.',
    '[3] Google, Flutter documentation, https://docs.flutter.dev, truy cập 12/2026.',
    '[4] Google, Dart language tour, https://dart.dev/language, truy cập 12/2026.',
    '[5] sqflite package, https://pub.dev/packages/sqflite, truy cập 12/2026.',
    '[6] shared_preferences package, https://pub.dev/packages/shared_preferences, truy cập 12/2026.',
    '[7] provider package, https://pub.dev/packages/provider, truy cập 12/2026.',
    '[8] http package, https://pub.dev/packages/http, truy cập 12/2026.',
    '[9] SQLite Online, https://sqliteonline.com, truy cập 12/2026.',
    '[10] Microsoft, ASP.NET Core Web API documentation, https://learn.microsoft.com/aspnet/core/web-api, truy cập 12/2026.',
    '[11] Microsoft, Entity Framework Core documentation, https://learn.microsoft.com/ef/core, truy cập 12/2026.',
]:
    p = new_p('Normal'); p.paragraph_format.space_after = Pt(6); add_runs(p, ref)

# Word tự hỏi cập nhật mục lục khi mở file
settings = d.settings.element
uf = OxmlElement('w:updateFields'); uf.set(qn('w:val'), 'true')
settings.append(uf)

d.core_properties.author = 'Cù Văn Vĩ An, Nguyễn Hữu Thiện, Nguyễn Đức Tài'
d.core_properties.title = 'Ứng dụng hỗ trợ nhà hàng, quán cà phê quản lý order, tính tiền và phục vụ'
d.save(OUT)
print('saved', OUT)
