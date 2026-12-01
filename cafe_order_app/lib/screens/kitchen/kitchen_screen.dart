import 'dart:async';
import 'package:flutter/material.dart';
import '../../widgets/doi_vai_tro_button.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../services/api_service.dart';

class KitchenScreen extends StatefulWidget {
  const KitchenScreen({super.key});

  @override
  State<KitchenScreen> createState() => _KitchenScreenState();
}

class _KitchenScreenState extends State<KitchenScreen> {
  Timer? _timer;
  List<KitchenQueueDto> _queueItems = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchQueue();
    // Tự động làm mới mỗi 5 giây
    _timer = Timer.periodic(
      const Duration(seconds: 5),
      (_) => _fetchQueue(silent: true),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _fetchQueue({bool silent = false}) async {
    if (!silent && mounted) setState(() => _isLoading = true);
    try {
      final items = await ApiService.getKitchenQueue();
      if (mounted) {
        setState(() {
          _queueItems = items;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _markItemDone(int queueId) async {
    try {
      await ApiService.updateKitchenStatus(queueId, 'done');
      _fetchQueue(silent: true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Lỗi: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  // --- UI CHI TIẾT ĐƠN HÀNG ---
  void _showOrderDetail(
    int orderId,
    List<KitchenQueueDto> items,
    String tableCode,
  ) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Đơn hàng #$orderId',
              style: GoogleFonts.playfairDisplay(fontWeight: FontWeight.bold),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.brown[800],
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                'Bàn $tableCode',
                style: const TextStyle(color: Colors.white, fontSize: 14),
              ),
            ),
          ],
        ),
        content: SizedBox(
          width: 500,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: items.map((item) {
                bool isDone = item.status == 'done';
                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  decoration: BoxDecoration(
                    color: isDone ? Colors.green[50] : Colors.grey[50],
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: isDone
                          ? Colors.green[200]
                          : Colors.brown[100],
                      child: Text(
                        '${item.quantity}x',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                    ),
                    title: Text(
                      item.itemName,
                      style: GoogleFonts.poppins(
                        decoration: isDone ? TextDecoration.lineThrough : null,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: item.note != null && item.note!.isNotEmpty
                        ? Text(
                            item.note!,
                            style: const TextStyle(
                              color: Colors.redAccent,
                              fontStyle: FontStyle.italic,
                            ),
                          )
                        : null,
                    trailing: isDone
                        ? const Icon(Icons.check_circle, color: Colors.green)
                        : IconButton(
                            icon: const Icon(
                              Icons.circle_outlined,
                              color: Colors.brown,
                            ),
                            onPressed: () {
                              _markItemDone(item.queueId);
                              Navigator.pop(context); // Đóng để reload
                            },
                          ),
                  ),
                );
              }).toList(),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Đóng'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Nhóm món theo OrderId
    final Map<int, List<KitchenQueueDto>> grouped = {};
    for (var item in _queueItems) {
      grouped.putIfAbsent(item.orderId, () => []).add(item);
    }
    final orderIds = grouped.keys.toList()..sort();

    return Scaffold(
      backgroundColor: const Color(0xFFF9F6F0),
      appBar: AppBar(
        title: Text(
          'Nhà Bếp (KDS)',
          style: GoogleFonts.playfairDisplay(
            fontWeight: FontWeight.bold,
            fontSize: 26,
            color: Colors.brown[900],
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.brown),
            onPressed: () => _fetchQueue(),
          ),
          const DoiVaiTroButton(),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Colors.brown))
          : RefreshIndicator(
              onRefresh: () => _fetchQueue(),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  int crossCount = constraints.maxWidth > 1000
                      ? 4
                      : (constraints.maxWidth > 700 ? 3 : 2);
                  if (orderIds.isEmpty)
                    return SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      child: SizedBox(
                        height: constraints.maxHeight,
                        child: const Center(
                          child: Text('Hiện không có đơn nào chờ pha chế.'),
                        ),
                      ),
                    );

                  return GridView.builder(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(20),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: crossCount,
                      childAspectRatio: 0.85,
                      crossAxisSpacing: 20,
                      mainAxisSpacing: 20,
                    ),
                    itemCount: orderIds.length,
                    itemBuilder: (context, index) {
                      final id = orderIds[index];
                      final items = grouped[id]!;
                      final table = items.first.tableCode;
                      final allDone = items.every((i) => i.status == 'done');

                      return GestureDetector(
                            onTap: () => _showOrderDetail(id, items, table),
                            child: Container(
                              decoration: BoxDecoration(
                                color: allDone
                                    ? Colors.green[50]
                                    : Colors.white,
                                borderRadius: BorderRadius.circular(20),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.04),
                                    blurRadius: 10,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                                border: Border.all(
                                  color: allDone
                                      ? Colors.green[200]!
                                      : Colors.transparent,
                                ),
                              ),
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        'Bàn $table',
                                        style: GoogleFonts.poppins(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 16,
                                        ),
                                      ),
                                      allDone
                                          ? const Icon(
                                              Icons.check_circle,
                                              color: Colors.green,
                                            )
                                          : const Icon(
                                                  Icons.timer_outlined,
                                                  color: Colors.orange,
                                                )
                                                .animate(
                                                  onPlay: (c) => c.repeat(),
                                                )
                                                .shimmer(),
                                    ],
                                  ),
                                  const Divider(),
                                  Expanded(
                                    child: ListView(
                                      physics:
                                          const NeverScrollableScrollPhysics(),
                                      children: [
                                        ...items
                                            .take(3)
                                            .map(
                                              (it) => Text(
                                                '${it.quantity}x ${it.itemName}',
                                                style: TextStyle(
                                                  fontSize: 13,
                                                  decoration:
                                                      it.status == 'done'
                                                      ? TextDecoration
                                                            .lineThrough
                                                      : null,
                                                ),
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                        if (items.length > 3)
                                          const Text(
                                            '...',
                                            style: TextStyle(
                                              color: Colors.grey,
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  ElevatedButton(
                                    onPressed: () =>
                                        _showOrderDetail(id, items, table),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: allDone
                                          ? Colors.green
                                          : Colors.brown[800],
                                      foregroundColor: Colors.white,
                                      minimumSize: const Size.fromHeight(36),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                    ),
                                    child: Text(
                                      allDone ? 'XEM LẠI' : 'CHI TIẾT',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          )
                          .animate()
                          .fadeIn(delay: (index * 50).ms)
                          .slideY(begin: 0.1);
                    },
                  );
                },
              ),
            ),
    );
  }
}
