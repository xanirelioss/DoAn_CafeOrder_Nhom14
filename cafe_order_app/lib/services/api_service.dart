import 'dart:convert';
import 'dart:io';
import 'dart:async';
import 'package:http/http.dart' as http;
import '../models/order.dart';
import '../models/menu_item.dart';
import '../models/report.dart';

class TableDto {
  final int tableId;
  final String tableCode;
  final String tableName;

  /// Phiên đang mở của bàn (null = bàn trống, chưa có khách).
  final int? sessionId;
  final DateTime? sessionStart;
  final int totalOrders;
  final double totalSpent;

  TableDto({
    required this.tableId,
    required this.tableCode,
    required this.tableName,
    this.sessionId,
    this.sessionStart,
    this.totalOrders = 0,
    this.totalSpent = 0,
  });

  bool get dangCoKhach => sessionId != null;

  factory TableDto.fromJson(Map<String, dynamic> json) {
    return TableDto(
      tableId: json['tableId'] ?? 0,
      tableCode: json['tableCode'] ?? '',
      tableName: json['tableName'] ?? '',
      sessionId: json['sessionId'],
      sessionStart: json['sessionStart'] == null
          ? null
          : DateTime.tryParse(json['sessionStart']),
      totalOrders: json['totalOrders'] ?? 0,
      totalSpent: (json['totalSpent'] as num? ?? 0).toDouble(),
    );
  }
}

class KitchenQueueDto {
  final int queueId;
  final int orderId;
  final int orderItemId;
  final String tableCode;
  final String itemName;
  final int quantity;
  final String? note;
  final String status;
  final String? cancelStatus; // null | requested | rejected
  final DateTime orderedAt;

  KitchenQueueDto({
    required this.queueId,
    required this.orderId,
    this.orderItemId = 0,
    required this.tableCode,
    required this.itemName,
    required this.quantity,
    this.note,
    required this.status,
    this.cancelStatus,
    required this.orderedAt,
  });

  factory KitchenQueueDto.fromJson(Map<String, dynamic> json) {
    return KitchenQueueDto(
      queueId: json['queueId'] ?? 0,
      orderId: json['orderId'] ?? 0,
      orderItemId: json['orderItemId'] ?? 0,
      tableCode: json['tableCode'] ?? '',
      itemName: json['itemName'] ?? '',
      quantity: json['quantity'] ?? 1,
      note: json['note'],
      status: json['status'] ?? 'waiting',
      cancelStatus: json['cancelStatus'],
      orderedAt: DateTime.parse(json['orderedAt']),
    );
  }
}

class ApiService {
  // Máy ảo Android gọi về máy tính chạy API qua địa chỉ đặc biệt 10.0.2.2.
  // Chạy trên điện thoại thật: đổi thành IP LAN của máy tính, vd 192.168.1.5,
  // hoặc build với: flutter run --dart-define=API_URL=http://192.168.1.5:5049/api
  static const String baseUrl = String.fromEnvironment(
    'API_URL',
    defaultValue: 'http://10.0.2.2:5049/api',
  );
  static const Duration timeoutDuration = Duration(seconds: 10);

  /// [tatCa] = true: lấy cả món đã ngừng bán (dùng ở màn Quản lý).
  static Future<List<MenuItem>> getMenuItems({bool tatCa = false}) async {
    try {
      final response = await http
          .get(Uri.parse('$baseUrl/menuitems${tatCa ? '?tatCa=true' : ''}'))
          .timeout(timeoutDuration);
      if (response.statusCode == 200) {
        final jsonResponse = jsonDecode(response.body);
        if (jsonResponse['success'] == true) {
          return (jsonResponse['data'] as List)
              .map((item) => MenuItem.fromJson(item))
              .toList();
        }
      }
      throw Exception('Không tải được thực đơn');
    } catch (e) {
      _handleError(e);
      rethrow;
    }
  }

  static void _handleError(dynamic e) {
    if (e is http.ClientException || e is SocketException || e is TimeoutException) {
      // These will be caught by the UI to show the "Server connection lost" message
      throw Exception('Mất kết nối tới server API. Vui lòng kiểm tra lại mạng hoặc server.');
    }
  }

  static Future<List<TableDto>> getTables() async {
    final response = await http
        .get(Uri.parse('$baseUrl/tables'))
        .timeout(timeoutDuration);
    if (response.statusCode == 200) {
      final jsonResponse = jsonDecode(response.body);
      if (jsonResponse['success'] == true) {
        return (jsonResponse['data'] as List)
            .map((item) => TableDto.fromJson(item))
            .toList();
      }
    }
    throw Exception('Không tải được danh sách bàn');
  }

