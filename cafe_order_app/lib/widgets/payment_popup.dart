import 'package:flutter/material.dart';
import '../utils/money.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:provider/provider.dart';
import '../providers/cart_provider.dart';
import '../services/api_service.dart';
import '../services/email_service.dart';
import '../models/order.dart';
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
            content: Text('Thanh toán thành công! Đơn hàng đã được gửi tới bếp.'),
            backgroundColor: Colors.green,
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
            content: Text('Lỗi khi gửi đơn hàng: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Generate data for QR Code (Simulating a ZaloPay or generic payment payload)
    final String qrData = 'PAYMENT|${widget.tableCode}|${widget.amount.toStringAsFixed(2)}';

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: const Text('Scan to Pay', textAlign: TextAlign.center),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Bàn: ${widget.tableCode}', style: const TextStyle(fontSize: 18)),
            const SizedBox(height: 8),
            Text(
              'Tổng: ${formatVnd(widget.amount)}',
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.brown),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _emailController,
              decoration: InputDecoration(
                labelText: 'Email nhận hóa đơn (tùy chọn)',
                hintText: 'example@gmail.com',
                prefixIcon: const Icon(Icons.email_outlined),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
              keyboardType: TextInputType.emailAddress,
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: 200,
              height: 200,
              child: QrImageView(
                data: qrData,
                version: QrVersions.auto,
                size: 200.0,
              ),
            ),
            const SizedBox(height: 20),
            if (_isProcessing)
              const CircularProgressIndicator(color: Colors.brown)
            else
              const Text('Đang chờ thanh toán...', style: TextStyle(color: Colors.grey)),
          ],
        ),
      ),
      actionsAlignment: MainAxisAlignment.center,
      actions: [
        TextButton(
          onPressed: _isProcessing ? null : () => Navigator.of(context).pop(),
          child: const Text('Hủy', style: TextStyle(color: Colors.grey)),
        ),
        ElevatedButton(
          onPressed: _isProcessing ? null : _handlePaymentSuccess,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.green, 
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12)
          ),
          child: const Text('Mô phỏng Thanh toán xong', style: TextStyle(fontWeight: FontWeight.bold)),
        ),
      ],
    );
  }
}


