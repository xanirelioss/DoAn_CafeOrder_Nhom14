import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/device_provider.dart';

/// Nút đổi vai trò máy (Order / Bếp / Admin).
/// Hỏi mật khẩu trước để khách ngồi ở bàn không tự đổi được.
class DoiVaiTroButton extends StatelessWidget {
  const DoiVaiTroButton({super.key, this.color = Colors.brown});

  final Color color;

  Future<void> _hoiMatKhau(BuildContext context) async {
    final ctrl = TextEditingController();
    final device = context.read<DeviceProvider>();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Đổi vai trò thiết bị'),
        content: TextField(
          controller: ctrl,
          obscureText: true,
          autofocus: true,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'Mật khẩu quản lý'),
          onSubmitted: (_) => Navigator.pop(ctx, true),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Huỷ')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Xác nhận')),
        ],
      ),
    );
    // KHÔNG gọi ctrl.dispose() ở đây: showDialog trả kết quả ngay khi pop,
    // nhưng hộp thoại vẫn đang chạy hiệu ứng đóng và TextField vẫn dùng ctrl.
    // Controller cục bộ này sẽ được thu gom rác khi không còn ai tham chiếu.
    final matKhau = ctrl.text;
    if (ok != true) return;

    if (device.checkExitPassword(matKhau)) {
      await device.resetConfig(); // main.dart thấy isConfigured = false -> về SetupScreen
    } else if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Sai mật khẩu'), backgroundColor: Colors.red),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: Icon(Icons.logout_rounded, color: color),
      tooltip: 'Đổi vai trò thiết bị',
      onPressed: () => _hoiMatKhau(context),
    );
  }
}
