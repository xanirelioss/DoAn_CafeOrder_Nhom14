import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:audioplayers/audioplayers.dart';
import '../../utils/money.dart';
import '../../theme/app_theme.dart';
import '../../providers/cart_provider.dart';
import '../../providers/device_provider.dart';
import '../../models/menu_item.dart';
import '../../models/order.dart';
import '../../widgets/payment_popup.dart';
import '../../services/api_service.dart';
import '../../widgets/doi_vai_tro_button.dart';
import '../../data/menu_cache_repository.dart';
import 'local_history_screen.dart';

/// Màn hình máy tính bảng đặt tại bàn: thực đơn, giỏ hàng, thanh toán, theo dõi món.
class OrderMainScreen extends StatefulWidget {
  const OrderMainScreen({super.key});

  @override
  State<OrderMainScreen> createState() => _OrderMainScreenState();
}

class _OrderMainScreenState extends State<OrderMainScreen> {
  static const _tatCa = 'Tất cả';

  int _selectedIndex = 0; // 0 = Tất cả
  List<String> _categories = [];
  List<MenuItem> _menuItems = [];
  bool _isLoading = true;
  bool _loiKetNoi = false;
  Timer? _menuTimer;
  bool _isConnectingErrorShown = false;

  // Theo dõi đơn vừa thanh toán
  String? _lastOrderId;
  Timer? _orderStatusTimer;
  final Set<int> _notifiedQueueItems = {}; // các món đã báo "xong"
  final AudioPlayer _audioPlayer = AudioPlayer();

  @override
  void initState() {
    super.initState();
    _initAudio();
    _fetchMenu();
    // Tự động cập nhật thực đơn mỗi 5 giây (giống màn hình bếp)
    _menuTimer = Timer.periodic(
      const Duration(seconds: 5),
      (_) => _fetchMenu(silent: true),
    );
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
    _menuTimer?.cancel();
    _orderStatusTimer?.cancel();
    _audioPlayer.dispose();
    super.dispose();
  }

  /* ------------------------------------------------------------ dữ liệu */

  List<String> _danhMucTheoThuTu(List<MenuItem> items) =>
      items.map((e) => e.categoryName).where((c) => c.isNotEmpty).toSet().toList();

