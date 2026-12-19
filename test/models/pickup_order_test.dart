import 'package:campuseats/models/pickup_order.dart';
import 'package:campuseats/models/product.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const product = Product(
    id: 'p',
    stallId: 's',
    name: 'Rice',
    price: 12.50,
    stock: 3,
    isAvailable: true,
  );
  const line = (name: 'Rice', price: 12.50, quantity: 2);
  test('checkout sums item quantities in pesos', () {
    expect(
      total({'p': line, 'q': (name: 'Tea', price: 10, quantity: 1)}),
      '₱35.00',
    );
  });
  test('acceptance checks inventory, stall and price', () {
    expect(remainingStock(product, line, 's'), 1);
    expect(() => remainingStock(product, line, 'other'), throwsStateError);
    expect(
      () => remainingStock(product, (
        name: 'Rice',
        price: 12.50,
        quantity: 4,
      ), 's'),
      throwsStateError,
    );
    expect(
      () =>
          remainingStock(product, (name: 'Rice', price: 10, quantity: 1), 's'),
      throwsStateError,
    );
  });
  test('only pending orders allow customer cancellation', () {
    for (final status in OrderStatus.values) {
      expect(
        status.actions(false),
        status == OrderStatus.pending
            ? [OrderStatus.cancelled]
            : <OrderStatus>[],
      );
    }
  });
  test('staff must prepare before pickup and cannot reopen history', () {
    expect(OrderStatus.pending.actions(true), [
      OrderStatus.preparing,
      OrderStatus.rejected,
    ]);
    expect(OrderStatus.preparing.actions(true), [OrderStatus.ready]);
    expect(OrderStatus.ready.actions(true), [OrderStatus.completed]);
    for (final status in [
      OrderStatus.completed,
      OrderStatus.cancelled,
      OrderStatus.rejected,
    ]) {
      expect(status.archived, isTrue);
      expect(status.actions(true), isEmpty);
    }
  });
}
