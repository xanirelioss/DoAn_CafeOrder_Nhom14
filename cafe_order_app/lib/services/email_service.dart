import '../utils/money.dart';
import 'package:mailer/mailer.dart';
import 'package:mailer/smtp_server.dart';
import '../models/order.dart';

class EmailService {
  // Không ghi cứng tài khoản trong mã nguồn. Truyền lúc build/chạy:
  //   flutter run --dart-define=SMTP_EMAIL=ban@gmail.com --dart-define=SMTP_APP_PASSWORD="xxxx xxxx xxxx xxxx"
  static const String _senderEmail = String.fromEnvironment('SMTP_EMAIL');
  static const String _appPassword = String.fromEnvironment('SMTP_APP_PASSWORD');

  static bool get daCauHinh => _senderEmail.isNotEmpty && _appPassword.isNotEmpty;

  static Future<void> sendInvoiceEmail(
    OrderResponseDto order,
    String recipientEmail,
  ) async {
    if (!daCauHinh) {
      throw Exception('Chưa cấu hình SMTP_EMAIL / SMTP_APP_PASSWORD — bỏ qua gửi email.');
    }
    final smtpServer = gmail(_senderEmail, _appPassword);

    final String itemRows = order.items
        .map(
          (item) =>
              '<tr><td>${item.name}</td><td>${item.quantity}</td><td>${formatVnd(item.price)}</td></tr>',
        )
        .join('');

    final message = Message()
      ..from = Address(_senderEmail, 'Cafe Order')
      ..recipients.add(recipientEmail)
      ..subject = 'Hóa đơn thanh toán - Đơn hàng #${order.orderId}'
      ..html =
          """
        <div style="font-family: Arial, sans-serif; max-width: 600px; margin: auto; padding: 20px; border: 1px solid #ddd; border-radius: 10px;">
          <h1 style="color: #5D4037; text-align: center;">Cảm ơn bạn đã sử dụng dịch vụ!</h1>
          <hr>
          <p><strong>Bàn:</strong> ${order.tableCode}</p>
          <p><strong>Mã đơn hàng:</strong> ${order.orderId}</p>
          <p><strong>Ngày:</strong> ${order.orderDate.toString().split('.')[0]}</p>
          <table border="1" cellpadding="10" style="width: 100%; border-collapse: collapse; margin-top: 20px;">
            <thead style="background-color: #f5f5f5;">
              <tr>
                <th style="text-align: left;">Món</th>
                <th>SL</th>
                <th>Giá</th>
              </tr>
            </thead>
            <tbody>
              $itemRows
            </tbody>
          </table>
          <h3 style="text-align: right; margin-top: 20px;">Tổng cộng: ${formatVnd(order.totalAmount)}</h3>
          <hr>
          <p style="text-align: center; color: #888;">Chúc bạn một ngày tốt lành!</p>
        </div>
      """;

    try {
      await send(message, smtpServer);
    } catch (e) {
      // ignore: avoid_print
      print('Gửi email thất bại: $e');
      rethrow;
    }
  }
}
