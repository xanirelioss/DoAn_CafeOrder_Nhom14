import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../data/local_order_repository.dart';
import '../../theme/app_theme.dart';
import '../../utils/money.dart';

/// Lịch sử các đơn đã thanh toán trên máy này — đọc từ SQLite,
/// không cần kết nối server.
class LocalHistoryScreen extends StatefulWidget {
  const LocalHistoryScreen({super.key});

  @override
  State<LocalHistoryScreen> createState() => _LocalHistoryScreenState();
}

class _LocalHistoryScreenState extends State<LocalHistoryScreen> {
  final _repo = LocalOrderRepository();
  final _gio = DateFormat('HH:mm  ·  dd/MM/yyyy');

  late Future<(List<LocalOrder>, double)> _duLieu;

  @override
  void initState() {
    super.initState();
    _duLieu = _tai();
  }

  Future<(List<LocalOrder>, double)> _tai() async {
    final now = DateTime.now();
    final dauNgay = DateTime(now.year, now.month, now.day);
    final ds = await _repo.layTatCa();
    final homNay = await _repo.doanhThu(dauNgay, dauNgay.add(const Duration(days: 1)));
    return (ds, homNay);
  }

  void _lamMoi() {
    setState(() {
      _duLieu = _tai();
    });
  }

  Future<void> _xemChiTiet(LocalOrder o) async {
    final mon = await _repo.layMon(o.id);
    if (!mounted) return;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => Padding(
        padding: const EdgeInsets.fromLTRB(28, 0, 28, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('BÀN ${o.tableCode}  ·  ĐƠN #${o.serverOrderId}', style: AppText.eyebrow()),
            const SizedBox(height: 6),
            Text('Chi tiết hoá đơn', style: AppText.display(24)),
            const SizedBox(height: 4),
            Text(_gio.format(o.createdAt), style: AppText.body(13, color: AppColors.muted)),
            const SizedBox(height: 16),
            const Divider(),
            for (final m in mon)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 34,
                      child: Text('${m.quantity}×',
                          style: AppText.body(14, color: AppColors.brass, weight: FontWeight.w600)),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(m.name, style: AppText.body(14.5)),
                          if (m.note != null && m.note!.isNotEmpty)
                            Text(m.note!,
                                style: AppText.body(12.5, color: AppColors.muted)
                                    .copyWith(fontStyle: FontStyle.italic)),
                        ],
                      ),
                    ),
                    Text(formatVnd(m.price * m.quantity), style: AppText.price(14)),
                  ],
                ),
              ),
            const Divider(),
            const SizedBox(height: 12),
            Row(
              children: [
                Text('Tổng cộng', style: AppText.body(14, color: AppColors.muted)),
                const Spacer(),
                Text(formatVnd(o.total), style: AppText.display(22)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<bool> _xacNhanXoa(LocalOrder o) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Xoá khỏi lịch sử?'),
        content: Text('Chỉ xoá đơn #${o.serverOrderId} khỏi máy này, '
            'không ảnh hưởng dữ liệu trên máy chủ.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Huỷ')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.rust),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Xoá'),
          ),
        ],
      ),
    );
    return ok ?? false;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Lịch sử thanh toán'),
        actions: [
          NutIcon(icon: Icons.refresh, tooltip: 'Làm mới', onPressed: _lamMoi),
          const SizedBox(width: 16),
        ],
      ),
      body: FutureBuilder<(List<LocalOrder>, double)>(
        future: _duLieu,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return Center(
              child: Text('Không đọc được dữ liệu trên máy: ${snap.error}',
                  style: AppText.body(14, color: AppColors.rust)),
            );
          }
          final (ds, homNay) = snap.data!;
          return ListView(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(22),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('HÔM NAY TRÊN MÁY NÀY', style: AppText.eyebrow()),
                      const SizedBox(height: 10),
                      Text(formatVnd(homNay), style: AppText.display(32)),
                      const SizedBox(height: 4),
                      Text('Dữ liệu lưu cục bộ bằng SQLite, xem được cả khi mất mạng',
                          style: AppText.body(12.5, color: AppColors.muted)),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              if (ds.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 60),
                  child: Text('Chưa có đơn nào được thanh toán trên máy này.',
                      textAlign: TextAlign.center,
                      style: AppText.body(14, color: AppColors.muted)),
                )
              else ...[
                Text('${ds.length} ĐƠN  ·  VUỐT SANG TRÁI ĐỂ XOÁ',
                    style: AppText.eyebrow(color: AppColors.muted)),
                const SizedBox(height: 8),
                for (int i = 0; i < ds.length; i++) ...[
                  _dongDon(ds[i]),
                  if (i < ds.length - 1) const Divider(),
                ],
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _dongDon(LocalOrder o) {
    return Dismissible(
      key: ValueKey(o.id),
      direction: DismissDirection.endToStart,
      background: Container(
        color: AppColors.rustSoft,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        child: const Icon(Icons.delete_outline, color: AppColors.rust),
      ),
      confirmDismiss: (_) => _xacNhanXoa(o),
      onDismissed: (_) async {
        await _repo.xoa(o.id);
        _lamMoi();
      },
      child: InkWell(
        onTap: () => _xemChiTiet(o),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  border: Border.all(color: AppColors.line),
                  borderRadius: BorderRadius.circular(AppTheme.radius),
                ),
                child: Text(o.tableCode, style: AppText.body(13, weight: FontWeight.w600)),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Đơn #${o.serverOrderId}  ·  ${o.soMon} món',
                        style: AppText.body(15, weight: FontWeight.w500)),
                    const SizedBox(height: 3),
                    Text(_gio.format(o.createdAt), style: AppText.body(12.5, color: AppColors.muted)),
                  ],
                ),
              ),
              Text(formatVnd(o.total), style: AppText.price(15)),
            ],
          ),
        ),
      ),
    );
  }
}
