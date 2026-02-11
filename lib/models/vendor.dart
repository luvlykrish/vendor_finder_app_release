class Vendor {
  final String? id;
  final String name;
  final String category;
  final String phone;
  final String? businessName;
  final String? vendorType;
  final double? latitude;
  final double? longitude;
  final bool? available;
  final bool? homeDelivery;
  final bool? checkedIn;
  final String? orderPreference;
  final String? photoUrl;
  Vendor({
    this.id,
    required this.name,
    required this.category,
    required this.phone,
    this.businessName,
    this.vendorType,
    this.latitude,
    this.longitude,
    this.available,
    this.homeDelivery,
    this.checkedIn,
    this.orderPreference,
    this.photoUrl,
  });

  factory Vendor.fromJson(Map<String, dynamic> json) {
    return Vendor(
      id: json['_id'] as String?,
      name: json['name']?.toString() ?? '',
      category: json['category']?.toString() ?? '',
      phone: json['phone']?.toString() ?? '',
      businessName: json['businessName']?.toString(),
      vendorType: json['vendorType']?.toString(),
      latitude: json['latitude'] != null
          ? (json['latitude'] as num).toDouble()
          : null,
      longitude: json['longitude'] != null
          ? (json['longitude'] as num).toDouble()
          : null,
      available: json['available'] is bool ? json['available'] as bool : null,
      homeDelivery: json['homeDelivery'] is bool
          ? json['homeDelivery'] as bool
          : null,
      checkedIn: json['checkedIn'] is bool ? json['checkedIn'] as bool : null,
      orderPreference: json['orderPreference'] ?? 'whatsapp',
      photoUrl: json['photoUrl']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
    if (id != null) '_id': id,
    'name': name,
    'category': category,
    'phone': phone,
    if (businessName != null) 'businessName': businessName,
    if (vendorType != null) 'vendorType': vendorType,
    'latitude': latitude,
    'longitude': longitude,
    'available': available,
    'homeDelivery': homeDelivery,
    'checkedIn': checkedIn,
    'orderPreference': orderPreference,
    if (photoUrl != null) 'photoUrl': photoUrl,
  };

  Vendor copyWith({
    String? id,
    String? name,
    String? category,
    String? phone,
    String? businessName,
    String? vendorType,
    double? latitude,
    double? longitude,
    bool? available,
    bool? homeDelivery,
    bool? checkedIn,
    String? orderPreference,
    String? photoUrl,
  }) {
    return Vendor(
      id: id ?? this.id,
      name: name ?? this.name,
      category: category ?? this.category,
      phone: phone ?? this.phone,
      businessName: businessName ?? this.businessName,
      vendorType: vendorType ?? this.vendorType,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      available: available ?? this.available,
      homeDelivery: homeDelivery ?? this.homeDelivery,
      checkedIn: checkedIn ?? this.checkedIn,
      orderPreference: orderPreference ?? this.orderPreference,
      photoUrl: photoUrl ?? this.photoUrl,
    );
  }

  void operator [](String other) {}
}
