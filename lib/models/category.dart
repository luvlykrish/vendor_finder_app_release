class Category {
  final String? id; // optional id, can be null for 'Any' option
  final String name;

  Category({this.id, required this.name});

  // All categories including "Any" - for search/filter
  static List<Category> predefined() => [
    Category(id: null, name: 'Any'),
    ...registrationCategories(),
  ];

  // Categories for vendor registration (without "Any")
  static List<Category> registrationCategories() => [
    Category(id: 'electronics', name: 'Electronics'),
    Category(id: 'repair', name: 'Repair & Services'),
    Category(id: 'accessories', name: 'Accessories'),
    Category(id: 'food', name: 'Food & Beverages'),
    Category(id: 'grocery', name: 'Grocery & Essentials'),
    Category(id: 'fashion', name: 'Fashion & Apparel'),
    Category(id: 'health', name: 'Health & Wellness'),
    Category(id: 'beauty', name: 'Beauty & Personal Care'),
    Category(id: 'home', name: 'Home & Furniture'),
    Category(id: 'sports', name: 'Sports & Fitness'),
    Category(id: 'books', name: 'Books & Stationery'),
    Category(id: 'toys', name: 'Toys & Games'),
    Category(id: 'auto', name: 'Automotive'),
    Category(id: 'jewelry', name: 'Jewelry & Watches'),
    Category(id: 'art', name: 'Art & Crafts'),
    Category(id: 'pet', name: 'Pet Supplies'),
    Category(id: 'garden', name: 'Garden & Outdoor'),
    Category(id: 'tools', name: 'Tools & Hardware'),
    Category(id: 'mobile', name: 'Mobile & Gadgets'),
    Category(id: 'computer', name: 'Computers & IT'),
    Category(id: 'camera', name: 'Cameras & Photography'),
    Category(id: 'appliances', name: 'Home Appliances'),
    Category(id: 'gifts', name: 'Gifts & Occasions'),
    Category(id: 'other', name: 'Other'),
  ];

  // Optional: from JSON if fetched from server
  factory Category.fromJson(Map<String, dynamic> json) =>
      Category(id: json['id'] as String?, name: json['name'] as String);

  Map<String, dynamic> toJson() => {'id': id, 'name': name};

  @override
  String toString() => name;
}
