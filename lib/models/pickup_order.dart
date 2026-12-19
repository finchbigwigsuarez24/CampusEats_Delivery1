import 'product.dart';

enum OrderStatus {
  pending('Pending'),
  preparing('Preparing'),
  ready('Ready for pickup'),
  completed('Completed'),
  rejected('Rejected'),
  cancelled('Cancelled');

  const OrderStatus(this.label);
  final String label;
  bool get archived => index >= completed.index;

  List<OrderStatus> actions(bool staff) => switch (this) {
    pending => staff ? [preparing, rejected] : [cancelled],
    preparing when staff => [ready],
    ready when staff => [completed],
    _ => [],
  };
}

typedef OrderLine = ({String name, num price, int quantity});
typedef Basket = Map<String, OrderLine>;

String money(num price) => '₱${price.toStringAsFixed(2)}';
String total(Basket basket) => money(
  basket.values.fold<int>(
        0,
        (sum, line) => sum + (line.price * 100).round() * line.quantity,
      ) /
      100,
);

int remainingStock(Product product, OrderLine line, String stallId) {
  if (product.stallId != stallId ||
      !product.isAvailable ||
      product.stock < line.quantity ||
      line.quantity < 1 ||
      product.name != line.name ||
      product.price != line.price) {
    throw StateError(
      '${line.name} has changed or is unavailable. Review the order.',
    );
  }
  return product.stock - line.quantity;
}

class PickupOrder {
  final String id, stallName;
  final OrderStatus status;
  final DateTime? created;
  final Basket items;
  PickupOrder(this.id, this.stallName, this.status, this.created, this.items);
}
