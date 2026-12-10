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

  // Tìm món
  String _tuKhoa = '';
  final TextEditingController _timCtrl = TextEditingController();

  // Đơn hiện tại của bàn (các đơn còn món chưa xong) + theo dõi yêu cầu hủy
  final ValueNotifier<List<OrderResponseDto>> _donHienTai = ValueNotifier([]);
  final Map<int, List<String>> _choHuy = {}; // orderItemId -> [orderId, tên món] đang chờ quầy duyệt
  bool _dangCapNhatDon = false;

  // Theo dõi đơn vừa thanh toán
  String? _lastOrderId;
  Timer? _orderStatusTimer;
  final Set<int> _notifiedQueueItems = {}; // các món đã báo "xong" (theo orderItemId)
  final AudioPlayer _audioPlayer = AudioPlayer();

  @override
  void initState() {
    super.initState();
    _initAudio();
    _fetchMenu();
    // Tự động cập nhật thực đơn + đơn hiện tại mỗi 5 giây
    _menuTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      _fetchMenu(silent: true);
      _capNhatDonHienTai();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _capNhatDonHienTai());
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
    _timCtrl.dispose();
    _donHienTai.dispose();
    super.dispose();
  }

  /// Bỏ dấu tiếng Việt để gõ "ca phe" vẫn tìm ra "Cà phê".
  static String _boDau(String s) {
    const nhom = {
      'a': 'àáạảãâầấậẩẫăằắặẳẵ',
      'e': 'èéẹẻẽêềếệểễ',
      'i': 'ìíịỉĩ',
      'o': 'òóọỏõôồốộổỗơờớợởỡ',
      'u': 'ùúụủũưừứựửữ',
      'y': 'ỳýỵỷỹ',
      'd': 'đ',
    };
    var r = s.toLowerCase();
    nhom.forEach((k, v) {
      for (final c in v.split('')) {
        r = r.replaceAll(c, k);
      }
    });
    return r;
  }

  /// Đơn còn ít nhất một món chưa xong và chưa bị hủy.
  static bool _conMonChuaXong(OrderResponseDto o) =>
      o.items.any((i) => i.itemStatus != 'done' && i.itemStatus != 'cancelled');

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
          cart.updatePrice(item.menuItemId, item.price);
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

  /// Tải các đơn còn món chưa xong của bàn đang phục vụ.
  Future<void> _capNhatDonHienTai() async {
    if (!mounted || _dangCapNhatDon) return;
    final maBan = context.read<DeviceProvider>().tableCode;
    if (maBan.isEmpty) {
      _donHienTai.value = [];
      return;
    }
    _dangCapNhatDon = true;
    try {
      final ds = await ApiService.getActiveOrdersByTable(maBan);
      if (!mounted) return;
      await _baoThayDoiHuy(ds);
      if (!mounted) return;
      _donHienTai.value = ds;
    } catch (e) {
      debugPrint('Lỗi tải đơn hiện tại: $e');
    } finally {
      _dangCapNhatDon = false;
    }
  }

  /// So với lần trước: món nào vừa được quầy hủy / từ chối hủy thì báo cho phục vụ.
  Future<void> _baoThayDoiHuy(List<OrderResponseDto> moi) async {
    final conThay = <int, OrderItem>{};
    for (final o in moi) {
      for (final it in o.items) {
        conThay[it.orderItemId] = it;
      }
    }

    final daXuLy = <int>[];
    for (final e in _choHuy.entries.toList()) {
      OrderItem? mon = conThay[e.key];
      if (mon == null) {
        // Đơn đã rời danh sách "hiện tại": hỏi lại máy chủ xem món này ra sao
        try {
          final o = await ApiService.getOrder(int.parse(e.value[0]));
          for (final x in o.items) {
            if (x.orderItemId == e.key) mon = x;
          }
        } catch (_) {
          continue;
        }
      }
      if (mon == null) {
        daXuLy.add(e.key);
        continue;
      }
      final ten = e.value[1];
      if (mon.itemStatus == 'cancelled') {
        _thongBao('Quầy đã hủy $ten');
        daXuLy.add(e.key);
      } else if (mon.cancelStatus == 'rejected') {
        _thongBao('Quầy từ chối hủy $ten — hãy trao đổi với quầy', canhBao: true);
        daXuLy.add(e.key);
      } else if (mon.itemStatus == 'done') {
        daXuLy.add(e.key);
      }
    }
    daXuLy.forEach(_choHuy.remove);

    for (final o in moi) {
      for (final it in o.items) {
        if (it.cancelStatus == 'requested' &&
            it.itemStatus != 'done' &&
            it.itemStatus != 'cancelled') {
          _choHuy[it.orderItemId] = [o.orderId, it.name];
        }
      }
    }
  }

  void _thongBao(String noiDung, {bool canhBao = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(noiDung),
        backgroundColor: canhBao ? AppColors.rust : null,
        duration: const Duration(seconds: 4),
      ));
  }

  void _startTrackingOrder(String orderId) {
    _lastOrderId = orderId;
    _orderStatusTimer?.cancel();
    _notifiedQueueItems.clear();
    _capNhatDonHienTai(); // đơn mới -> hiện nút "Đơn hiện tại" ngay

    _orderStatusTimer = Timer.periodic(const Duration(seconds: 5), (timer) async {
      if (_lastOrderId == null) {
        timer.cancel();
        return;
      }

      try {
        final order = await ApiService.getOrder(int.parse(_lastOrderId!));

        // 1. Thông báo cho từng món vừa làm xong
        for (final item in order.items) {
          if (item.itemStatus == 'done' && !_notifiedQueueItems.contains(item.orderItemId)) {
            _notifiedQueueItems.add(item.orderItemId);
            _showItemDoneNotification(item.name);
          }
        }

        // 2. Các món còn lại (không tính món đã hủy) đã xong hết -> báo khách ra quầy nhận
        final conLai = order.items.where((i) => i.itemStatus != 'cancelled').toList();
        if (conLai.isEmpty) {
          timer.cancel();
          _lastOrderId = null;
          return;
        }
        if (conLai.every((item) => item.itemStatus == 'done')) {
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

  /* ------------------------------------------------------------ đơn hiện tại */

  Future<void> _guiYeuCauHuy(OrderItem it) async {
    try {
      await ApiService.requestCancelItem(it.orderItemId);
      await _capNhatDonHienTai(); // nhãn "Chờ quầy duyệt" hiện ngay
    } catch (e) {
      if (!mounted) return;
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Không gửi được yêu cầu'),
          content: Text(e.toString().replaceAll('Exception: ', '')),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Đã hiểu')),
          ],
        ),
      );
      _capNhatDonHienTai();
    }
  }

  List<Widget> _khoiDon(OrderResponseDto o) {
    final gio =
        '${o.orderDate.hour.toString().padLeft(2, '0')}:${o.orderDate.minute.toString().padLeft(2, '0')}';
    return [
      Padding(
        padding: const EdgeInsets.only(top: 18, bottom: 4),
        child: Text('ĐƠN #${o.orderId}  ·  $gio', style: AppText.eyebrow()),
      ),
      for (final it in o.items) ...[
        _DongMonHuy(
          key: ValueKey(it.orderItemId),
          it: it,
          onYeuCauHuy: () => _guiYeuCauHuy(it),
        ),
        const Divider(height: 1),
      ],
    ];
  }

  void _moDonHienTai() {
    final maBan = context.read<DeviceProvider>().tableCode;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (sheetCtx) => DraggableScrollableSheet(
        initialChildSize: 0.65,
        minChildSize: 0.4,
        maxChildSize: 0.92,
        expand: false,
        builder: (_, scroll) => ValueListenableBuilder<List<OrderResponseDto>>(
          valueListenable: _donHienTai,
          builder: (_, ds, _) {
            final dsHienThi = ds.where(_conMonChuaXong).toList();
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('BÀN $maBan', style: AppText.eyebrow()),
                      const SizedBox(height: 6),
                      Text('Đơn hiện tại', style: AppText.display(26)),
                      const SizedBox(height: 4),
                      Text('Vuốt món sang trái để yêu cầu hủy',
                          style: AppText.body(12.5, color: AppColors.muted)),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Expanded(
                  child: dsHienThi.isEmpty
                      ? Center(
                          child: Text('Không còn món nào đang pha',
                              style: AppText.body(14, color: AppColors.muted)),
                        )
                      : ListView(
                          controller: scroll,
                          padding: const EdgeInsets.fromLTRB(24, 8, 24, 28),
                          children: [for (final o in dsHienThi) ..._khoiDon(o)],
                        ),
                ),
              ],
            );
          },
        ),
      ),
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
        _oTimKiem(),
        if (_tuKhoa.isEmpty) _thanhDanhMuc(danhMuc),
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

  /// Chạm vào nhãn "BÀN xx" -> chọn bàn khác. Giỏ hàng được giữ nguyên.
  Future<void> _doiBan() async {
    final device = context.read<DeviceProvider>();
    final cart = context.read<CartProvider>();

    List<TableDto> tables;
    try {
      tables = await ApiService.getTables();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Không tải được danh sách bàn'),
        backgroundColor: AppColors.rust,
      ));
      return;
    }
    if (!mounted) return;

    final daThay = <String>{};
    tables = tables.where((t) => daThay.add(t.tableCode)).toList();

    final chon = await showModalBottomSheet<TableDto>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.7),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(28, 24, 28, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('ĐỔI BÀN', style: AppText.eyebrow()),
                    const SizedBox(height: 6),
                    Text('Chọn bàn phục vụ', style: AppText.display(26)),
                  ],
                ),
              ),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: tables.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (_, i) {
                    final t = tables[i];
                    final hienTai = t.tableCode == device.tableCode;
                    return ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 28),
                      title: Text(t.tableName, style: AppText.body(15, weight: FontWeight.w500)),
                      subtitle: Text(t.tableCode, style: AppText.body(13, color: AppColors.muted)),
                      trailing: hienTai ? const Icon(Icons.check, color: AppColors.brass) : null,
                      onTap: () => Navigator.pop(ctx, t),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (chon == null || chon.tableCode == device.tableCode || !mounted) return;

    if (cart.itemCount > 0) {
      final tongMon = cart.items.values.fold<int>(0, (s, e) => s + e.quantity);
      final dongY = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Chuyển sang bàn khác?'),
          content: Text(
            'Giỏ hàng đang có $tongMon món. Giỏ sẽ được giữ lại và tính cho ${chon.tableName}.',
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Huỷ')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Chuyển bàn')),
          ],
        ),
      );
      if (dongY != true || !mounted) return;
    }

    await device.setTable(chon.tableCode);
    _choHuy.clear();
    _donHienTai.value = [];
    _capNhatDonHienTai();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Đã chuyển sang ${chon.tableName}')),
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
                InkWell(
                  onTap: _doiBan,
                  borderRadius: BorderRadius.circular(6),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('BÀN ${tableCode.isEmpty ? '—' : tableCode}', style: AppText.eyebrow()),
                        const SizedBox(width: 4),
                        const Icon(Icons.swap_horiz, size: 16, color: AppColors.brass),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text('Thực đơn', style: AppText.display(32)),
              ],
            ),
          ),
          // Chỉ hiện khi bàn đang có món chưa xong
          ValueListenableBuilder<List<OrderResponseDto>>(
            valueListenable: _donHienTai,
            builder: (_, ds, _) => ds.any(_conMonChuaXong)
                ? NutIcon(
                    icon: Icons.receipt_long_outlined,
                    tooltip: 'Đơn hiện tại',
                    onPressed: _moDonHienTai,
                  )
                : const SizedBox.shrink(),
          ),
          // Lịch sử thanh toán lưu trong SQLite trên máy này
          NutIcon(
            icon: Icons.history,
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

  /// Ô tìm món: không phân biệt dấu, tìm trong mọi danh mục.
  Widget _oTimKiem() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
      child: TextField(
        controller: _timCtrl,
        onChanged: (v) => setState(() => _tuKhoa = v.trim()),
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(
          hintText: 'Tìm món…',
          prefixIcon: const Icon(Icons.search, size: 20, color: AppColors.muted),
          suffixIcon: _tuKhoa.isEmpty
              ? null
              : IconButton(
                  icon: const Icon(Icons.close, size: 18, color: AppColors.muted),
                  onPressed: () {
                    _timCtrl.clear();
                    setState(() => _tuKhoa = '');
                  },
                ),
        ),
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

    final tim = _boDau(_tuKhoa);
    final dangTim = tim.isNotEmpty;

    // Nhóm món theo danh mục để hiển thị như một tờ thực đơn
    final nhom = <String, List<MenuItem>>{};
    for (final m in _menuItems) {
      if (dangTim) {
        if (!_boDau(m.name).contains(tim)) continue;
      } else if (dangChon != _tatCa && m.categoryName != dangChon) {
        continue;
      }
      nhom.putIfAbsent(m.categoryName, () => []).add(m);
    }
    if (nhom.isEmpty) {
      return _trangThaiTrong(
        dangTim ? 'Không tìm thấy món' : 'Chưa có món nào',
        dangTim ? 'Thử một từ khoá khác.' : 'Danh mục này hiện đang trống.',
      );
    }

    return Consumer<CartProvider>(
      builder: (context, cart, _) => RefreshIndicator(
        color: AppColors.brass,
        onRefresh: () => _fetchMenu(),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
          children: [
            for (final entry in nhom.entries) ...[
              if (dangChon == _tatCa || dangTim)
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
    final soLuong = cart.quantityOf(item.menuItemId);
    final moTa = item.description.trim();
    final hetHang = item.stockQty <= 0;

    return InkWell(
      onTap: hetHang ? null : () => _showItemDetails(item, cart),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Row(
          children: [
            Expanded(
              child: Opacity(
                opacity: hetHang ? 0.45 : 1,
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
            ),
            const SizedBox(width: 16),
            if (hetHang)
              const NhanTrangThai('Hết hàng', fg: AppColors.rust, bg: AppColors.rustSoft)
            else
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
                      ? Text('$soLuong',
                          style: AppText.body(14, color: AppColors.cream, weight: FontWeight.w600))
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
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(formatVnd(cart.totalAmount),
                            style: AppText.price(16, color: AppColors.cream)),
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Icon(
                      Icons.shopping_bag_outlined,
                      size: 22,
                      color: AppColors.cream,
                      semanticLabel: 'Xem giỏ hàng',
                    ),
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
                      style: AppText.body(12.5, color: AppColors.muted)
                          .copyWith(fontStyle: FontStyle.italic)),
                ],
                const SizedBox(height: 6),
                Text(formatVnd(it.price * it.quantity),
                    style: AppText.price(13.5, color: AppColors.roast)),
              ],
            ),
          ),
          _BoDem(
            soLuong: it.quantity,
            onGiam: () => cart.updateQuantity(it.lineKey, it.quantity - 1),
            onTang: () => cart.updateQuantity(it.lineKey, it.quantity + 1),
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

    // Kiểm tra tồn trước khi thu tiền: tránh khách trả tiền xong mới bị báo hết món.
    // Cộng số phần của mọi dòng cùng một món (khác ghi chú) trước khi so với tồn.
    final can = <int, int>{};
    for (final it in cart.items.values) {
      can[it.menuItemId] = (can[it.menuItemId] ?? 0) + it.quantity;
    }
    for (final e in can.entries) {
      final mon = _menuItems.where((m) => m.menuItemId == e.key);
      if (mon.isEmpty) continue;
      final con = mon.first.stockQty;
      if (con < e.value) {
        if (laSheet) Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(con <= 0
              ? '${mon.first.name} đã hết hàng, vui lòng bỏ khỏi giỏ.'
              : '${mon.first.name} chỉ còn $con phần, vui lòng giảm số lượng.'),
          backgroundColor: AppColors.rust,
        ));
        return;
      }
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
            // Cuộn được để bàn phím bật lên không bị tràn khung
            return SingleChildScrollView(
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

/// Một món trong "Đơn hiện tại". Vuốt sang trái: phần trạng thái + giá đổi thành
/// nút "Yêu cầu hủy"; vuốt sang phải để quay lại.
class _DongMonHuy extends StatefulWidget {
  const _DongMonHuy({super.key, required this.it, required this.onYeuCauHuy});

  final OrderItem it;
  final VoidCallback onYeuCauHuy;

  @override
  State<_DongMonHuy> createState() => _DongMonHuyState();
}

class _DongMonHuyState extends State<_DongMonHuy> {
  bool _mo = false;

  OrderItem get _it => widget.it;
  bool get _daXong => _it.itemStatus == 'done';
  bool get _daHuy => _it.itemStatus == 'cancelled';

  /// Chỉ món đang chờ và chưa từng gửi yêu cầu mới vuốt để hủy được.
  bool get _choPhepHuy => !_daXong && !_daHuy && _it.cancelStatus == null;

  @override
  Widget build(BuildContext context) {
    final mo = _mo && _choPhepHuy;
    final coGhiChu = _it.note != null && _it.note!.trim().isNotEmpty;
    final tenStyle = AppText.body(15, color: _daHuy ? AppColors.muted : AppColors.espresso)
        .copyWith(decoration: _daHuy ? TextDecoration.lineThrough : null);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onHorizontalDragEnd: _choPhepHuy
          ? (d) {
              final v = d.primaryVelocity ?? 0;
              if (v < -200) setState(() => _mo = true);
              if (v > 200) setState(() => _mo = false);
            }
          : null,
      child: Container(
        constraints: const BoxConstraints(minHeight: 60),
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('${_it.quantity} × ${_it.name}', style: tenStyle),
                  if (coGhiChu) ...[
                    const SizedBox(height: 2),
                    Text(_it.note!.trim(),
                        style: AppText.body(12.5, color: AppColors.muted)
                            .copyWith(fontStyle: FontStyle.italic)),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 12),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 180),
              layoutBuilder: (current, previous) => Stack(
                alignment: Alignment.centerRight,
                children: [...previous, if (current != null) current],
              ),
              transitionBuilder: (child, anim) => FadeTransition(
                opacity: anim,
                child: SlideTransition(
                  position: Tween<Offset>(begin: const Offset(0.2, 0), end: Offset.zero).animate(anim),
                  child: child,
                ),
              ),
              child: mo ? _nutHuy() : _trangThaiVaGia(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _nutHuy() {
    return InkWell(
      key: const ValueKey('huy'),
      borderRadius: BorderRadius.circular(10),
      onTap: () {
        setState(() => _mo = false);
        widget.onYeuCauHuy();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.rustSoft,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.rust.withValues(alpha: 0.35)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.delete_outline, size: 18, color: AppColors.rust),
            const SizedBox(width: 6),
            Text('Yêu cầu hủy',
                style: AppText.body(13.5, color: AppColors.rust, weight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }

  Widget _trangThaiVaGia() {
    Widget nhan;
    if (_daXong) {
      nhan = const Icon(Icons.check, size: 18, color: AppColors.sage);
    } else if (_daHuy) {
      nhan = Text('Đã hủy', style: AppText.body(12.5, color: AppColors.muted));
    } else if (_it.cancelStatus == 'requested') {
      nhan = Text('Chờ quầy duyệt',
          style: AppText.body(12.5, color: AppColors.brass, weight: FontWeight.w500));
    } else if (_it.cancelStatus == 'rejected') {
      nhan = Text('Quầy từ chối hủy',
          style: AppText.body(12.5, color: AppColors.rust, weight: FontWeight.w500));
    } else {
      nhan = Text('Đang pha', style: AppText.body(12.5, color: AppColors.brass));
    }

    return Row(
      key: const ValueKey('tt'),
      mainAxisSize: MainAxisSize.min,
      children: [
        nhan,
        const SizedBox(width: 12),
        Text(
          formatVnd(_it.price * _it.quantity),
          style: AppText.price(13.5, color: _daHuy ? AppColors.muted : AppColors.roast)
              .copyWith(decoration: _daHuy ? TextDecoration.lineThrough : null),
        ),
      ],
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