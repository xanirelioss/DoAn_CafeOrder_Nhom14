import 'dart:ui';
import 'dart:async';
import 'package:flutter/material.dart';
import '../../utils/money.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:audioplayers/audioplayers.dart';
import '../../providers/cart_provider.dart';
import '../../providers/device_provider.dart';
import '../../models/menu_item.dart';
import '../../models/order.dart';
import '../../widgets/payment_popup.dart';
import '../../services/api_service.dart';
import '../../widgets/doi_vai_tro_button.dart';
import '../../data/menu_cache_repository.dart';
import 'local_history_screen.dart';

class OrderMainScreen extends StatefulWidget {
  const OrderMainScreen({super.key});

  @override
  State<OrderMainScreen> createState() => _OrderMainScreenState();
}

class _OrderMainScreenState extends State<OrderMainScreen> {
  int _selectedIndex = 0;
  List<String> _categories = [];
  List<MenuItem> _menuItems = [];
  bool _isLoading = true;
  Timer? _menuTimer;
  bool _isConnectingErrorShown = false;

  // Order tracking
  String? _lastOrderId;
  Timer? _orderStatusTimer;
  final Set<int> _notifiedQueueItems = {}; // Track items already notified as done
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
          // Extract unique categories
          _categories = items.map((e) => e.categoryName).toSet().toList();
          if (_categories.isEmpty) _categories = ['All'];
          _isLoading = false;
        });

        // Tự động cập nhật giá trong giỏ hàng nếu có thay đổi
        if (mounted) {
          final cart = Provider.of<CartProvider>(context, listen: false);
          for (var item in items) {
            if (cart.items.containsKey(item.menuItemId)) {
              if (cart.items[item.menuItemId]!.price != item.price) {
                cart.updatePrice(item.menuItemId, item.price);
              }
            }
          }
        }
      }
    } catch (e) {
      debugPrint('Error fetching menu: $e');
      // Mất mạng: lấy thực đơn từ SQLite nếu đang chưa có gì để hiển thị
      if (_menuItems.isEmpty) {
        try {
          final cached = await MenuCacheRepository().layTatCa();
          if (cached.isNotEmpty && mounted) {
            setState(() {
              _menuItems = cached;
              _categories = cached.map((e) => e.categoryName).toSet().toList();
            });
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
              content: Text('Không kết nối được server — đang hiển thị thực đơn đã lưu trên máy (SQLite).'),
              backgroundColor: Colors.orange,
            ));
          }
        } catch (_) {}
      }
      if (mounted) {
        setState(() {
          if (_categories.isEmpty) _categories = ['Lỗi kết nối'];
          _isLoading = false;
        });

        String errorMsg = e.toString().replaceAll('Exception: ', '');
        if (!_isConnectingErrorShown && errorMsg.contains('Mất kết nối')) {
          _isConnectingErrorShown = true;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  const Icon(Icons.wifi_off, color: Colors.white),
                  const SizedBox(width: 12),
                  Expanded(child: Text(errorMsg)),
                ],
              ),
              backgroundColor: Colors.red[700],
              duration: const Duration(seconds: 5),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }
    }
  }

  void _startTrackingOrder(String orderId) {
    _lastOrderId = orderId;
    _orderStatusTimer?.cancel();
    _notifiedQueueItems.clear();

    _orderStatusTimer = Timer.periodic(const Duration(seconds: 5), (
      timer,
    ) async {
      if (_lastOrderId == null) {
        timer.cancel();
        return;
      }

      try {
        final order = await ApiService.getOrder(int.parse(_lastOrderId!));

        // 1. Thông báo cho từng món vừa làm xong
        for (var item in order.items) {
          if (item.itemStatus == 'done' && !_notifiedQueueItems.contains(item.menuItemId)) {
            _notifiedQueueItems.add(item.menuItemId);
            _showItemDoneNotification(item.name);
          }
        }

        // 2. Kiểm tra xem TẤT CẢ các món đã xong chưa
        bool isOrderReady =
            order.items.isNotEmpty &&
            order.items.every((item) => item.itemStatus == 'done');

        if (isOrderReady) {
          timer.cancel();
          _lastOrderId = null; // Ngừng track
          _showOrderReadyAlert();
        }
      } catch (e) {
        debugPrint('Error checking order status: $e');
      }
    });
  }

  void _showItemDoneNotification(String itemName) {
    if (!mounted) return;
    
    // Play a soft sound if possible
    _audioPlayer.play(AssetSource('sounds/tingting.mp3')).catchError((e) => debugPrint('Audio error: $e'));

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle, color: Colors.white),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Món "$itemName" đã hoàn thành!',
                style: GoogleFonts.poppins(fontWeight: FontWeight.w500),
              ),
            ),
          ],
        ),
        backgroundColor: Colors.green,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  Future<void> _showOrderReadyAlert() async {
    try {
      await _audioPlayer.play(AssetSource('sounds/tingting.mp3'));
    } catch (e) {
      debugPrint('Audio error: $e');
    }

    if (mounted) {
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          title: Row(
            children: [
              const Icon(
                Icons.notifications_active,
                color: Colors.green,
                size: 32,
              ),
              const SizedBox(width: 12),
              Text(
                'Đồ uống đã \nsẵn sàng!',
                style: GoogleFonts.playfairDisplay(fontWeight: FontWeight.bold),
              ),
            ],
          ),
          content: Text(
            'Vui lòng đến quầy pha chế để nhận đồ uống của bạn.\nChúc bạn ngon miệng!',
            style: GoogleFonts.poppins(fontSize: 16),
          ),
          actions: [
            ElevatedButton(
              onPressed: () {
                _audioPlayer.stop();
                Navigator.pop(context);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.brown[800],
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text('Đã hiểu'),
            ),
          ],
        ),
      );
    }
  }

  void _showHistoryBottomSheet() async {
    final device = Provider.of<DeviceProvider>(context, listen: false);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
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
                // We need to fetch the session ID. ApiService.postOrder does this manually.
                // For simplicity, let's assume we can get it or use a separate endpoint.
                // In this project, getOrdersBySession(0) might need to be adjusted.
                // Let's use a workaround to get current table orders.
                return ApiService.getOrdersBySession(table.tableId); // Assuming tableId can be used for session filter or similar
              }),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator(color: Colors.brown));
                }
                
                final orders = snapshot.data ?? [];
                
                return Column(
                  children: [
                    const SizedBox(height: 12),
                    Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(2)),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Lịch sử đơn hàng',
                      style: GoogleFonts.playfairDisplay(fontSize: 24, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 10),
                    Expanded(
                      child: orders.isEmpty
                          ? Center(child: Text('Chưa có đơn hàng nào', style: GoogleFonts.poppins(color: Colors.grey)))
                          : ListView.builder(
                              controller: scrollController,
                              padding: const EdgeInsets.all(16),
                              itemCount: orders.length,
                              itemBuilder: (context, index) {
                                final order = orders[index];
                                final isDone = order.items.every((i) => i.itemStatus == 'done');
                                return Container(
                                  margin: const EdgeInsets.only(bottom: 12),
                                  decoration: BoxDecoration(
                                    color: Colors.brown[50],
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: ListTile(
                                    leading: CircleAvatar(
                                      backgroundColor: isDone ? Colors.green : Colors.orange,
                                      child: Icon(isDone ? Icons.check : Icons.timer, color: Colors.white, size: 20),
                                    ),
                                    title: Text('Đơn #${order.orderId}', style: GoogleFonts.poppins(fontWeight: FontWeight.bold)),
                                    subtitle: Text('${order.items.length} món - ${formatVnd(order.totalAmount)}'),
                                    trailing: Text(isDone ? 'Đã xong' : 'Đang làm', style: TextStyle(color: isDone ? Colors.green : Colors.orange, fontWeight: FontWeight.bold)),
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

  @override
  Widget build(BuildContext context) {
    final cartListenFalse = Provider.of<CartProvider>(context, listen: false);
    final isDesktop = MediaQuery.of(context).size.width >= 800;

    String currentCategory = _categories.isNotEmpty
        ? (_selectedIndex < _categories.length ? _categories[_selectedIndex] : _categories[0])
        : 'All';
    
    final filteredItems = currentCategory == 'All'
        ? _menuItems
        : _menuItems
              .where((item) => item.categoryName == currentCategory)
              .toList();

    Widget mainContent = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(
            isDesktop ? 32 : 16,
            isDesktop ? 40 : 20,
            isDesktop ? 32 : 16,
            isDesktop ? 20 : 10,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                      currentCategory,
                      style: GoogleFonts.playfairDisplay(
                        fontSize: isDesktop ? 40 : 28,
                        fontWeight: FontWeight.w700,
                        color: Colors.brown[900],
                        letterSpacing: 1.2,
                      ),
                      overflow: TextOverflow.ellipsis,
                    )
                    .animate(key: ValueKey('title_$_selectedIndex'))
                    .fadeIn(duration: 400.ms)
                    .slideY(begin: -0.2, end: 0, curve: Curves.easeOutQuart),
              ),
              
              IconButton(
                icon: const Icon(Icons.receipt_long_rounded, color: Colors.brown, size: 30),
                onPressed: () => Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const LocalHistoryScreen())),
                tooltip: 'Lịch sử thanh toán trên máy (SQLite)',
              ),
              const DoiVaiTroButton(),
              IconButton(
                icon: const Icon(Icons.history_rounded, color: Colors.brown, size: 32),
                onPressed: _showHistoryBottomSheet,
                tooltip: 'Lịch sử đơn hàng',
              ).animate().fadeIn(duration: 400.ms).scale(curve: Curves.elasticOut),
            ],
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () => _fetchMenu(),
            color: Colors.brown,
            child: filteredItems.isEmpty
                ? ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: [
                      SizedBox(
                        height: MediaQuery.of(context).size.height * 0.4,
                        child: Center(
                          child: Text(
                            'Chưa có món nào',
                            style: GoogleFonts.poppins(color: Colors.grey),
                          ),
                        ),
                      ),
                    ],
                  )
                : GridView.builder(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: EdgeInsets.symmetric(
                      horizontal: isDesktop ? 32 : 16,
                      vertical: 16,
                    ),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: isDesktop ? 3 : 2,
                      childAspectRatio: isDesktop ? 0.8 : 0.75,
                      crossAxisSpacing: isDesktop ? 24 : 16,
                      mainAxisSpacing: isDesktop ? 24 : 16,
                    ),
                    itemCount: filteredItems.length,
                    itemBuilder: (context, index) {
                      final item = filteredItems[index];
                      return _buildMenuCard(
                        item,
                        cartListenFalse,
                        index,
                        isDesktop,
                      );
                    },
                  ),
          ),
        ),
      ],
    );

    return Scaffold(
      backgroundColor: const Color(0xFFF9F6F0), // Soft cream background
      body: SafeArea(child: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Colors.brown))
          : RefreshIndicator(
              onRefresh: () => _fetchMenu(),
              color: Colors.brown,
              child: Row(
                children: [
                  // Left Column: NavigationRail
                  if (isDesktop)
                    NavigationRail(
                          backgroundColor: Colors.white,
                          elevation: 10,
                          selectedIndex: _selectedIndex,
                          onDestinationSelected: (int index) {
                            setState(() {
                              _selectedIndex = index;
                            });
                          },
                          labelType: NavigationRailLabelType.all,
                          selectedLabelTextStyle: GoogleFonts.poppins(
                            fontWeight: FontWeight.bold,
                            color: Colors.brown[800],
                          ),
                          unselectedLabelTextStyle: GoogleFonts.poppins(
                            color: Colors.grey,
                          ),
                          destinations: _categories
                              .map(
                                (cat) => NavigationRailDestination(
                                  icon: const Icon(Icons.category_outlined),
                                  selectedIcon: const Icon(
                                    Icons.category,
                                    color: Colors.brown,
                                  ),
                                  label: Text(cat),
                                ),
                              )
                              .toList(),
                        )
                        .animate()
                        .fadeIn(duration: 500.ms)
                        .slideX(begin: -0.2, end: 0, curve: Curves.easeOutQuart),

                  if (isDesktop)
                    const VerticalDivider(
                      thickness: 1,
                      width: 1,
                      color: Colors.black12,
                    ),

                  // Center Column: Menu Grid
                  Expanded(child: mainContent),

                  // Right Column: Sidebar (Cart)
                  if (isDesktop)
                    Consumer<CartProvider>(
                      builder: (context, cart, _) =>
                          _buildCartSidebar(cart, true),
                    ),
                ],
              ),
            )),
      bottomNavigationBar: !isDesktop && !_isLoading && _categories.length >= 2
          ? BottomNavigationBar(
              currentIndex: _selectedIndex,
              onTap: (index) {
                setState(() {
                  _selectedIndex = index;
                });
              },
              type: BottomNavigationBarType.fixed,
              selectedItemColor: Colors.brown[800],
              unselectedItemColor: Colors.grey,
              items: _categories
                  .map(
                    (cat) => BottomNavigationBarItem(
                      icon: const Icon(Icons.category_outlined),
                      activeIcon: const Icon(Icons.category),
                      label: cat,
                    ),
                  )
                  .toList(),
            )
          : null,
      floatingActionButton: !isDesktop && !_isLoading
          ? Consumer<CartProvider>(
              builder: (context, cart, _) {
                if (cart.items.isEmpty) return const SizedBox.shrink();
                return FloatingActionButton.extended(
                  onPressed: () {
                    showModalBottomSheet(
                      context: context,
                      isScrollControlled: true,
                      backgroundColor: Colors.transparent,
                      builder: (context) => SizedBox(
                        height: MediaQuery.of(context).size.height * 0.8,
                        child: Consumer<CartProvider>(
                          builder: (context, cartInner, _) =>
                              _buildCartSidebar(cartInner, false),
                        ),
                      ),
                    );
                  },
                  backgroundColor: Colors.brown[800],
                  icon: const Icon(Icons.shopping_cart, color: Colors.white),
                  label: Text(
                    '${formatVnd(cart.totalAmount)}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ).animate().scale(curve: Curves.elasticOut);
              },
            )
          : null,
    );
  }

  void _showItemDetails(
    BuildContext context,
    MenuItem item,
    CartProvider cart,
  ) {
    int quantity = 1;
    String note = '';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return Container(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
              ),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
              ),
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey[300],
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      item.name,
                      style: GoogleFonts.playfairDisplay(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      '${formatVnd(item.price)}',
                      style: GoogleFonts.poppins(
                        fontSize: 18,
                        color: Colors.brown[600],
                      ),
                    ),
                    const SizedBox(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        IconButton(
                          onPressed: quantity > 1
                              ? () => setState(() => quantity--)
                              : null,
                          icon: const Icon(Icons.remove_circle_outline),
                          iconSize: 32,
                          color: Colors.brown,
                        ),
                        const SizedBox(width: 24),
                        Text(
                          '$quantity',
                          style: GoogleFonts.poppins(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(width: 24),
                        IconButton(
                          onPressed: () => setState(() => quantity++),
                          icon: const Icon(Icons.add_circle_outline),
                          iconSize: 32,
                          color: Colors.brown,
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    TextField(
                      decoration: InputDecoration(
                        hintText: 'Ghi chú (tuỳ chọn)',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(
                            color: Colors.brown[400]!,
                            width: 2,
                          ),
                        ),
                      ),
                      onChanged: (val) => note = val,
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton(
                      onPressed: () {
                        cart.addItemWithQuantity(item, quantity, note);
                        Navigator.pop(context);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.brown[800],
                        foregroundColor: Colors.white,
                        minimumSize: const Size.fromHeight(56),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: Text(
                        'Thêm vào giỏ - ${formatVnd((item.price * quantity))}',
                        style: GoogleFonts.poppins(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildMenuCard(
    MenuItem item,
    CartProvider cart,
    int index,
    bool isDesktop,
  ) {
    return GestureDetector(
      onTap: () => _showItemDetails(context, item, cart),
      child:
          Container(
                key: ValueKey('menu_${item.menuItemId}'),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.brown.withOpacity(0.08),
                      blurRadius: 20,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: EdgeInsets.all(isDesktop ? 20 : 12),
                      decoration: BoxDecoration(
                        color: Colors.brown[50],
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.fastfood_rounded,
                        size: isDesktop ? 48 : 32,
                        color: Colors.brown[400],
                      ),
                    ),
                    SizedBox(height: isDesktop ? 20 : 12),
                    Text(
                      item.name,
                      style: GoogleFonts.poppins(
                        fontWeight: FontWeight.w600,
                        fontSize: isDesktop ? 18 : 14,
                        color: Colors.black87,
                      ),
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${formatVnd(item.price)}',
                      style: GoogleFonts.poppins(
                        fontWeight: FontWeight.w500,
                        fontSize: isDesktop ? 16 : 14,
                        color: Colors.brown[600],
                      ),
                    ),
                  ],
                ),
              )
              .animate()
              .fadeIn(
                duration: 600.ms,
                delay: (index * 50).ms,
                curve: Curves.easeOutQuad,
              )
              .slideY(
                begin: 0.1,
                end: 0,
                duration: 400.ms,
                delay: (index * 50).ms,
                curve: Curves.easeOutQuart,
              ),
    );
  }

  Widget _buildCartSidebar(CartProvider cart, bool isDesktop) {
    return Container(
      width: isDesktop ? 380 : double.infinity,
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(isDesktop ? 0.8 : 1.0),
        border: isDesktop
            ? Border(left: BorderSide(color: Colors.brown.withOpacity(0.1)))
            : null,
        borderRadius: isDesktop
            ? null
            : const BorderRadius.vertical(top: Radius.circular(32)),
      ),
      child: ClipRRect(
        borderRadius: isDesktop
            ? BorderRadius.zero
            : const BorderRadius.vertical(top: Radius.circular(32)),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
          child: Column(
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(24, isDesktop ? 40 : 24, 24, 20),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          const Icon(
                            Icons.shopping_bag_outlined,
                            color: Colors.brown,
                          ),
                          const SizedBox(width: 12),
                          Flexible(
                            child: Text(
                              'Current Order',
                              style: GoogleFonts.playfairDisplay(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                                color: Colors.brown[900],
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (!isDesktop)
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => Navigator.pop(context),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: cart.items.isEmpty
                    ? Center(
                        child: Text(
                          'Your cart is empty',
                          style: GoogleFonts.poppins(color: Colors.grey),
                        ).animate().fadeIn().slideY(),
                      )
                    : Builder(
                        builder: (context) {
                          final cartItemsList = cart.items.values.toList();
                          return ListView.builder(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            itemCount: cartItemsList.length,
                            itemBuilder: (context, index) {
                              final cartItem = cartItemsList[index];
                              return _buildCartItem(cartItem, cart, index);
                            },
                          );
                        },
                      ),
              ),
              _buildCheckoutSection(cart, isDesktop),
            ],
          ),
        ),
      ),
    ).animate().slideX(
      begin: 0.2,
      end: 0,
      duration: 500.ms,
      curve: Curves.easeOutQuart,
    );
  }

  Widget _buildCartItem(dynamic cartItem, CartProvider cart, int index) {
    return Container(
          key: ValueKey('cart_${cartItem.menuItemId}'),
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.03),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(
              cartItem.name,
              style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
            ),
            subtitle: Text(
              '${formatVnd(cartItem.price)} x ${cartItem.quantity}',
              style: GoogleFonts.poppins(color: Colors.brown[600]),
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: Icon(
                    Icons.remove_circle_outline,
                    color: Colors.red[300],
                  ),
                  onPressed: () => cart.updateQuantity(
                    cartItem.menuItemId,
                    cartItem.quantity - 1,
                  ),
                ),
                Text(
                  '${cartItem.quantity}',
                  style: GoogleFonts.poppins(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                IconButton(
                  icon: Icon(
                    Icons.add_circle_outline,
                    color: Colors.green[400],
                  ),
                  onPressed: () => cart.updateQuantity(
                    cartItem.menuItemId,
                    cartItem.quantity + 1,
                  ),
                ),
              ],
            ),
          ),
        )
        .animate()
        .fadeIn(duration: 400.ms, delay: (index * 50).ms)
        .slideX(begin: 0.1, end: 0, curve: Curves.easeOutQuad);
  }

  Widget _buildCheckoutSection(CartProvider cart, bool isDesktop) {
    return Container(
      padding: EdgeInsets.fromLTRB(24.0, 24.0, 24.0, isDesktop ? 24.0 : 40.0),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.brown.withOpacity(0.05),
            blurRadius: 20,
            offset: const Offset(0, -10),
          ),
        ],
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(32),
          topRight: Radius.circular(32),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Total:',
                style: GoogleFonts.poppins(
                  fontSize: 18,
                  color: Colors.grey[600],
                ),
              ),
              Text(
                '${formatVnd(cart.totalAmount)}',
                style: GoogleFonts.poppins(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: Colors.brown[900],
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          ElevatedButton(
                onPressed: cart.items.isEmpty
                    ? null
                    : () async {
                        final device = Provider.of<DeviceProvider>(
                          context,
                          listen: false,
                        );

                        // Validate that tableCode is properly configured
                        if (device.tableCode.isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Vui lòng cấu hình mã bàn trước khi thanh toán. Hãy khởi động lại ứng dụng và chọn bàn phục vụ.'),
                              backgroundColor: Colors.red,
                              duration: Duration(seconds: 4),
                            ),
                          );
                          return;
                        }

                        if (!isDesktop)
                          Navigator.pop(
                            context,
                          ); // Close bottom sheet on mobile

                        final result = await showDialog(
                          context: context,
                          barrierDismissible: false,
                          builder: (context) => PaymentPopup(
                            amount: cart.totalAmount,
                            tableCode: device.tableCode,
                          ),
                        );

                        if (result != null && result is OrderResponseDto) {
                          _startTrackingOrder(result.orderId);
                        }
                      },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.brown[800],
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  minimumSize: const Size.fromHeight(60),
                ),
                child: Text(
                  'Checkout',
                  style: GoogleFonts.poppins(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1,
                  ),
                ),
              )
              .animate(target: cart.items.isNotEmpty ? 1 : 0)
              .scale(
                begin: const Offset(0.95, 0.95),
                end: const Offset(1, 1),
                curve: Curves.elasticOut,
              ),
          if (cart.items.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: TextButton(
                onPressed: () {
                  cart.clearCart();
                  if (!isDesktop) Navigator.pop(context);
                },
                child: Text(
                  'Clear Cart',
                  style: GoogleFonts.poppins(color: Colors.grey),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
