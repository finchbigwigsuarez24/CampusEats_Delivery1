import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/product.dart';

class ProductService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _products =>
      _firestore.collection('products');

  //  Retrieves products by stall ID
  Stream<List<Product>> getProductsForStall(String stallId) {
    return _products
        .where('stallId', isEqualTo: stallId)
        .snapshots()
        .map((snapshot) {
      final products = snapshot.docs
          .map((doc) => Product.fromMap(doc.id, doc.data()))
          .toList();
      products.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
      return products;
    });
  }

  // Creates a product document
  Future<void> addProduct({
    required String name,
    required num price,
    required String stallId,
    required bool isAvailable,
    required int stock,
  }) async {
    await _products.add({
      'name': name.trim(),
      'price': price,
      'stallId': stallId,
      'isAvailable': isAvailable,
      'stock': stock,
    });
  }

  // Updates an existing product
  Future<void> updateProduct({
    required String productId,
    required String name,
    required num price,
    required String stallId,
    required bool isAvailable,
    required int stock,
  }) async {
    await _products.doc(productId).update({
      'name': name.trim(),
      'price': price,
      'stallId': stallId,
      'isAvailable': isAvailable,
      'stock': stock,
    });
  }

  // Changes availability
  Future<void> setAvailability({
    required String productId,
    required bool isAvailable,
  }) async {
    await _products.doc(productId).update({
      'isAvailable': isAvailable,
    });
  }

  // Deletes a product
  Future<void> deleteProduct(String productId) async {
    await _products.doc(productId).delete();
  }
}
