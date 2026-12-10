import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../services/api_service.dart';
import '../../models/menu_item.dart';
import '../../models/order.dart';
import '../../models/report.dart';
import '../../providers/menu_provider.dart';
import '../../theme/app_theme.dart';
import '../../utils/money.dart';
import '../../widgets/doi_vai_tro_button.dart';

/// Màn hình chủ quán: doanh thu, đơn hàng, quản lý thực đơn, kho nguyên liệu.
class AdminScreen extends StatelessWidget {
  const AdminScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 5,
      child: Scaffold(
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 20, 20, 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('QUẢN LÝ', style: AppText.eyebrow()),
                          const SizedBox(height: 6),
                          Text('Cửa hàng', style: AppText.display(30)),
                        ],
                      ),
                    ),
                    const DoiVaiTroButton(),
                  ],
                ),
              ),
              const TabBar(
                isScrollable: true,
                tabAlignment: TabAlignment.start,
                padding: EdgeInsets.symmetric(horizontal: 12),
                labelPadding: EdgeInsets.symmetric(horizontal: 12),
                tabs: [
                  Tab(text: 'Doanh thu'),
                  Tab(text: 'Bàn'),
                  Tab(text: 'Đơn hàng'),
                  Tab(text: 'Thực đơn'),
                  Tab(text: 'Kho nguyên liệu'),
                ],
              ),
              const Expanded(
                child: TabBarView(
                  children: [RevenueTab(), TablesTab(), OrdersTab(), MenuManagementTab(), InventoryTab()],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/* ================================================================ DOANH THU */

class RevenueTab extends StatefulWidget {
  const RevenueTab({super.key});

  @override
  State<RevenueTab> createState() => _RevenueTabState();
}

class _RevenueTabState extends State<RevenueTab> {
  static final _ngay = DateFormat('dd/MM/yyyy');

  DateTimeRange _dateRange = DateTimeRange(
    start: DateTime.now().subtract(const Duration(days: 30)),
    end: DateTime.now(),
  );
  ReportSummary? _summary;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchReport();
  }

  Future<void> _fetchReport() async {
    setState(() => _isLoading = true);
    try {
      final summary = await ApiService.getReportSummary(_dateRange.start, _dateRange.end);
      if (!mounted) return;
      setState(() {
        _summary = summary;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(e.toString().replaceAll('Exception: ', '')),
        backgroundColor: AppColors.rust,
      ));
    }
  }

  Future<void> _selectDateRange() async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      initialDateRange: _dateRange,
      helpText: 'Chọn khoảng thời gian',
      saveText: 'Áp dụng',
    );
    if (picked != null) {
      setState(() => _dateRange = picked);
      _fetchReport();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Center(child: CircularProgressIndicator());
    final s = _summary;

    return RefreshIndicator(
      color: AppColors.brass,
      onRefresh: _fetchReport,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(24),
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${_ngay.format(_dateRange.start)}  –  ${_ngay.format(_dateRange.end)}',
                  style: AppText.body(14, color: AppColors.roast),
                ),
              ),
              OutlinedButton.icon(
                onPressed: _selectDateRange,
                icon: const Icon(Icons.calendar_today_outlined, size: 16),
                label: const Text('Đổi ngày'),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Con số chính
          Card(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 26, 24, 26),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('DOANH THU', style: AppText.eyebrow()),
                  const SizedBox(height: 12),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(formatVnd(s?.totalRevenue ?? 0), style: AppText.display(40)),
                  ),
                  const SizedBox(height: 6),
                  Text('từ ${s?.totalOrders ?? 0} đơn đã hoàn tất',
                      style: AppText.body(13.5, color: AppColors.muted)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Ba chỉ số phụ, ngăn bằng đường kẻ mảnh
          Card(
            child: IntrinsicHeight(
              child: Row(
                children: [
                  _chiSo('Đơn hoàn tất', '${s?.totalOrders ?? 0}'),
                  const VerticalDivider(width: 1),
                  _chiSo('Nguyên liệu', '${s?.totalIngredients ?? 0}'),
                  const VerticalDivider(width: 1),
                  _chiSo('Sắp hết', '${s?.lowStockCount ?? 0}',
                      mau: (s?.lowStockCount ?? 0) > 0 ? AppColors.rust : AppColors.espresso),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Doanh thu chỉ tính các đơn mà quầy pha chế đã hoàn tất toàn bộ món.',
            style: AppText.body(12.5, color: AppColors.muted, height: 1.5),
          ),
        ],
      ),
    );
  }

  Widget _chiSo(String nhan, String giaTri, {Color mau = AppColors.espresso}) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 12),
        child: Column(
          children: [
            Text(giaTri, style: AppText.display(26, color: mau)),
            const SizedBox(height: 4),
            Text(nhan, textAlign: TextAlign.center, style: AppText.body(12.5, color: AppColors.muted)),
          ],
        ),
      ),
    );
  }
}

