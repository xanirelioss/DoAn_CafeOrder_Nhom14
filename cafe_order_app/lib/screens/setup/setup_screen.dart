import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../providers/device_provider.dart';
import '../../services/api_service.dart';

class SetupScreen extends StatefulWidget {
  const SetupScreen({super.key});

  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> {
  final _formKey = GlobalKey<FormState>();
  String _selectedRole = 'order';
  String? _selectedTableCode;
  
  List<TableDto> _tables = [];
  bool _isLoadingTables = true;

  final List<Map<String, dynamic>> _roles = [
    {
      'id': 'order',
      'title': 'Customer Tablet',
      'desc': 'Interactive menu and ordering for tables',
      'icon': Icons.restaurant_menu_rounded,
    },
    {
      'id': 'kitchen',
      'title': 'Kitchen Display',
      'desc': 'Queue management for kitchen staff',
      'icon': Icons.soup_kitchen_rounded,
    },
    {
      'id': 'admin',
      'title': 'Admin Dashboard',
      'desc': 'System management & analytics',
      'icon': Icons.admin_panel_settings_rounded,
    },
  ];

  @override
  void initState() {
    super.initState();
    _fetchTables();
  }

  Future<void> _fetchTables() async {
    try {
      final tables = await ApiService.getTables();
      if (mounted) {
        setState(() {
          _tables = tables;
          _isLoadingTables = false;
          
          // Đảm bảo giá trị đã chọn có trong danh sách bàn mới tải về
          if (_selectedTableCode != null) {
            bool exists = _tables.any((t) => t.tableCode == _selectedTableCode);
            if (!exists) {
              _selectedTableCode = null;
            }
          }
        });
      }
    } catch (e) {
      debugPrint('Error fetching tables: $e');
      if (mounted) {
        setState(() => _isLoadingTables = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9F6F0),
      body: Center(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 40.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Logo & Header
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.brown[800],
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.brown.withOpacity(0.3),
                        blurRadius: 20,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: const Icon(Icons.coffee_rounded, size: 64, color: Colors.white),
                ).animate().scale(duration: 600.ms, curve: Curves.easeOutBack),
                
                const SizedBox(height: 32),
                
                Text(
                  'Device Configuration',
                  style: GoogleFonts.playfairDisplay(
                    fontSize: 36,
                    fontWeight: FontWeight.bold,
                    color: Colors.brown[900],
                  ),
                ).animate().fadeIn(delay: 200.ms).slideY(begin: -0.2),
                
                const SizedBox(height: 8),
                
                Text(
                  'Please select the role for this specific device',
                  style: GoogleFonts.poppins(
                    fontSize: 16,
                    color: Colors.grey[600],
                  ),
                ).animate().fadeIn(delay: 300.ms),

                const SizedBox(height: 48),

                // Form Container
                Container(
                  constraints: const BoxConstraints(maxWidth: 600),
                  padding: const EdgeInsets.all(32),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(32),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.05),
                        blurRadius: 30,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Select Role',
                          style: GoogleFonts.poppins(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            color: Colors.brown[800],
                          ),
                        ),
                        const SizedBox(height: 16),
                        
                        // Custom Role Selector Cards
                        ...List.generate(_roles.length, (index) {
                          final role = _roles[index];
                          final isSelected = _selectedRole == role['id'];
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 16.0),
                            child: InkWell(
                              onTap: () {
                                setState(() {
                                  _selectedRole = role['id'];
                                  if (_selectedRole != 'order') {
                                    _selectedTableCode = null;
                                  }
                                });
                              },
                              borderRadius: BorderRadius.circular(20),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 300),
                                curve: Curves.easeOut,
                                padding: const EdgeInsets.all(20),
                                decoration: BoxDecoration(
                                  color: isSelected ? Colors.brown[50] : Colors.white,
                                  border: Border.all(
                                    color: isSelected ? Colors.brown[400]! : Colors.grey[200]!,
                                    width: isSelected ? 2 : 1,
                                  ),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(12),
                                      decoration: BoxDecoration(
                                        color: isSelected ? Colors.brown[800] : Colors.grey[100],
                                        shape: BoxShape.circle,
                                      ),
                                      child: Icon(
                                        role['icon'],
                                        color: isSelected ? Colors.white : Colors.grey[600],
                                      ),
                                    ),
                                    const SizedBox(width: 20),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            role['title'],
                                            style: GoogleFonts.poppins(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 16,
                                              color: isSelected ? Colors.brown[900] : Colors.black87,
                                            ),
                                          ),
                                          Text(
                                            role['desc'],
                                            style: GoogleFonts.poppins(
                                              fontSize: 13,
                                              color: Colors.grey[600],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    if (isSelected)
                                      const Icon(Icons.check_circle, color: Colors.brown)
                                        .animate().scale(curve: Curves.elasticOut),
                                  ],
                                ),
                              ),
                            ),
                          ).animate().fadeIn(delay: (400 + index * 100).ms).slideX(begin: 0.1);
                        }),

                        // Conditional Table Code Input (Dropdown)
                        AnimatedSize(
                          duration: const Duration(milliseconds: 400),
                          curve: Curves.easeOutCubic,
                          child: _selectedRole == 'order'
                              ? Padding(
                                  padding: const EdgeInsets.only(top: 16, bottom: 8),
                                  child: _isLoadingTables
                                      ? const Center(child: CircularProgressIndicator(color: Colors.brown))
                                      : (_tables.isEmpty 
                                          ? const Text('No tables found. Check API connection.', style: TextStyle(color: Colors.red))
                                          : DropdownButtonFormField<String>(
                                              // Chỉ gán value nếu nó tồn tại trong danh sách _tables
                                              value: _tables.any((t) => t.tableCode == _selectedTableCode) 
                                                  ? _selectedTableCode 
                                                  : null,
                                              style: GoogleFonts.poppins(fontSize: 16, color: Colors.black87),
                                              decoration: InputDecoration(
                                                labelText: 'Select Table',
                                                labelStyle: GoogleFonts.poppins(color: Colors.grey[600]),
                                                prefixIcon: const Icon(Icons.table_restaurant_outlined),
                                                filled: true,
                                                fillColor: Colors.grey[50],
                                                border: OutlineInputBorder(
                                                  borderRadius: BorderRadius.circular(16),
                                                  borderSide: BorderSide.none,
                                                ),
                                                focusedBorder: OutlineInputBorder(
                                                  borderRadius: BorderRadius.circular(16),
                                                  borderSide: BorderSide(color: Colors.brown[300]!, width: 2),
                                                ),
                                              ),
                                              isExpanded: true,
                                              items: (() {
                                                final seen = <String>{};
                                                final uniqueTables = _tables.where((t) => seen.add(t.tableCode)).toList();
                                                return uniqueTables.map((table) {
                                                  return DropdownMenuItem<String>(
                                                    value: table.tableCode,
                                                    child: Text(
                                                      '${table.tableName} (${table.tableCode})',
                                                      overflow: TextOverflow.ellipsis,
                                                    ),
                                                  );
                                                }).toList();
                                              })(),
                                              onChanged: (val) {
                                                setState(() {
                                                  _selectedTableCode = val;
                                                });
                                              },
                                              validator: (value) {
                                                if (value == null || value.trim().isEmpty) {
                                                  return 'Please select a table from the database';
                                                }
                                                return null;
                                              },
                                            ).animate().fadeIn().slideY(begin: -0.1)),
                                )
                              : const SizedBox.shrink(),
                        ),

                        const SizedBox(height: 32),

                        ElevatedButton(
                          onPressed: () async {
                            if (_formKey.currentState!.validate()) {
                              final role = _selectedRole;
                              final tableCode = role == 'order' ? _selectedTableCode ?? '' : '';
                              
                              await context.read<DeviceProvider>().setConfig(role, tableCode);
                            }
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.brown[800],
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 20),
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          child: Text(
                            'Complete Setup',
                            style: GoogleFonts.poppins(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 1,
                            ),
                          ),
                        ).animate().fadeIn(delay: 800.ms).slideY(begin: 0.2),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}


