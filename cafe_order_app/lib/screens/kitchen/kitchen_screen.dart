import 'dart:async';
import 'package:flutter/material.dart';
import '../../widgets/doi_vai_tro_button.dart';
import '../../services/api_service.dart';
import '../../theme/app_theme.dart';

/// Màn hình quầy pha chế (KDS): các đơn chờ làm, món nào xong thì tích.
class KitchenScreen extends StatefulWidget {
  const KitchenScreen({super.key});

  @override
  State<KitchenScreen> createState() => _KitchenScreenState();
}

class _KitchenScreenState extends State<KitchenScreen> {
  Timer? _timer;
  List<KitchenQueueDto> _queueItems = [];
  bool _isLoading = true;
  final Set<int> _dangGui = {}; // queueId đang gửi lệnh "xong"

  @override
  void initState() {
    super.initState();
    _fetchQueue();
    // Tự động làm mới mỗi 5 giây
    _timer = Timer.periodic(const Duration(seconds: 5), (_) => _fetchQueue(silent: true));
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

  Future<void> _markItemDone(KitchenQueueDto item) async {
    setState(() => _dangGui.add(item.queueId));
    try {
      await ApiService.updateKitchenStatus(item.queueId, 'done');
      await _fetchQueue(silent: true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Không cập nhật được: $e'), backgroundColor: AppColors.rust),
        );
      }
    } finally {
      if (mounted) setState(() => _dangGui.remove(item.queueId));
    }
  }

  @override
  Widget build(BuildContext context) {
    // Nhóm món theo đơn, đơn cũ nhất lên trước
    final Map<int, List<KitchenQueueDto>> grouped = {};
    for (final item in _queueItems) {
      grouped.putIfAbsent(item.orderId, () => []).add(item);
    }
    final orderIds = grouped.keys.toList()..sort();
    final tongMon = _queueItems.fold<int>(0, (s, e) => s + e.quantity);

    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 20, 16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('QUẦY PHA CHẾ', style: AppText.eyebrow()),
                        const SizedBox(height: 6),
                        Text('Món đang chờ', style: AppText.display(30)),
                        const SizedBox(height: 4),
                        Text(
                          orderIds.isEmpty ? 'Không có đơn nào' : '${orderIds.length} đơn  ·  $tongMon món',
                          style: AppText.body(13.5, color: AppColors.muted),
                        ),
                      ],
                    ),
                  ),
                  NutIcon(icon: Icons.refresh, tooltip: 'Làm mới', onPressed: () => _fetchQueue()),
                  const DoiVaiTroButton(),
                ],
              ),
            ),
            const Divider(),
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : RefreshIndicator(
                      color: AppColors.brass,
                      onRefresh: () => _fetchQueue(),
                      child: LayoutBuilder(
                        builder: (context, c) {
                          if (orderIds.isEmpty) {
                            return ListView(
                              physics: const AlwaysScrollableScrollPhysics(),
                              children: [
                                SizedBox(height: c.maxHeight * 0.3),
                                const Icon(Icons.local_cafe_outlined, size: 32, color: AppColors.line),
                                const SizedBox(height: 14),
                                Text('Quầy đang rảnh', textAlign: TextAlign.center, style: AppText.display(20)),
                                const SizedBox(height: 6),
                                Text('Đơn mới sẽ tự hiện ở đây.',
                                    textAlign: TextAlign.center,
                                    style: AppText.body(14, color: AppColors.muted)),
                              ],
                            );
                          }

                          const khoangCach = 16.0;
                          final soCot = c.maxWidth > 1000 ? 3 : (c.maxWidth > 640 ? 2 : 1);
                          final rongThe = (c.maxWidth - 48 - khoangCach * (soCot - 1)) / soCot;

                          return SingleChildScrollView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding: const EdgeInsets.all(24),
                            child: Wrap(
                              spacing: khoangCach,
                              runSpacing: khoangCach,
                              children: [
                                for (final id in orderIds)
                                  SizedBox(width: rongThe, child: _theDon(id, grouped[id]!)),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _theDon(int orderId, List<KitchenQueueDto> items) {
    final cuNhat = items.map((e) => e.orderedAt).reduce((a, b) => a.isBefore(b) ? a : b);
    final phut = DateTime.now().difference(cuNhat).inMinutes.clamp(0, 9999);
    final lau = phut >= 10;

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Bàn ${items.first.tableCode}', style: AppText.display(22)),
                      const SizedBox(height: 2),
                      Text('Đơn #$orderId', style: AppText.body(12.5, color: AppColors.muted)),
                    ],
                  ),
                ),
                NhanTrangThai(
                  phut == 0 ? 'Vừa gọi' : '$phut phút',
                  fg: lau ? AppColors.rust : AppColors.brass,
                  bg: lau ? AppColors.rustSoft : AppColors.brassSoft,
                ),
              ],
            ),
            const SizedBox(height: 14),
            const Divider(),
            for (final it in items) _dongMon(it),
          ],
        ),
      ),
    );
  }

  Widget _dongMon(KitchenQueueDto it) {
    final dangGui = _dangGui.contains(it.queueId);
    final coGhiChu = it.note != null && it.note!.trim().isNotEmpty;

    return InkWell(
      onTap: dangGui ? null : () => _markItemDone(it),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 34,
              child: Text('${it.quantity}×',
                  style: AppText.body(15, color: AppColors.brass, weight: FontWeight.w600)),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(it.itemName, style: AppText.body(15, weight: FontWeight.w500)),
                  if (coGhiChu) ...[
                    const SizedBox(height: 3),
                    Text(it.note!,
                        style: AppText.body(13, color: AppColors.rust).copyWith(fontStyle: FontStyle.italic)),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 12),
            // Ô tích tròn: chạm để báo món đã xong
            Container(
              width: 26,
              height: 26,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.muted.withValues(alpha: 0.6), width: 1.2),
              ),
              child: dangGui
                  ? const Padding(padding: EdgeInsets.all(5), child: CircularProgressIndicator(strokeWidth: 1.5))
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}
