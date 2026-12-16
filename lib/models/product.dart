// Define what information an object should contain.

class Product {
  final String id;
  final String name;
  final num price;
  final String stallId;
  final bool isAvailable;
  final int stock;

  const Product({
    required this.id,
    required this.name,
    required this.price,
    required this.stallId,
    required this.isAvailable,
    required this.stock,
  });

  // Converts a Firestore document into an object.
  factory Product.fromMap(String id, Map<String, dynamic> data) {
    return Product(
      id: id,
      name: data['name'] as String? ?? '',
      price: data['price'] as num? ?? 0,
      stallId: data['stallId'] as String? ?? '',
      isAvailable: data['isAvailable'] == true,
      stock: (data['stock'] as num?)?.toInt() ?? 0,
    );
  }

  // These are the only five fields written to a products document.
  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'price': price,
      'stallId': stallId,
      'isAvailable': isAvailable,
      'stock': stock,
    };
  }
}