/* ================================================================ THỰC ĐƠN */

class MenuManagementTab extends StatefulWidget {
  const MenuManagementTab({super.key});

  @override
  State<MenuManagementTab> createState() => _MenuManagementTabState();
}

class _MenuManagementTabState extends State<MenuManagementTab> {
  List<Map<String, dynamic>> _danhMuc = [];

  /// Cả món đang bán lẫn món đã ngừng bán (MenuProvider chỉ giữ món đang bán
  /// cho màn gọi món, nên màn quản lý tự tải danh sách đầy đủ).
  List<MenuItem> _tatCaMon = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    ApiService.getCategories().then((ds) {
      if (mounted) setState(() => _danhMuc = ds);
    }).catchError((_) {});
    _taiMon();
  }

  Future<void> _taiMon() async {
    try {
      final ds = await ApiService.getMenuItems(tatCa: true);
      if (mounted) {
        setState(() {
          _tatCaMon = ds;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  /// Sau khi thêm/sửa/ngừng bán: tải lại danh sách quản lý và thực đơn của màn gọi món.
  Future<void> _lamMoi() async {
    await Future.wait([
      _taiMon(),
      Provider.of<MenuProvider>(context, listen: false).fetchMenu(),
    ]);
  }

  Map<String, dynamic> _duLieuMon(MenuItem item, {required bool dangBan, int? tonKho}) => {
        'name': item.name,
        'description': item.description,
        'price': item.price,
        'imageUrl': item.imageUrl ?? '',
        'categoryId': item.categoryId,
        'isAvailable': dangBan,
        'stockQty': tonKho ?? item.stockQty,
        'sortOrder': 0,
      };

  Future<void> _banLai(MenuItem item) async {
    // Món tự ẩn vì hết số lượng (StockQty = 0) thì bán lại với 100 phần,
    // nếu không backend sẽ lại ẩn món ngay đơn tiếp theo.
    final tonKho = item.stockQty > 0 ? item.stockQty : 100;
    try {
      await ApiService.updateMenuItem(item.menuItemId, _duLieuMon(item, dangBan: true, tonKho: tonKho));
      await _lamMoi();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Đã mở bán lại ${item.name}')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Không thực hiện được: $e'), backgroundColor: AppColors.rust),
        );
      }
    }
  }

  void _showItemForm([MenuItem? item]) {
    final stockController = TextEditingController(
      text: '${item == null || item.stockQty <= 0 ? 100 : item.stockQty}',
    );
    final nameController = TextEditingController(text: item?.name ?? '');
    final descController = TextEditingController(text: item?.description ?? '');
    final priceController = TextEditingController(
      text: item == null ? '' : item.price.toStringAsFixed(0),
    );
    final imgController = TextEditingController(text: item?.imageUrl ?? '');
    int categoryId = item?.categoryId ?? (_danhMuc.isNotEmpty ? _danhMuc.first['categoryId'] as int : 1);
    bool isAvailable = item?.isAvailable ?? true;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(28, 0, 28, MediaQuery.of(context).viewInsets.bottom + 28),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(item == null ? 'MÓN MỚI' : 'CHỈNH SỬA', style: AppText.eyebrow()),
                const SizedBox(height: 6),
                Text(item == null ? 'Thêm món' : item.name, style: AppText.display(26)),
                const SizedBox(height: 24),
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(labelText: 'Tên món'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: descController,
                  maxLines: 2,
                  decoration: const InputDecoration(labelText: 'Mô tả'),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: priceController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Giá bán', suffixText: 'đ'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: DropdownButtonFormField<int>(
                        initialValue: _danhMuc.any((d) => d['categoryId'] == categoryId) ? categoryId : null,
                        isExpanded: true,
                        dropdownColor: AppColors.paper,
                        decoration: const InputDecoration(labelText: 'Danh mục'),
                        items: _danhMuc
                            .map((d) => DropdownMenuItem<int>(
                                  value: d['categoryId'] as int,
                                  child: Text('${d['name']}', overflow: TextOverflow.ellipsis),
                                ))
                            .toList(),
                        onChanged: (v) => setModalState(() => categoryId = v ?? categoryId),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: stockController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Số phần còn bán được',
                    helperText: 'Về 0 thì món tự ẩn khỏi thực đơn',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: imgController,
                  decoration: const InputDecoration(labelText: 'Đường dẫn ảnh (không bắt buộc)'),
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text('Đang bán', style: AppText.body(15)),
                  subtitle: Text('Tắt để tạm ẩn món khỏi thực đơn',
                      style: AppText.body(12.5, color: AppColors.muted)),
                  value: isAvailable,
                  onChanged: (v) => setModalState(() => isAvailable = v),
                ),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: () async {
                    if (nameController.text.trim().isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                        content: Text('Vui lòng nhập tên món'),
                        backgroundColor: AppColors.rust,
                      ));
                      return;
                    }
                    final data = {
                      'name': nameController.text.trim(),
                      'description': descController.text.trim(),
                      'price': double.tryParse(priceController.text.replaceAll('.', '')) ?? 0,
                      'imageUrl': imgController.text.trim(),
                      'categoryId': categoryId,
                      'isAvailable': isAvailable,
                      'stockQty': int.tryParse(stockController.text.trim()) ?? 100,
                      'sortOrder': 0,
                    };

                    try {
                      if (item == null) {
                        await ApiService.createMenuItem(data);
                      } else {
                        await ApiService.updateMenuItem(item.menuItemId, data);
                      }
                      if (context.mounted) Navigator.pop(context);
                      await _lamMoi();
                    } catch (e) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                          content: Text('Không lưu được: $e'),
                          backgroundColor: AppColors.rust,
                        ));
                      }
                    }
                  },
                  child: Text(item == null ? 'Thêm vào thực đơn' : 'Lưu thay đổi'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _ngungBan(MenuItem item) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Ngừng bán món này?'),
        content: Text('“${item.name}” sẽ được ẩn khỏi thực đơn. '
            'Có thể bấm "Bán lại" để mở bán trở lại. Các hoá đơn cũ vẫn giữ nguyên.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Huỷ')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.rust),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Ngừng bán'),
          ),
        ],
      ),
    );
    if (confirm != true) return;

    try {
      await ApiService.deleteMenuItem(item.menuItemId);
      await _lamMoi();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Đã ngừng bán ${item.name}')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Không thực hiện được: $e'), backgroundColor: AppColors.rust),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading && _tatCaMon.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    // Món đang bán lên trước, món đã ngừng bán xuống cuối.
    final items = [
      ..._tatCaMon.where((m) => m.isAvailable),
      ..._tatCaMon.where((m) => !m.isAvailable),
    ];
    final soDangBan = _tatCaMon.where((m) => m.isAvailable).length;
    final soNgungBan = _tatCaMon.length - soDangBan;

    return RefreshIndicator(
      color: AppColors.brass,
      onRefresh: _lamMoi,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
        itemCount: items.length + 1,
        separatorBuilder: (_, i) => i == 0 ? const SizedBox(height: 8) : const Divider(),
        itemBuilder: (context, index) {
          if (index == 0) {
            return Row(
              children: [
                Expanded(
                  child: Text(
                    soNgungBan == 0
                        ? '$soDangBan món đang bán'
                        : '$soDangBan món đang bán · $soNgungBan ngừng bán',
                    style: AppText.body(14, color: AppColors.muted),
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: () => _showItemForm(),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Thêm món'),
                ),
              ],
            );
          }
          final item = items[index - 1];
          final dangBan = item.isAvailable;
          return Opacity(
            opacity: dangBan ? 1 : 0.55,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(item.name, style: AppText.body(15, weight: FontWeight.w500)),
                        const SizedBox(height: 3),
                        Text(
                          dangBan
                              ? '${item.categoryName}  ·  ${formatVnd(item.price)}  ·  còn ${item.stockQty} phần'
                              : '${item.categoryName}  ·  ${formatVnd(item.price)}  ·  '
                                  '${item.stockQty <= 0 ? 'hết hàng' : 'đã ngừng bán'}',
                          style: AppText.body(13, color: AppColors.muted),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Sửa',
                    icon: const Icon(Icons.edit_outlined, size: 20, color: AppColors.roast),
                    onPressed: () => _showItemForm(item),
                  ),
                  if (dangBan)
                    IconButton(
                      tooltip: 'Ngừng bán',
                      icon: const Icon(Icons.remove_circle_outline, size: 20, color: AppColors.muted),
                      onPressed: () => _ngungBan(item),
                    )
                  else
                    TextButton(
                      onPressed: () => _banLai(item),
                      child: const Text('Bán lại'),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/* ================================================================ BÀN */

/// Danh sách bàn: bàn nào đang có khách, đã gọi bao nhiêu đơn, bao nhiêu tiền.
/// Khách về thì bấm "Dọn bàn" để kết thúc phiên; lần gọi món sau sẽ mở phiên mới
/// nên mục "Đơn đã gọi" ở máy tính bảng của bàn không còn hiện đơn của khách cũ.
class TablesTab extends StatefulWidget {
  const TablesTab({super.key});

  @override
  State<TablesTab> createState() => _TablesTabState();
}

class _TablesTabState extends State<TablesTab> {
  List<TableDto> _tables = [];
  bool _isLoading = true;
  String? _loi;

  @override
  void initState() {
    super.initState();
    _taiDanhSach();
  }

  Future<void> _taiDanhSach() async {
    setState(() {
      _isLoading = true;
      _loi = null;
    });
    try {
      final data = await ApiService.getTables();
      if (!mounted) return;
      setState(() {
        _tables = data;
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _loi = 'Không tải được danh sách bàn';
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _donBan(TableDto table) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Dọn bàn ${table.tableCode}?'),
        content: Text(
          'Kết thúc phiên hiện tại của bàn ${table.tableCode} '
          '(${table.totalOrders} đơn · ${formatVnd(table.totalSpent)}).\n'
          'Khách tiếp theo gọi món sẽ được mở phiên mới.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Huỷ')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Dọn bàn')),
        ],
      ),
    );
    if (confirm != true || table.sessionId == null) return;

    try {
      await ApiService.closeSession(table.sessionId!);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Đã dọn bàn ${table.tableCode}')),
      );
      _taiDanhSach();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Không thực hiện được: $e'), backgroundColor: AppColors.rust),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading && _tables.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    final soBanCoKhach = _tables.where((t) => t.dangCoKhach).length;

    return RefreshIndicator(
      color: AppColors.brass,
      onRefresh: _taiDanhSach,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
        itemCount: _tables.length + 1,
        separatorBuilder: (_, i) => i == 0 ? const SizedBox(height: 8) : const Divider(),
        itemBuilder: (context, index) {
          if (index == 0) {
            return Row(
              children: [
                Expanded(
                  child: Text(
                    _loi ?? '$soBanCoKhach/${_tables.length} bàn đang có khách',
                    style: AppText.body(14, color: _loi == null ? AppColors.muted : AppColors.rust),
                  ),
                ),
                IconButton(
                  tooltip: 'Tải lại',
                  icon: const Icon(Icons.refresh, size: 20, color: AppColors.roast),
                  onPressed: _taiDanhSach,
                ),
              ],
            );
          }
          final table = _tables[index - 1];
          final gioVao = table.sessionStart == null
              ? ''
              : '  ·  vào lúc ${DateFormat('HH:mm').format(table.sessionStart!.toLocal())}';
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(table.tableName.isEmpty ? 'Bàn ${table.tableCode}' : '${table.tableName} (${table.tableCode})',
                          style: AppText.body(15, weight: FontWeight.w500)),
                      const SizedBox(height: 3),
                      Text(
                        table.dangCoKhach
                            ? '${table.totalOrders} đơn  ·  ${formatVnd(table.totalSpent)}$gioVao'
                            : 'Bàn trống',
                        style: AppText.body(13, color: AppColors.muted),
                      ),
                    ],
                  ),
                ),
                if (table.dangCoKhach)
                  OutlinedButton.icon(
                    onPressed: () => _donBan(table),
                    icon: const Icon(Icons.cleaning_services_outlined, size: 18),
                    label: const Text('Dọn bàn'),
                  )
                else
                  const NhanTrangThai('Trống', fg: AppColors.sage, bg: AppColors.sageSoft),
              ],
            ),
          );
        },
      ),
    );
  }
}

