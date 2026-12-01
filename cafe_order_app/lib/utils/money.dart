import 'package:intl/intl.dart';

final _vnd = NumberFormat('#,##0', 'vi_VN');

/// 29000 -> "29.000 đ"
extension TienViet on num {
  String get vnd => '${_vnd.format(this)} đ';

  /// Dùng trong PDF (font mặc định của gói pdf không có chữ "đ")
  String get vndPdf => '${_vnd.format(this)} VND';
}

/// Dạng hàm — dùng được cả khi biến có kiểu dynamic.
String formatVnd(dynamic so) => (so as num).vnd;
String formatVndPdf(dynamic so) => (so as num).vndPdf;