  Future<void> _fetchMenu({bool silent = false}) async {
    if (!silent && mounted) setState(() => _isLoading = true);
    try {
      final items = await ApiService.getMenuItems();
      // Có mạng: cập nhật bản sao thực đơn trong SQLite
      MenuCacheRepository().luuTatCa(items).catchError(
          (e) => debugPrint('Lỗi cache thực đơn: $e'));
      if (mounted) {
        setState(() {
          _menuItems = items;
          _categories = _danhMucTheoThuTu(items);
          if (_selectedIndex > _categories.length) _selectedIndex = 0;
          _isLoading = false;
          _loiKetNoi = false;
        });

        // Tự động cập nhật giá trong giỏ hàng nếu có thay đổi
        final cart = Provider.of<CartProvider>(context, listen: false);
        for (final item in items) {
          final trongGio = cart.items[item.menuItemId];
          if (trongGio != null && trongGio.price != item.price) {
            cart.updatePrice(item.menuItemId, item.price);
          }
        }
      }
    } catch (e) {
      debugPrint('Lỗi tải thực đơn: $e');
      // Mất mạng: lấy thực đơn từ SQLite nếu đang chưa có gì để hiển thị
      if (_menuItems.isEmpty) {
        try {
          final cached = await MenuCacheRepository().layTatCa();
          if (cached.isNotEmpty && mounted) {
            setState(() {
              _menuItems = cached;
              _categories = _danhMucTheoThuTu(cached);
            });
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
              content: Text('Đang ngoại tuyến — hiển thị thực đơn đã lưu trên máy.'),
            ));
          }
        } catch (_) {}
      }
      if (mounted) {
        setState(() {
          _isLoading = false;
          _loiKetNoi = _menuItems.isEmpty;
        });

        final errorMsg = e.toString().replaceAll('Exception: ', '');
        if (!_isConnectingErrorShown && errorMsg.contains('Mất kết nối')) {
          _isConnectingErrorShown = true;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(errorMsg), backgroundColor: AppColors.rust),
          );
        }
      }
    }
  }

  void _startTrackingOrder(String orderId) {
    _lastOrderId = orderId;
    _orderStatusTimer?.cancel();
    _notifiedQueueItems.clear();

    _orderStatusTimer = Timer.periodic(const Duration(seconds: 5), (timer) async {
      if (_lastOrderId == null) {
        timer.cancel();
        return;
      }

      try {
        final order = await ApiService.getOrder(int.parse(_lastOrderId!));

        // 1. Thông báo cho từng món vừa làm xong
        for (final item in order.items) {
          if (item.itemStatus == 'done' && !_notifiedQueueItems.contains(item.menuItemId)) {
            _notifiedQueueItems.add(item.menuItemId);
            _showItemDoneNotification(item.name);
          }
        }

        // 2. Tất cả các món đã xong → báo khách ra quầy nhận
        final isOrderReady =
            order.items.isNotEmpty && order.items.every((item) => item.itemStatus == 'done');
        if (isOrderReady) {
          timer.cancel();
          _lastOrderId = null;
          _showOrderReadyAlert();
        }
      } catch (e) {
        debugPrint('Lỗi kiểm tra trạng thái đơn: $e');
      }
    });
  }

  void _showItemDoneNotification(String itemName) {
    if (!mounted) return;
    _audioPlayer
        .play(AssetSource('sounds/tingting.mp3'))
        .catchError((e) => debugPrint('Lỗi âm thanh: $e'));

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check, color: AppColors.brassSoft, size: 18),
            const SizedBox(width: 12),
            Expanded(child: Text('$itemName đã pha xong')),
          ],
        ),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  Future<void> _showOrderReadyAlert() async {
    try {
      await _audioPlayer.play(AssetSource('sounds/tingting.mp3'));
    } catch (e) {
      debugPrint('Lỗi âm thanh: $e');
    }
    if (!mounted) return;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        icon: Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.brass),
          ),
          child: const Icon(Icons.local_cafe_outlined, color: AppColors.brass),
        ),
        title: const Text('Đồ uống đã sẵn sàng', textAlign: TextAlign.center),
        content: const Text(
          'Mời quý khách đến quầy pha chế để nhận đồ uống.\nChúc quý khách ngon miệng!',
          textAlign: TextAlign.center,
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          ElevatedButton(
            onPressed: () {
              _audioPlayer.stop();
              Navigator.pop(context);
            },
            child: const Text('Đã hiểu'),
          ),
        ],
      ),
    );
  }

  void _showHistoryBottomSheet() {
    final device = Provider.of<DeviceProvider>(context, listen: false);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return DraggableScrollableSheet(
          initialChildSize: 0.6,
          maxChildSize: 0.9,
          minChildSize: 0.4,
          expand: false,
          builder: (context, scrollController) {
            return FutureBuilder<List<OrderResponseDto>>(
              future: ApiService.getTables().then((tables) {
                final table = tables.firstWhere((t) => t.tableCode == device.tableCode);
                // Bàn chưa có phiên mở (khách mới / vừa dọn bàn) thì chưa có đơn nào.
                if (table.sessionId == null) return <OrderResponseDto>[];
                return ApiService.getOrdersBySession(table.sessionId!);
              }),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                final orders = snapshot.data ?? [];

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('BÀN ${device.tableCode}', style: AppText.eyebrow()),
                          const SizedBox(height: 6),
                          Text('Đơn đã gọi', style: AppText.display(24)),
                        ],
                      ),
                    ),
                    const Divider(),
                    Expanded(
                      child: orders.isEmpty
                          ? Center(
                              child: Text('Chưa có đơn nào',
                                  style: AppText.body(14, color: AppColors.muted)))
                          : ListView.separated(
                              controller: scrollController,
                              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                              itemCount: orders.length,
                              separatorBuilder: (_, _) => const Divider(),
                              itemBuilder: (context, index) {
                                final order = orders[index];
                                final isDone = order.items.every((i) => i.itemStatus == 'done');
                                return Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 14),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text('Đơn #${order.orderId}',
                                                style: AppText.body(15, weight: FontWeight.w600)),
                                            const SizedBox(height: 2),
                                            Text(
                                              '${order.items.length} món  ·  ${formatVnd(order.totalAmount)}',
                                              style: AppText.body(13, color: AppColors.muted),
                                            ),
                                          ],
                                        ),
                                      ),
                                      isDone
                                          ? const NhanTrangThai('Đã xong',
                                              fg: AppColors.sage, bg: AppColors.sageSoft)
                                          : const NhanTrangThai('Đang pha',
                                              fg: AppColors.brass, bg: AppColors.brassSoft),
                                    ],
                                  ),
                                );
                              },
                            ),
                    ),
                  ],
                );
              },
            );
          },
        );
      },
    );
  }

  /* ------------------------------------------------------------ giao diện */

  @override
  Widget build(BuildContext context) {
    final rong = MediaQuery.of(context).size.width >= 800;
    final device = context.watch<DeviceProvider>();

    final danhMuc = [_tatCa, ..._categories];
    final dangChon = _selectedIndex < danhMuc.length ? danhMuc[_selectedIndex] : _tatCa;

    final menu = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _tieuDe(device.tableCode),
        _thanhDanhMuc(danhMuc),
        const Divider(),
        Expanded(child: _danhSachMon(dangChon)),
      ],
    );

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : rong
                ? Row(
                    children: [
                      Expanded(child: menu),
                      const VerticalDivider(width: 1),
                      SizedBox(
                        width: 380,
                        child: Consumer<CartProvider>(
                          builder: (context, cart, _) => _gioHang(cart, laSheet: false),
                        ),
                      ),
                    ],
                  )
                : menu,
      ),
      bottomNavigationBar: rong || _isLoading ? null : _thanhGioHang(),
    );
  }

  Widget _tieuDe(String tableCode) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 20, 20, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('BÀN ${tableCode.isEmpty ? '—' : tableCode}', style: AppText.eyebrow()),
                const SizedBox(height: 6),
                Text('Thực đơn', style: AppText.display(32)),
              ],
            ),
          ),
          NutIcon(
            icon: Icons.history,
            tooltip: 'Đơn đã gọi của bàn',
            onPressed: _showHistoryBottomSheet,
          ),
          NutIcon(
            icon: Icons.receipt_long_outlined,
            tooltip: 'Lịch sử thanh toán trên máy',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const LocalHistoryScreen()),
            ),
          ),
          const DoiVaiTroButton(),
        ],
      ),
    );
  }

  Widget _thanhDanhMuc(List<String> danhMuc) {
    return SizedBox(
      height: 46,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 24),
        itemCount: danhMuc.length,
        separatorBuilder: (_, _) => const SizedBox(width: 26),
        itemBuilder: (context, i) {
          final chon = i == _selectedIndex;
          return InkWell(
            onTap: () => setState(() => _selectedIndex = i),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text(
                  danhMuc[i],
                  style: AppText.body(
                    14.5,
                    color: chon ? AppColors.espresso : AppColors.muted,
                    weight: chon ? FontWeight.w600 : FontWeight.w400,
                  ),
                ),
                const SizedBox(height: 10),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  height: 2,
                  width: chon ? 24 : 0,
                  color: AppColors.brass,
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _danhSachMon(String dangChon) {
    if (_loiKetNoi) {
      return _trangThaiTrong(
        'Không kết nối được máy chủ',
        'Kiểm tra API đang chạy rồi thử lại.',
        nut: OutlinedButton(onPressed: _fetchMenu, child: const Text('Thử lại')),
      );
    }

    // Nhóm món theo danh mục để hiển thị như một tờ thực đơn
    final nhom = <String, List<MenuItem>>{};
    for (final m in _menuItems) {
      if (dangChon != _tatCa && m.categoryName != dangChon) continue;
      nhom.putIfAbsent(m.categoryName, () => []).add(m);
    }
    if (nhom.isEmpty) {
      return _trangThaiTrong('Chưa có món nào', 'Danh mục này hiện đang trống.');
    }

    return Consumer<CartProvider>(
      builder: (context, cart, _) => RefreshIndicator(
        color: AppColors.brass,
        onRefresh: () => _fetchMenu(),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
          children: [
            for (final entry in nhom.entries) ...[
              if (dangChon == _tatCa)
                Padding(
                  padding: const EdgeInsets.only(top: 24, bottom: 4),
                  child: Text(entry.key, style: AppText.display(20, color: AppColors.roast)),
                ),
              for (int i = 0; i < entry.value.length; i++) ...[
                _dongMon(entry.value[i], cart),
                if (i < entry.value.length - 1) const Divider(),
              ],
            ],
          ],
        ),
      ),
    );
  }

  Widget _dongMon(MenuItem item, CartProvider cart) {
    final soLuong = cart.items[item.menuItemId]?.quantity ?? 0;
    final moTa = item.description.trim();

    return InkWell(
      onTap: () => _showItemDetails(item, cart),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(item.name, style: AppText.body(16, weight: FontWeight.w500)),
                  if (moTa.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      moTa,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.body(13, color: AppColors.muted, height: 1.4),
                    ),
                  ],
                  const SizedBox(height: 8),
                  Text(formatVnd(item.price), style: AppText.price(14.5, color: AppColors.roast)),
                ],
              ),
            ),
            const SizedBox(width: 16),
            // Nút thêm nhanh: trống = viền mảnh; đã có trong giỏ = hiện số lượng
            InkWell(
              customBorder: const CircleBorder(),
              onTap: () {
                cart.addItem(item);
                ScaffoldMessenger.of(context)
                  ..hideCurrentSnackBar()
                  ..showSnackBar(SnackBar(
                    content: Text('Đã thêm ${item.name}'),
                    duration: const Duration(milliseconds: 1200),
                  ));
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: soLuong > 0 ? AppColors.espresso : Colors.transparent,
                  border: Border.all(color: soLuong > 0 ? AppColors.espresso : AppColors.line),
                ),
                alignment: Alignment.center,
                child: soLuong > 0
                    ? Text('$soLuong', style: AppText.body(14, color: AppColors.cream, weight: FontWeight.w600))
                    : const Icon(Icons.add, size: 18, color: AppColors.roast),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _trangThaiTrong(String tieuDe, String moTa, {Widget? nut}) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        const SizedBox(height: 120),
        Text(tieuDe, textAlign: TextAlign.center, style: AppText.display(20)),
        const SizedBox(height: 8),
        Text(moTa, textAlign: TextAlign.center, style: AppText.body(14, color: AppColors.muted)),
        if (nut != null) ...[
          const SizedBox(height: 20),
          Center(child: nut),
        ],
      ],
    );
  }

  /// Thanh giỏ hàng cố định ở đáy màn hình (điện thoại / tablet dọc).
  Widget _thanhGioHang() {
    return Consumer<CartProvider>(
      builder: (context, cart, _) {
        if (cart.items.isEmpty) return const SizedBox.shrink();
        final tongMon = cart.items.values.fold<int>(0, (s, e) => s + e.quantity);
        return Material(
          color: AppColors.espresso,
          child: InkWell(
            onTap: _moGioHang,
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 18),
                child: Row(
                  children: [
                    Text('$tongMon món', style: AppText.body(13.5, color: AppColors.brassSoft)),
                    Container(
                      margin: const EdgeInsets.symmetric(horizontal: 12),
                      width: 1,
                      height: 14,
                      color: AppColors.roast,
                    ),
                    Text(formatVnd(cart.totalAmount),
                        style: AppText.price(16, color: AppColors.cream)),
                    const Spacer(),
                    Text('Xem giỏ hàng', style: AppText.body(14, color: AppColors.cream, weight: FontWeight.w500)),
                    const SizedBox(width: 8),
                    const Icon(Icons.arrow_forward, size: 18, color: AppColors.cream),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  void _moGioHang() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => SizedBox(
        height: MediaQuery.of(context).size.height * 0.82,
        child: Consumer<CartProvider>(
          builder: (context, cart, _) => _gioHang(cart, laSheet: true),
        ),
      ),
    );
  }

  Widget _gioHang(CartProvider cart, {required bool laSheet}) {
    final ds = cart.items.values.toList();
    return Container(
      color: AppColors.paper,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(24, laSheet ? 0 : 28, 24, 16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('ĐƠN CỦA BẠN', style: AppText.eyebrow()),
                      const SizedBox(height: 6),
                      Text('Giỏ hàng', style: AppText.display(24)),
                    ],
                  ),
                ),
                if (ds.isNotEmpty)
                  TextButton(
                    onPressed: () {
                      cart.clearCart();
                      if (laSheet) Navigator.pop(context);
                    },
                    child: Text('Xoá hết', style: AppText.body(13, color: AppColors.muted)),
                  ),
              ],
            ),
          ),
          const Divider(),
          Expanded(
            child: ds.isEmpty
                ? Center(
                    child: Text('Giỏ hàng đang trống',
                        style: AppText.body(14, color: AppColors.muted)),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    itemCount: ds.length,
                    separatorBuilder: (_, _) => const Divider(),
                    itemBuilder: (context, i) => _dongGioHang(ds[i], cart),
                  ),
          ),
          _phanThanhToan(cart, laSheet),
        ],
      ),
    );
  }

  Widget _dongGioHang(CartItem it, CartProvider cart) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(it.name, style: AppText.body(15, weight: FontWeight.w500)),
                if (it.note != null && it.note!.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(it.note!,
                      style: AppText.body(12.5, color: AppColors.muted).copyWith(fontStyle: FontStyle.italic)),
                ],
                const SizedBox(height: 6),
                Text(formatVnd(it.price * it.quantity), style: AppText.price(13.5, color: AppColors.roast)),
              ],
            ),
          ),
          _BoDem(
            soLuong: it.quantity,
            onGiam: () => cart.updateQuantity(it.menuItemId, it.quantity - 1),
            onTang: () => cart.updateQuantity(it.menuItemId, it.quantity + 1),
          ),
        ],
      ),
    );
  }

  Widget _phanThanhToan(CartProvider cart, bool laSheet) {
    return Container(
      padding: EdgeInsets.fromLTRB(24, 20, 24, laSheet ? 28 : 24),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.line)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text('Tổng cộng', style: AppText.body(14, color: AppColors.muted)),
              const Spacer(),
              Text(formatVnd(cart.totalAmount), style: AppText.display(26)),
            ],
          ),
          const SizedBox(height: 18),
          ElevatedButton(
            onPressed: cart.items.isEmpty ? null : () => _thanhToan(cart, laSheet),
            child: const Text('Thanh toán'),
          ),
        ],
      ),
    );
  }

  Future<void> _thanhToan(CartProvider cart, bool laSheet) async {
    final device = Provider.of<DeviceProvider>(context, listen: false);
    if (device.tableCode.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Máy này chưa được gán bàn. Hãy đổi vai trò và chọn bàn phục vụ.'),
        backgroundColor: AppColors.rust,
      ));
      return;
    }

    if (laSheet) Navigator.pop(context); // đóng giỏ hàng trước khi mở thanh toán

    final result = await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => PaymentPopup(amount: cart.totalAmount, tableCode: device.tableCode),
    );

    if (result != null && result is OrderResponseDto) {
      _startTrackingOrder(result.orderId);
    }
  }

  void _showItemDetails(MenuItem item, CartProvider cart) {
    int quantity = 1;
    String note = '';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setSheet) {
            return Padding(
              padding: EdgeInsets.fromLTRB(28, 0, 28, MediaQuery.of(context).viewInsets.bottom + 28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(item.categoryName.toUpperCase(), style: AppText.eyebrow()),
                  const SizedBox(height: 8),
                  Text(item.name, style: AppText.display(28)),
                  if (item.description.trim().isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Text(item.description,
                        style: AppText.body(14, color: AppColors.muted, height: 1.5)),
                  ],
                  const SizedBox(height: 14),
                  Text(formatVnd(item.price), style: AppText.price(18, color: AppColors.roast)),
                  const SizedBox(height: 24),
                  const Divider(),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Text('Số lượng', style: AppText.body(15)),
                      const Spacer(),
                      _BoDem(
                        soLuong: quantity,
                        onGiam: quantity > 1 ? () => setSheet(() => quantity--) : null,
                        onTang: () => setSheet(() => quantity++),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  TextField(
                    decoration: const InputDecoration(
                      hintText: 'Ghi chú cho quầy pha chế (ít đá, ít đường…)',
                    ),
                    onChanged: (val) => note = val,
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: () {
                      cart.addItemWithQuantity(item, quantity, note);
                      Navigator.pop(context);
                    },
                    child: Text('Thêm vào giỏ  ·  ${formatVnd(item.price * quantity)}'),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

/// Bộ tăng/giảm số lượng: viền mảnh, gọn.
class _BoDem extends StatelessWidget {
  const _BoDem({required this.soLuong, required this.onGiam, required this.onTang});

  final int soLuong;
  final VoidCallback? onGiam;
  final VoidCallback? onTang;

  @override
  Widget build(BuildContext context) {
    Widget nut(IconData icon, VoidCallback? onTap) => InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(8),
          child: SizedBox(
            width: 36,
            height: 36,
            child: Icon(icon, size: 16, color: onTap == null ? AppColors.line : AppColors.roast),
          ),
        );

    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.line),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          nut(Icons.remove, onGiam),
          SizedBox(
            width: 28,
            child: Text('$soLuong',
                textAlign: TextAlign.center, style: AppText.body(15, weight: FontWeight.w600)),
          ),
          nut(Icons.add, onTang),
        ],
      ),
    );
  }
}