/* ================================================================ KHO */

class InventoryTab extends StatefulWidget {
  const InventoryTab({super.key});

  @override
  State<InventoryTab> createState() => _InventoryTabState();
}

class _InventoryTabState extends State<InventoryTab> {
  static final _so = NumberFormat.decimalPattern('vi_VN');

  List<Map<String, dynamic>> _ingredients = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchIngredients();
  }

  Future<void> _fetchIngredients() async {
    setState(() => _isLoading = true);
    try {
      final data = await ApiService.getIngredients();
      if (!mounted) return;
      setState(() {
        _ingredients = data;
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showForm() {
    final nameCtrl = TextEditingController();
    final stockCtrl = TextEditingController();
    final minCtrl = TextEditingController();
    String unit = 'gram';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(28, 0, 28, MediaQuery.of(context).viewInsets.bottom + 28),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('NGUYÊN LIỆU MỚI', style: AppText.eyebrow()),
                const SizedBox(height: 6),
                Text('Thêm nguyên liệu', style: AppText.display(26)),
                const SizedBox(height: 24),
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Tên nguyên liệu'),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: unit,
                  isExpanded: true,
                  dropdownColor: AppColors.paper,
                  decoration: const InputDecoration(labelText: 'Đơn vị'),
                  items: const [
                    DropdownMenuItem(value: 'gram', child: Text('gram')),
                    DropdownMenuItem(value: 'ml', child: Text('ml')),
                  ],
                  onChanged: (v) => setModalState(() => unit = v ?? unit),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: stockCtrl,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: InputDecoration(labelText: 'Tồn hiện tại', suffixText: unit),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: minCtrl,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: InputDecoration(labelText: 'Mức tối thiểu', suffixText: unit),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: () async {
                    if (nameCtrl.text.trim().isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                        content: Text('Vui lòng nhập tên nguyên liệu'),
                        backgroundColor: AppColors.rust,
                      ));
                      return;
                    }
                    final data = {
                      'name': nameCtrl.text.trim(),
                      'unit': unit,
                      'currentStock': double.tryParse(stockCtrl.text.replaceAll(',', '.')) ?? 0,
                      'minStock': double.tryParse(minCtrl.text.replaceAll(',', '.')) ?? 0,
                    };
                    try {
                      await ApiService.createIngredient(data);
                      if (context.mounted) Navigator.pop(context);
                      _fetchIngredients();
                    } catch (e) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                          content: Text('Không lưu được: ${e.toString().replaceFirst('Exception: ', '')}'),
                          backgroundColor: AppColors.rust,
                        ));
                      }
                    }
                  },
                  child: const Text('Thêm nguyên liệu'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Center(child: CircularProgressIndicator());

    final sapHet = _ingredients.where((i) {
      final cur = (i['currentStock'] ?? 0) as num;
      final min = (i['minStock'] ?? 0) as num;
      return cur <= min;
    }).length;

    return RefreshIndicator(
      color: AppColors.brass,
      onRefresh: _fetchIngredients,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
        itemCount: _ingredients.length + 1,
        separatorBuilder: (_, i) => i == 0 ? const SizedBox(height: 8) : const Divider(),
        itemBuilder: (context, index) {
          if (index == 0) {
            return Row(
              children: [
                Expanded(
                  child: Text(
                    _ingredients.isEmpty
                        ? 'Chưa có nguyên liệu nào'
                        : '${_ingredients.length} nguyên liệu  ·  $sapHet sắp hết',
                    style: AppText.body(14, color: AppColors.muted),
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: _showForm,
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Thêm'),
                ),
              ],
            );
          }
          final item = _ingredients[index - 1];
          final cur = (item['currentStock'] ?? 0) as num;
          final min = (item['minStock'] ?? 0) as num;
          final unit = item['unit'] ?? '';
          final isLow = cur <= min;

          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${item['name'] ?? ''}', style: AppText.body(15, weight: FontWeight.w500)),
                      const SizedBox(height: 3),
                      Text(
                        'Còn ${_so.format(cur)} $unit  ·  tối thiểu ${_so.format(min)} $unit',
                        style: AppText.body(13, color: AppColors.muted),
                      ),
                    ],
                  ),
                ),
                isLow
                    ? const NhanTrangThai('Sắp hết', fg: AppColors.rust, bg: AppColors.rustSoft)
                    : const NhanTrangThai('Đủ dùng', fg: AppColors.sage, bg: AppColors.sageSoft),
              ],
            ),
          );
        },
      ),
    );
  }
}