  static Future<OrderResponseDto> postOrder(
    String tableCode,
    List<dynamic> cartItems,
    double totalAmount, {
    String? customerEmail,
  }) async {
    if (tableCode.isEmpty) {
      throw Exception('Mã bàn không được để trống.');
    }

    final tables = await getTables();
    final table = tables.firstWhere(
      (t) => t.tableCode == tableCode,
      orElse: () => throw Exception('Mã bàn không tồn tại: $tableCode'),
    );

    int tableId = table.tableId;
    int sessionId;

    if (table.sessionId != null) {
      sessionId = table.sessionId!;
    } else {
      final sessionResponse = await http
          .post(
            Uri.parse('$baseUrl/tablesessions/open'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({"tableId": tableId}),
          )
          .timeout(timeoutDuration);

      if (sessionResponse.statusCode == 200 ||
          sessionResponse.statusCode == 201) {
        final sessionJson = jsonDecode(sessionResponse.body);
        sessionId = sessionJson['data']['sessionId'];
      } else {
        throw Exception('Không thể mở phiên mới cho bàn này');
      }
    }

    final payload = {
      "sessionId": sessionId,
      "tableId": tableId,
      "tableCode": tableCode,
      "totalAmount": totalAmount,
      "customerEmail": customerEmail,
      "zaloPayOrderId": "SIM_${DateTime.now().millisecondsSinceEpoch}",
      "note": "",
      "items": cartItems
          .map(
            (item) => {
              "menuItemId": item.menuItemId,
              "quantity": item.quantity,
              "note": item.note ?? "",
            },
          )
          .toList(),
    };

    final response = await http
        .post(
          Uri.parse('$baseUrl/orders'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode(payload),
        )
        .timeout(timeoutDuration);

    if (response.statusCode == 200 || response.statusCode == 201) {
      final jsonResponse = jsonDecode(response.body);
      if (jsonResponse['success'] == true) {
        return OrderResponseDto.fromJson(jsonResponse['data']);
      } else {
        throw Exception(jsonResponse['message'] ?? 'Không tạo được đơn hàng');
      }
    } else {
      throw Exception('Máy chủ báo lỗi (mã ${response.statusCode})');
    }
  }

  static Future<List<KitchenQueueDto>> getKitchenQueue() async {
    final response = await http
        .get(Uri.parse('$baseUrl/kitchen/queue'))
        .timeout(timeoutDuration);
    if (response.statusCode == 200) {
      final jsonResponse = jsonDecode(response.body);
      if (jsonResponse['success'] == true) {
        return (jsonResponse['data'] as List)
            .map((item) => KitchenQueueDto.fromJson(item))
            .toList();
      }
    }
    throw Exception('Không tải được danh sách món chờ');
  }

  static Future<void> updateKitchenStatus(int queueId, String status) async {
    final response = await http
        .put(
          Uri.parse('$baseUrl/kitchen/status/$queueId'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode(status),
        )
        .timeout(timeoutDuration);

    if (response.statusCode != 200) {
      throw Exception('Không cập nhật được trạng thái món');
    }
  }

  static Future<List<OrderResponseDto>> getOrdersBySession(
    int sessionId,
  ) async {
    final response = await http
        .get(Uri.parse('$baseUrl/orders/session/$sessionId'))
        .timeout(timeoutDuration);
    if (response.statusCode == 200) {
      final jsonResponse = jsonDecode(response.body);
      if (jsonResponse['success'] == true) {
        return (jsonResponse['data'] as List)
            .map((item) => OrderResponseDto.fromJson(item))
            .toList();
      }
    }
    throw Exception('Không tải được đơn của bàn');
  }

  /// Kết thúc phiên của bàn (khách về, dọn bàn). Đơn mới sau đó sẽ mở phiên mới.
  static Future<void> closeSession(int sessionId) async {
    final response = await http
        .post(Uri.parse('$baseUrl/tablesessions/close/$sessionId'))
        .timeout(timeoutDuration);
    if (response.statusCode != 200) {
      throw Exception('Không kết thúc được phiên bàn (mã ${response.statusCode})');
    }
  }

  static Future<OrderResponseDto> getOrder(int orderId) async {
    final response = await http
        .get(Uri.parse('$baseUrl/orders/$orderId'))
        .timeout(timeoutDuration);
    if (response.statusCode == 200) {
      final jsonResponse = jsonDecode(response.body);
      if (jsonResponse['success'] == true) {
        return OrderResponseDto.fromJson(jsonResponse['data']);
      }
    }
    throw Exception('Không kiểm tra được trạng thái đơn');
  }

    static Future<List<OrderResponseDto>> getOrdersByDate(DateTime from, DateTime to) async {
    final fromStr = from.toIso8601String().split('T')[0];
    final toStr = to.toIso8601String().split('T')[0];
    final response = await http
        .get(Uri.parse('$baseUrl/orders?from=$fromStr&to=$toStr'))
        .timeout(timeoutDuration);
    if (response.statusCode == 200) {
      final jsonResponse = jsonDecode(response.body);
      if (jsonResponse['success'] == true) {
        return (jsonResponse['data'] as List)
            .map((item) => OrderResponseDto.fromJson(item))
            .toList();
      }
    }
    throw Exception('Không tải được danh sách đơn');
  }

    static String _thongDiepLoi(http.Response r, String macDinh) {
    try {
      final j = jsonDecode(r.body);
      if (j is Map && j['message'] is String && (j['message'] as String).isNotEmpty) {
        return j['message'];
      }
    } catch (_) {}
    return macDinh;
  }

  /// Đơn hiện tại của bàn: các đơn còn món chưa xong.
  static Future<List<OrderResponseDto>> getActiveOrdersByTable(String tableCode) async {
    final response = await http
        .get(Uri.parse('$baseUrl/orders/table/${Uri.encodeComponent(tableCode)}/active'))
        .timeout(timeoutDuration);
    if (response.statusCode == 200) {
      final jsonResponse = jsonDecode(response.body);
      if (jsonResponse['success'] == true) {
        return (jsonResponse['data'] as List)
            .map((item) => OrderResponseDto.fromJson(item))
            .toList();
      }
    }
    throw Exception('Không tải được đơn hiện tại');
  }

  /// Phục vụ gửi yêu cầu hủy một món.
  static Future<void> requestCancelItem(int orderItemId) async {
    final response = await http
        .post(Uri.parse('$baseUrl/orders/items/$orderItemId/cancel-request'))
        .timeout(timeoutDuration);
    if (response.statusCode != 200) {
      throw Exception(_thongDiepLoi(response, 'Không gửi được yêu cầu hủy'));
    }
  }

  /// Quầy pha chế đồng ý hoặc từ chối yêu cầu hủy.
  static Future<void> resolveCancel(int queueId, bool dongY) async {
    final response = await http
        .put(
          Uri.parse('$baseUrl/kitchen/cancel/$queueId'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode(dongY ? 'approve' : 'reject'),
        )
        .timeout(timeoutDuration);
    if (response.statusCode != 200) {
      throw Exception(_thongDiepLoi(response, 'Không xử lý được yêu cầu hủy'));
    }
  }

  // --- ADMIN & REPORTS ---

  static Future<void> createMenuItem(Map<String, dynamic> data) async {
    final response = await http
        .post(
          Uri.parse('$baseUrl/menuitems'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode(data),
        )
        .timeout(timeoutDuration);

    if (response.statusCode != 201 && response.statusCode != 200) {
      throw Exception('Không thêm được món');
    }
  }

  static Future<void> updateMenuItem(int id, Map<String, dynamic> data) async {
    final response = await http
        .put(
          Uri.parse('$baseUrl/menuitems/$id'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode(data),
        )
        .timeout(timeoutDuration);

    if (response.statusCode != 200) {
      throw Exception('Không cập nhật được món');
    }
  }

  static Future<String> deleteMenuItem(int id) async {
    final response = await http
        .delete(Uri.parse('$baseUrl/menuitems/$id'))
        .timeout(timeoutDuration);

    if (response.statusCode == 200) {
      final jsonResponse = jsonDecode(response.body);
      if (jsonResponse['success'] != true) {
        throw Exception(jsonResponse['message'] ?? 'Không ngừng bán được món');
      }
      return jsonResponse['message'] ?? 'Đã ngừng bán món';
    }
    
    throw Exception('Không ngừng bán được món (mã lỗi ${response.statusCode})');
  }

  static Future<ReportSummary> getReportSummary(
    DateTime from,
    DateTime to,
  ) async {
    final fromStr = from.toIso8601String().split('T')[0];
    final toStr = to.toIso8601String().split('T')[0];

    final response = await http
        .get(Uri.parse('$baseUrl/reports/summary?from=$fromStr&to=$toStr'))
        .timeout(timeoutDuration);

    if (response.statusCode == 200) {
      final jsonResponse = jsonDecode(response.body);
      return ReportSummary.fromJson(jsonResponse['data']);
    }
    throw Exception('Không tải được báo cáo doanh thu');
  }

  static Future<List<Map<String, dynamic>>> getCategories() async {
    final response = await http
        .get(Uri.parse('$baseUrl/categories'))
        .timeout(timeoutDuration);
    if (response.statusCode == 200) {
      final jsonResponse = jsonDecode(response.body);
      return (jsonResponse['data'] as List)
          .map((e) => e as Map<String, dynamic>)
          .toList();
    }
    return [];
  }

  static Future<List<Map<String, dynamic>>> getIngredients() async {
    final response = await http
        .get(Uri.parse('$baseUrl/ingredients'))
        .timeout(timeoutDuration);
    if (response.statusCode == 200) {
      final jsonResponse = jsonDecode(response.body);
      return (jsonResponse['data'] as List)
          .map((e) => e as Map<String, dynamic>)
          .toList();
    }
    return [];
  }

  
  static Future<void> createIngredient(Map<String, dynamic> data) async {
    final response = await http
        .post(
          Uri.parse('$baseUrl/ingredients'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode(data),
        )
        .timeout(timeoutDuration);

    if (response.statusCode != 200 && response.statusCode != 201) {
      var msg = 'Không thêm được nguyên liệu';
      try {
        final j = jsonDecode(response.body);
        if (j['message'] is String && (j['message'] as String).isNotEmpty) {
          msg = j['message'];
        }
      } catch (_) {}
      throw Exception(msg);
    }
  }
}
