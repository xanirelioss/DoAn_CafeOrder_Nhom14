import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../data/local_order_repository.dart';

/// Lịch sử các đơn đã thanh toán trên máy này — đọc từ SQLite,
/// không cần kết nối server.
class LocalHistoryScreen extends StatefulWidget {
  const LocalHistoryScreen({super.key});

  @override
  State<LocalHistoryScreen> createState() => _LocalHistoryScreenState();
}

class _LocalHistoryScreenState extends State<LocalHistoryScreen> {
  final _repo = LocalOrderRepository();
  final _tien = NumberFormat.currency(locale: 'vi_VN', symbol: 'đ', decimalDigits: 0);
  final _gio = DateFormat('HH:mm dd/MM/yyyy');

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
      builder: (_) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Đơn #${o.serverOrderId} — Bàn ${o.tableCode}',
                style: Theme.of(context).textTheme.titleLarge),
            Text(_gio.format(o.createdAt)),
            const Divider(),
            ...mon.map((m) => ListTile(
                  dense: true,
                  title: Text('${m.quantity} x ${m.name}'),
                  subtitle: m.note == null ? null : Text('Ghi chú: ${m.note}'),
                  trailing: Text(_tien.format(m.price * m.quantity)),
                )),
            const Divider(),
            Align(
              alignment: Alignment.centerRight,
              child: Text('Tổng: ${_tien.format(o.total)}',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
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
            'không ảnh hưởng dữ liệu trên server.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Huỷ')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Xoá')),
        ],
      ),
    );
    return ok ?? false;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Lịch sử thanh toán (SQLite)'),
        actions: [IconButton(onPressed: _lamMoi, icon: const Icon(Icons.refresh))],
      ),
      body: FutureBuilder<(List<LocalOrder>, double)>(
        future: _duLieu,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return Center(child: Text('Lỗi đọc CSDL: ${snap.error}'));
          }
          final (ds, homNay) = snap.data!;
          return Column(
            children: [
              Card(
                margin: const EdgeInsets.all(12),
                color: Colors.brown.shade50,
                child: ListTile(
                  leading: const Icon(Icons.today, color: Colors.brown),
                  title: const Text('Doanh thu hôm nay trên máy này'),
                  trailing: Text(_tien.format(homNay),
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                ),
              ),
              Expanded(
                child: ds.isEmpty
                    ? const Center(child: Text('Chưa có đơn nào được thanh toán trên máy này.'))
                    : ListView.separated(
                        itemCount: ds.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (_, i) {
                          final o = ds[i];
                          return Dismissible(
                            key: ValueKey(o.id),
                            direction: DismissDirection.endToStart,
                            background: Container(
                              color: Colors.red,
                              alignment: Alignment.centerRight,
                              padding: const EdgeInsets.only(right: 20),
                              child: const Icon(Icons.delete, color: Colors.white),
                            ),
                            confirmDismiss: (_) => _xacNhanXoa(o),
                            onDismissed: (_) async {
                              await _repo.xoa(o.id);
                              _lamMoi();
                            },
                            child: ListTile(
                              leading: CircleAvatar(child: Text(o.tableCode)),
                              title: Text('Đơn #${o.serverOrderId} · ${o.soMon} món'),
                              subtitle: Text(_gio.format(o.createdAt)),
                              trailing: Text(_tien.format(o.total),
                                  style: const TextStyle(fontWeight: FontWeight.bold)),
                              onTap: () => _xemChiTiet(o),
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}