/* ================================================================ ĐƠN HÀNG */

class OrdersTab extends StatefulWidget {
  const OrdersTab({super.key});

  @override
  State<OrdersTab> createState() => _OrdersTabState();
}

class _OrdersTabState extends State<OrdersTab> {
  static final _ngay = DateFormat('dd/MM/yyyy');
  static final _gio = DateFormat('HH:mm  dd/MM');

  static DateTime get _homNay {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day);
  }

  DateTimeRange _dateRange = DateTimeRange(start: _homNay, end: _homNay);
  List<OrderResponseDto> _orders = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetch();
  }

  Future<void> _fetch() async {
    setState(() => _isLoading = true);
    try {
      final data = await ApiService.getOrdersByDate(_dateRange.start, _dateRange.end);
      if (!mounted) return;
      setState(() {
        _orders = data;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(e.toString().replaceAll('Exception: ', '')),
        backgroundColor: AppColors.rust,
      ));
    }
  }

  Future<void> _chonNgay() async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      initialDateRange: _dateRange,
      helpText: 'Chọn khoảng thời gian',
      saveText: 'Áp dụng',
    );
    if (picked != null) {
      setState(() => _dateRange = picked);
      _fetch();
    }
  }

  bool _daXong(OrderResponseDto o) =>
      o.items.isNotEmpty && o.items.every((i) => i.itemStatus == 'done');

  void _xemChiTiet(OrderResponseDto o) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(28, 0, 28, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('BÀN ${o.tableCode}  ·  ĐƠN #${o.orderId}', style: AppText.eyebrow()),
              const SizedBox(height: 6),
              Text('Chi tiết đơn', style: AppText.display(26)),
              const SizedBox(height: 4),
              Text(_gio.format(o.orderDate), style: AppText.body(13, color: AppColors.muted)),
              const SizedBox(height: 18),
              const Divider(),
              for (final it in o.items)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text('${it.quantity} × ${it.name}', style: AppText.body(15)),
                      ),
                      it.itemStatus == 'done'
                          ? const Icon(Icons.check, size: 18, color: AppColors.sage)
                          : Text('Đang pha', style: AppText.body(12.5, color: AppColors.brass)),
                      const SizedBox(width: 12),
                      Text(formatVnd(it.price * it.quantity),
                          style: AppText.price(13.5, color: AppColors.roast)),
                    ],
                  ),
                ),
              const Divider(),
              const SizedBox(height: 12),
              Row(
                children: [
                  Text('Tổng cộng', style: AppText.body(14, color: AppColors.muted)),
                  const Spacer(),
                  Text(formatVnd(o.totalAmount), style: AppText.display(24)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Center(child: CircularProgressIndicator());

    final dangPha = _orders.where((o) => !_daXong(o)).length;

    return RefreshIndicator(
      color: AppColors.brass,
      onRefresh: _fetch,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
        itemCount: _orders.length + 1,
        separatorBuilder: (_, i) => i == 0 ? const SizedBox(height: 8) : const Divider(),
        itemBuilder: (context, index) {
          if (index == 0) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${_ngay.format(_dateRange.start)}  –  ${_ngay.format(_dateRange.end)}',
                        style: AppText.body(14, color: AppColors.roast),
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: _chonNgay,
                      icon: const Icon(Icons.calendar_today_outlined, size: 16),
                      label: const Text('Đổi ngày'),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  _orders.isEmpty
                      ? 'Không có đơn nào'
                      : '${_orders.length} đơn  ·  $dangPha đang pha',
                  style: AppText.body(14, color: AppColors.muted),
                ),
              ],
            );
          }

          final o = _orders[index - 1];
          final xong = _daXong(o);
          return InkWell(
            onTap: () => _xemChiTiet(o),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Bàn ${o.tableCode}  ·  Đơn #${o.orderId}',
                            style: AppText.body(15, weight: FontWeight.w500)),
                        const SizedBox(height: 3),
                        Text(
                          '${_gio.format(o.orderDate)}  ·  ${o.items.length} món  ·  ${formatVnd(o.totalAmount)}',
                          style: AppText.body(13, color: AppColors.muted),
                        ),
                      ],
                    ),
                  ),
                  xong
                      ? const NhanTrangThai('Đã xong', fg: AppColors.sage, bg: AppColors.sageSoft)
                      : const NhanTrangThai('Đang pha', fg: AppColors.brass, bg: AppColors.brassSoft),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}