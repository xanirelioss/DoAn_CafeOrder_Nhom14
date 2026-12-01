import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/device_provider.dart';
import '../../services/api_service.dart';
import '../../theme/app_theme.dart';

/// Màn hình đầu tiên: chọn vai trò cho máy tính bảng (và chọn bàn nếu là máy gọi món).
class SetupScreen extends StatefulWidget {
  const SetupScreen({super.key});

  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _VaiTro {
  const _VaiTro(this.id, this.ten, this.moTa, this.icon);
  final String id;
  final String ten;
  final String moTa;
  final IconData icon;
}

class _SetupScreenState extends State<SetupScreen> {
  final _formKey = GlobalKey<FormState>();
  String _selectedRole = 'order';
  String? _selectedTableCode;

  List<TableDto> _tables = [];
  bool _isLoadingTables = true;

  static const _vaiTro = [
    _VaiTro('order', 'Máy gọi món tại bàn', 'Khách xem thực đơn, chọn món và thanh toán', Icons.local_cafe_outlined),
    _VaiTro('kitchen', 'Màn hình quầy pha chế', 'Nhận món theo thứ tự, báo món đã xong', Icons.coffee_maker_outlined),
    _VaiTro('admin', 'Quản lý cửa hàng', 'Doanh thu, thực đơn và kho nguyên liệu', Icons.insights_outlined),
  ];

  @override
  void initState() {
    super.initState();
    _fetchTables();
  }

  Future<void> _fetchTables() async {
    setState(() => _isLoadingTables = true);
    try {
      final tables = await ApiService.getTables();
      if (mounted) {
        setState(() {
          _tables = tables;
          _isLoadingTables = false;
          // Giá trị đã chọn phải còn trong danh sách bàn mới tải về
          if (_selectedTableCode != null &&
              !_tables.any((t) => t.tableCode == _selectedTableCode)) {
            _selectedTableCode = null;
          }
        });
      }
    } catch (e) {
      debugPrint('Lỗi tải danh sách bàn: $e');
      if (mounted) setState(() => _isLoadingTables = false);
    }
  }

  Future<void> _hoanTat() async {
    if (!_formKey.currentState!.validate()) return;
    final tableCode = _selectedRole == 'order' ? _selectedTableCode ?? '' : '';
    await context.read<DeviceProvider>().setConfig(_selectedRole, tableCode);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 40),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Biểu tượng thương hiệu: vòng tròn viền mảnh
                    Center(
                      child: Container(
                        width: 64,
                        height: 64,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColors.brass, width: 1),
                        ),
                        child: const Icon(Icons.local_cafe_outlined, color: AppColors.brass, size: 28),
                      ),
                    ),
                    const SizedBox(height: 28),
                    Text('CAFE ORDER', textAlign: TextAlign.center, style: AppText.eyebrow()),
                    const SizedBox(height: 10),
                    Text('Thiết lập thiết bị', textAlign: TextAlign.center, style: AppText.display(34)),
                    const SizedBox(height: 10),
                    Text(
                      'Chọn vai trò cho máy tính bảng này',
                      textAlign: TextAlign.center,
                      style: AppText.body(15, color: AppColors.muted),
                    ),
                    const SizedBox(height: 40),

                    Text('VAI TRÒ', style: AppText.eyebrow(color: AppColors.muted)),
                    const SizedBox(height: 12),
                    for (final v in _vaiTro) ...[
                      _theVaiTro(v),
                      const SizedBox(height: 10),
                    ],

                    if (_selectedRole == 'order') ...[
                      const SizedBox(height: 22),
                      Text('BÀN PHỤC VỤ', style: AppText.eyebrow(color: AppColors.muted)),
                      const SizedBox(height: 12),
                      _chonBan(),
                    ],

                    const SizedBox(height: 36),
                    ElevatedButton(onPressed: _hoanTat, child: const Text('Hoàn tất')),
                    const SizedBox(height: 18),
                    Text(
                      'Có thể đổi vai trò sau bằng mật khẩu quản lý.',
                      textAlign: TextAlign.center,
                      style: AppText.body(12.5, color: AppColors.muted),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _theVaiTro(_VaiTro v) {
    final chon = _selectedRole == v.id;
    return Material(
      color: AppColors.paper,
      borderRadius: BorderRadius.circular(AppTheme.radius),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppTheme.radius),
        onTap: () => setState(() {
          _selectedRole = v.id;
          if (v.id != 'order') _selectedTableCode = null;
        }),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppTheme.radius),
            border: Border.all(
              color: chon ? AppColors.espresso : AppColors.line,
              width: chon ? 1.4 : 1,
            ),
          ),
          child: Row(
            children: [
              Icon(v.icon, size: 24, color: chon ? AppColors.espresso : AppColors.muted),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(v.ten, style: AppText.body(15.5, weight: FontWeight.w600)),
                    const SizedBox(height: 3),
                    Text(v.moTa, style: AppText.body(13, color: AppColors.muted)),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              // Ô chọn tròn kiểu radio, viền mảnh
              Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: chon ? AppColors.espresso : AppColors.line, width: 1.4),
                ),
                child: chon
                    ? Center(
                        child: Container(
                          width: 10,
                          height: 10,
                          decoration: const BoxDecoration(shape: BoxShape.circle, color: AppColors.espresso),
                        ),
                      )
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _chonBan() {
    if (_isLoadingTables) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 12),
        child: Center(child: SizedBox(width: 22, height: 22, child: CircularProgressIndicator())),
      );
    }
    if (_tables.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.rustSoft,
          borderRadius: BorderRadius.circular(AppTheme.radius),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                'Không tải được danh sách bàn. Kiểm tra máy chủ API rồi thử lại.',
                style: AppText.body(13.5, color: AppColors.rust),
              ),
            ),
            TextButton(onPressed: _fetchTables, child: const Text('Thử lại')),
          ],
        ),
      );
    }

    final daThay = <String>{};
    final banKhongTrung = _tables.where((t) => daThay.add(t.tableCode)).toList();

    return DropdownButtonFormField<String>(
      initialValue: banKhongTrung.any((t) => t.tableCode == _selectedTableCode) ? _selectedTableCode : null,
      isExpanded: true,
      style: AppText.body(15),
      icon: const Icon(Icons.expand_more, color: AppColors.muted),
      dropdownColor: AppColors.paper,
      borderRadius: BorderRadius.circular(AppTheme.radius),
      decoration: const InputDecoration(
        hintText: 'Chọn bàn',
        prefixIcon: Icon(Icons.table_restaurant_outlined, color: AppColors.muted, size: 20),
      ),
      items: banKhongTrung
          .map((b) => DropdownMenuItem(
                value: b.tableCode,
                child: Text('${b.tableName}  ·  ${b.tableCode}', overflow: TextOverflow.ellipsis),
              ))
          .toList(),
      onChanged: (v) => setState(() => _selectedTableCode = v),
      validator: (v) => (v == null || v.trim().isEmpty) ? 'Vui lòng chọn bàn cho máy này' : null,
    );
  }
}
