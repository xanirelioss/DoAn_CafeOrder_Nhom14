import 'package:flutter/material.dart';
import '../utils/money.dart';
import '../theme/app_theme.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:provider/provider.dart';
import '../providers/cart_provider.dart';
import '../services/api_service.dart';
import '../services/email_service.dart';
import '../data/local_order_repository.dart';

class PaymentPopup extends StatefulWidget {
  final double amount;
  final String tableCode;

  const PaymentPopup({
    super.key,
    required this.amount,
    required this.tableCode,
  });

  @override
  State<PaymentPopup> createState() => _PaymentPopupState();
}

class _PaymentPopupState extends State<PaymentPopup> {
  final AudioPlayer _audioPlayer = AudioPlayer();
  final TextEditingController _emailController = TextEditingController();
  bool _isProcessing = false;

  @override
  void initState() {
    super.initState();
    _initAudio();
  }

  void _initAudio() {
    final audioContext = AudioContext(
      android: const AudioContextAndroid(
        isSpeakerphoneOn: true,
        stayAwake: true,
        contentType: AndroidContentType.sonification,
        usageType: AndroidUsageType.notification,
        audioFocus: AndroidAudioFocus.gainTransientMayDuck,
      ),
      iOS: AudioContextIOS(
        category: AVAudioSessionCategory.playAndRecord,
        options: const {
          AVAudioSessionOptions.defaultToSpeaker,
          AVAudioSessionOptions.mixWithOthers,
        },
      ),
    );
    AudioPlayer.global.setAudioContext(audioContext);
  }

  @override
  void dispose() {
    _audioPlayer.dispose();
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _handlePaymentSuccess() async {
    setState(() {
      _isProcessing = true;
    });

    try {
      final cart = Provider.of<CartProvider>(context, listen: false);
      final items = cart.items.values.toList();
      final email = _emailController.text.trim();
      
      // 1. Gửi dữ liệu về Backend
      final createdOrder = await ApiService.postOrder(
        widget.tableCode, 
        items, 
        widget.amount,
        customerEmail: email.isNotEmpty ? email : null,
      );

      // 1b. Lưu đơn vào SQLite trên máy (lịch sử thanh toán offline)
      try {
        await LocalOrderRepository().them(
          serverOrderId: createdOrder.orderId,
          tableCode: widget.tableCode,
          total: widget.amount,
          customerEmail: email.isNotEmpty ? email : null,
          items: items,
        );
      } catch (e) {
        debugPrint('Lỗi lưu lịch sử SQLite: $e');
      }

      // 2. Gửi Email hóa đơn (nếu có email)
      if (email.isNotEmpty) {
        EmailService.sendInvoiceEmail(createdOrder, email).catchError((e) {
          debugPrint('Lỗi gửi email: $e');
        });
      }

      // 3. Play "Ting Ting" sound
      try {
        await _audioPlayer.play(AssetSource('sounds/tingting.mp3'));
      } catch (e) {
        debugPrint('Error playing sound: $e');
      }

      if (mounted) {
        // 4. Clear cart
        cart.clearCart();

        // 5. Show success message
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Thanh toán thành công. Đơn đã được gửi tới quầy pha chế.'),
          ),
        );

        // 6. Close popup, returning the created order so we can track it
        Navigator.of(context).pop(createdOrder);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Không gửi được đơn: ${e.toString().replaceAll('Exception: ', '')}'),
            backgroundColor: AppColors.rust,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Dữ liệu QR mô phỏng (chưa nối cổng thanh toán thật)
    final String qrData = 'PAYMENT|${widget.tableCode}|${widget.amount.toStringAsFixed(0)}';

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(28, 28, 28, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('BÀN ${widget.tableCode}', textAlign: TextAlign.center, style: AppText.eyebrow()),
              const SizedBox(height: 8),
              Text('Thanh toán', textAlign: TextAlign.center, style: AppText.display(26)),
              const SizedBox(height: 6),
              Text(formatVnd(widget.amount), textAlign: TextAlign.center, style: AppText.price(22)),
              const SizedBox(height: 22),
              Center(
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    border: Border.all(color: AppColors.line),
                    borderRadius: BorderRadius.circular(AppTheme.radius),
                  ),
                  child: QrImageView(
                    data: qrData,
                    version: QrVersions.auto,
                    size: 180,
                    eyeStyle: const QrEyeStyle(eyeShape: QrEyeShape.square, color: AppColors.espresso),
                    dataModuleStyle: const QrDataModuleStyle(
                      dataModuleShape: QrDataModuleShape.square,
                      color: AppColors.espresso,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                _isProcessing ? 'Đang gửi đơn tới quầy…' : 'Mã QR mô phỏng — bấm xác nhận để hoàn tất',
                textAlign: TextAlign.center,
                style: AppText.body(13, color: AppColors.muted),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'Email nhận hoá đơn',
                  helperText: 'Không bắt buộc',
                  prefixIcon: Icon(Icons.mail_outline, size: 20, color: AppColors.muted),
                ),
              ),
              const SizedBox(height: 22),
              ElevatedButton(
                onPressed: _isProcessing ? null : _handlePaymentSuccess,
                child: _isProcessing
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.cream),
                      )
                    : const Text('Xác nhận đã thanh toán'),
              ),
              const SizedBox(height: 6),
              TextButton(
                onPressed: _isProcessing ? null : () => Navigator.of(context).pop(),
                child: const Text('Huỷ'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
