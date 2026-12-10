class OrderItem {
  final int orderItemId;
  final int menuItemId;
  final String name;
  final int quantity;
  final double price;
  final String itemStatus; // pending/waiting | done | cancelled
  final String? cancelStatus; // null | requested | rejected | approved
  final String? note;

  OrderItem({
    this.orderItemId = 0,
    required this.menuItemId,
    required this.name,
    required this.quantity,
    required this.price,
    this.itemStatus = 'waiting',
    this.cancelStatus,
    this.note,
  });

  factory OrderItem.fromJson(Map<String, dynamic> json) {
    return OrderItem(
      orderItemId: json['orderItemId'] ?? 0,
      menuItemId: json['menuItemId'] ?? 0,
      name: json['itemName'] ?? json['name'] ?? '',
      quantity: json['quantity'] ?? 1,
      price: (json['unitPrice'] ?? json['price'] ?? 0).toDouble(),
      itemStatus: json['itemStatus'] ?? 'waiting',
      cancelStatus: json['cancelStatus'],
      note: json['note'],
    );
  }

  Map<String, dynamic> toJson() => {
    'orderItemId': orderItemId,
    'menuItemId': menuItemId,
    'itemName': name,
    'quantity': quantity,
    'unitPrice': price,
    'itemStatus': itemStatus,
    'cancelStatus': cancelStatus,
    'note': note,
  };
}

class OrderResponseDto {
  final String orderId;
  final String tableCode;
  final DateTime orderDate;
  final List<OrderItem> items;
  final double totalAmount;
  String status; // 'Pending', 'Processing', 'Done'
  final String? customerEmail;

  OrderResponseDto({
    required this.orderId,
    required this.tableCode,
    required this.orderDate,
    required this.items,
    required this.totalAmount,
    this.status = 'Pending',
    this.customerEmail,
  });

  factory OrderResponseDto.fromJson(Map<String, dynamic> json) {
    return OrderResponseDto(
      orderId: json['orderId']?.toString() ?? '',
      tableCode: json['tableCode'] ?? '',
      orderDate: json['createdAt'] != null 
          ? DateTime.parse(json['createdAt']) 
          : (json['orderDate'] != null ? DateTime.parse(json['orderDate']) : DateTime.now()),
      items: json['items'] != null ? (json['items'] as List).map((i) => OrderItem.fromJson(i)).toList() : [],
      totalAmount: (json['totalAmount'] ?? 0).toDouble(),
      status: json['status'] ?? 'Pending',
      customerEmail: json['customerEmail'],
    );
  }
}
