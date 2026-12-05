import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/device_provider.dart';
import '../theme/app_theme.dart';

/// Hỏi mật khẩu rồi về màn chọn vai trò (SetupScreen).
Future<void> doiVaiTro(BuildContext context) async {
  final ctrl = TextEditingController();
  final device = context.read<DeviceProvider>();
  final navigator = Navigator.of(context);
  final messenger = ScaffoldMessenger.of(context);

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
  final matKhau = ctrl.text;
  if (ok != true) return;

  if (device.checkExitPassword(matKhau)) {
    // Đóng mọi màn phụ (lịch sử thanh toán...) trước khi về chọn vai trò
    navigator.popUntil((r) => r.isFirst);
    await device.resetConfig(); // main.dart thấy isConfigured = false -> SetupScreen
  } else {
    messenger.showSnackBar(
      const SnackBar(content: Text('Mật khẩu không đúng'), backgroundColor: AppColors.rust),
    );
  }
}

class DoiVaiTroButton extends StatelessWidget {
  const DoiVaiTroButton({super.key});

  @override
  Widget build(BuildContext context) {
    return NutIcon(
      icon: Icons.logout_rounded,
      tooltip: 'Đổi vai trò thiết bị',
      onPressed: () => doiVaiTro(context),
    );
  }
}

/// Nút Back của điện thoại ở màn chính sẽ hỏi mật khẩu để về chọn vai trò,
/// thay vì thoát app.
class ChanBackVeChonVaiTro extends StatelessWidget {
  const ChanBackVeChonVaiTro({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) doiVaiTro(context);
      },
      child: child,
    );
  }
}