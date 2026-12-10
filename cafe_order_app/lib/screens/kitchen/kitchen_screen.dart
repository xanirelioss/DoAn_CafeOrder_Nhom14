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
  final Set<int> _dangGui = {}; // queueId đang gửi lệnh
  final List<KitchenQueueDto> _vuaXong = []; // món vừa bấm xong, để hoàn tác (mới nhất ở cuối)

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

  void _thongBao(Widget noiDung, {SnackBarAction? action, int giay = 3, bool loi = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: noiDung,
        action: action,
        duration: Duration(seconds: giay),
        backgroundColor: loi ? AppColors.rust : null,
      ));
  }

  Future<void> _markItemDone(KitchenQueueDto item) async {
    setState(() => _dangGui.add(item.queueId));
    try {
      await ApiService.updateKitchenStatus(item.queueId, 'done');
      _vuaXong.add(item);
      if (_vuaXong.length > 10) _vuaXong.removeAt(0);
      await _fetchQueue(silent: true);
      _thongBao(
        Row(
          children: [
            const Icon(Icons.check, color: AppColors.brassSoft, size: 18),
            const SizedBox(width: 12),
            Expanded(child: Text('Đã pha xong ${item.quantity} × ${item.itemName}')),
          ],
        ),
        action: SnackBarAction(label: 'Hoàn tác', onPressed: () => _hoanTac(item)),
        giay: 5,
      );
    } catch (e) {
      _thongBao(Text('Không cập nhật được: $e'), loi: true);
    } finally {
      if (mounted) setState(() => _dangGui.remove(item.queueId));
    }
  }

  /// Hoàn tác một món đã bấm xong (mặc định: món gần nhất).
  Future<void> _hoanTac([KitchenQueueDto? chon]) async {
    final item = chon ?? (_vuaXong.isEmpty ? null : _vuaXong.last);
    if (item == null) return;
    try {
      await ApiService.updateKitchenStatus(item.queueId, 'waiting');
      _vuaXong.removeWhere((e) => e.queueId == item.queueId);
      await _fetchQueue(silent: true);
      _thongBao(Text('Đã hoàn tác: ${item.quantity} × ${item.itemName}'));
    } catch (e) {
      _thongBao(Text('Không hoàn tác được: $e'), loi: true);
    }
  }

  /// Đồng ý hoặc từ chối yêu cầu hủy của phục vụ.
  Future<void> _xuLyHuy(KitchenQueueDto it, bool dongY) async {
    setState(() => _dangGui.add(it.queueId));
    try {
      await ApiService.resolveCancel(it.queueId, dongY);
      await _fetchQueue(silent: true);
      _thongBao(Text(dongY
          ? 'Đã hủy ${it.quantity} × ${it.itemName}'
          : 'Đã từ chối yêu cầu hủy ${it.itemName}'));
    } catch (e) {
      _thongBao(Text(e.toString().replaceAll('Exception: ', '')), loi: true);
      await _fetchQueue(silent: true);
    } finally {
      if (mounted) setState(() => _dangGui.remove(it.queueId));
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
    final soHuy = _queueItems.where((e) => e.cancelStatus == 'requested').length;
    final coHoanTac = _vuaXong.isNotEmpty;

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
                        if (soHuy > 0) ...[
                          const SizedBox(height: 2),
                          Text('$soHuy yêu cầu hủy đang chờ',
                              style: AppText.body(13.5, color: AppColors.rust, weight: FontWeight.w600)),
                        ],
                      ],
                    ),
                  ),
                  Opacity(
                    opacity: coHoanTac ? 1 : 0.35,
                    child: NutIcon(
                      icon: Icons.undo,
                      tooltip: coHoanTac
                          ? 'Hoàn tác: ${_vuaXong.last.quantity} × ${_vuaXong.last.itemName}'
                          : 'Chưa có món nào để hoàn tác',
                      onPressed: coHoanTac ? () => _hoanTac() : null,
                    ),
                  ),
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
    final yeuCauHuy = it.cancelStatus == 'requested';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InkWell(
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
        ),
        if (yeuCauHuy) _khungYeuCauHuy(it, dangGui),
      ],
    );
  }

  /// Khung đỏ nhạt: phục vụ xin hủy món này. Chưa pha -> đồng ý; đang pha -> từ chối.
  Widget _khungYeuCauHuy(KitchenQueueDto it, bool dangGui) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: AppColors.rustSoft,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.delete_outline, size: 18, color: AppColors.rust),
              const SizedBox(width: 8),
              Expanded(
                child: Text('Phục vụ yêu cầu hủy món này',
                    style: AppText.body(13.5, color: AppColors.rust, weight: FontWeight.w600)),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: dangGui ? null : () => _xuLyHuy(it, false),
                  child: const Text('Từ chối'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: AppColors.rust),
                  onPressed: dangGui ? null : () => _xuLyHuy(it, true),
                  child: const Text('Đồng ý hủy'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text('Chưa pha: đồng ý hủy  ·  Đang pha: từ chối',
              style: AppText.body(12, color: AppColors.muted)),
        ],
      ),
    );
  }
}