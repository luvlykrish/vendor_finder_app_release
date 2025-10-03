class Order {
  final String? id;
  final String customerPhone;
  final String? vendorPhone;
  final DateTime? createdAt;
  final String? status;
  final double? totalAmount;

  Order({
    this.id,
    required this.customerPhone,
    this.vendorPhone,
    this.createdAt,
    this.status,
    this.totalAmount,
  });

  factory Order.fromJson(Map<String, dynamic> json) => Order(
    id: json['id'],
    customerPhone: json['customerPhone'] ?? '',
    vendorPhone: json['vendorPhone']?.toString(),
    createdAt: json['createdAt'] != null
        ? DateTime.parse(json['createdAt'])
        : null,
    status: json['status']?.toString(),
    totalAmount: json['totalAmount'] != null
        ? (json['totalAmount'] as num).toDouble()
        : null,
  );

  Map<String, dynamic> toJson() => {
    if (id != null) 'id': id,
    'customerPhone': customerPhone,
    if (vendorPhone != null) 'vendorPhone': vendorPhone,
    if (createdAt != null) 'createdAt': createdAt!.toIso8601String(),
    if (status != null) 'status': status,
    if (totalAmount != null) 'totalAmount': totalAmount,
  };
}
