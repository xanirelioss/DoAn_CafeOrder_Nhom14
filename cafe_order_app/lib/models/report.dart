class ReportSummary {
  final double totalRevenue;
  final int totalOrders;
  final int totalIngredients;
  final int lowStockCount;

  ReportSummary({
    required this.totalRevenue,
    required this.totalOrders,
    required this.totalIngredients,
    required this.lowStockCount,
  });

  factory ReportSummary.fromJson(Map<String, dynamic> json) {
    return ReportSummary(
      totalRevenue: (json['totalRevenue'] ?? 0).toDouble(),
      totalOrders: json['totalOrders'] ?? 0,
      totalIngredients: json['totalIngredients'] ?? 0,
      lowStockCount: (json['lowStockCount'] ?? 0).toInt(),
    );
  }
}
