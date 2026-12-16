import 'package:flutter_test/flutter_test.dart';
import 'package:campuseats/models/product.dart';

void main() {
  group('Product', () {
    test('reads the five product fields and Firestore document ID', () {
      final product = Product.fromMap('product-123', {
        'name': 'Sample Product',
        'price': 10,
        'stallId': 'stall-123',
        'isAvailable': true,
        'stock': 20,
      });

      expect(product.id, 'product-123');
      expect(product.name, 'Sample Product');
      expect(product.price, 10);
      expect(product.stallId, 'stall-123');
      expect(product.isAvailable, isTrue);
      expect(product.stock, 20);
    });

    test('writes exactly the five agreed Firestore fields', () {
      const product = Product(
        id: 'product-123',
        name: 'Sample Product',
        price: 10,
        stallId: 'stall-123',
        isAvailable: true,
        stock: 20,
      );

      final data = product.toMap();

      expect(data.keys.toSet(), {
        'name',
        'price',
        'stallId',
        'isAvailable',
        'stock',
      });
      expect(data['name'], 'Sample Product');
      expect(data['price'], 10);
      expect(data['stallId'], 'stall-123');
      expect(data['isAvailable'], isTrue);
      expect(data['stock'], 20);
    });
  });
}
