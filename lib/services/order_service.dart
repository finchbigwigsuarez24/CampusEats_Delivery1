import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/pickup_order.dart';
import '../models/product.dart';

class OrderService {
  final _db = FirebaseFirestore.instance;
  String get _uid => FirebaseAuth.instance.currentUser!.uid;
  CollectionReference<Map<String, dynamic>> get _orders =>
      _db.collection('orders');

  Stream<OrderFeed> watch(String? stallId) => _orders
      .where(stallId == null ? 'userId' : 'stallId', isEqualTo: stallId ?? _uid)
      .snapshots()
      .map((snapshot) => decodeOrders(
        snapshot.docs.map((doc) => MapEntry(doc.id, doc.data())),
        staff: stallId != null,
      ));

  Future<void> removeFromHistory(PickupOrder order) =>
      _orders.doc(order.id).update({'hiddenByCustomer': true});

  Future<void> place(String stallId, String stallName, Basket basket) async {
    final ref = _orders.doc();
    final uid = _uid;
    await _db.runTransaction((tx) async {
      final stall = (await tx.get(
        _db.collection('stalls').doc(stallId),
      )).data();
      if (stall?['isActive'] != true ||
          stall?['isOpen'] != true ||
          stall?['name'] != stallName) {
        throw StateError('This stall has changed or closed. Reopen its menu.');
      }
      await _checkItems(tx, stallId, basket, deduct: false);
      tx.set(ref, {
        'userId': uid,
        'stallId': stallId,
        'stallName': stallName,
        'status': 'pending',
        'created': FieldValue.serverTimestamp(),
        'items': basket.map(
          (id, line) => MapEntry(id, {
            'name': line.name,
            'price': line.price,
            'quantity': line.quantity,
          }),
        ),
      });
    });
  }

  Future<void> change(
    PickupOrder order,
    OrderStatus next,
    String? stallId,
  ) async {
    final ref = _orders.doc(order.id);
    await _db.runTransaction((tx) async {
      final current = (await tx.get(ref)).data();
      if (current?['status'] != order.status.name ||
          !order.status.actions(stallId != null).contains(next)) {
        throw StateError('Order status has changed. Check the latest status.');
      }
      if (next == OrderStatus.preparing) {
        await _checkItems(tx, stallId!, order.items, deduct: true);
      }
      tx.update(ref, {'status': next.name});
    });
  }

  Future<void> _checkItems(
    Transaction tx,
    String stallId,
    Basket basket, {
    required bool deduct,
  }) async {
    final remaining = <String, int>{};
    final products = _db.collection('products');
    for (final entry in basket.entries) {
      final doc = await tx.get(products.doc(entry.key));
      remaining[entry.key] = remainingStock(
        Product.fromMap(doc.id, doc.data() ?? {}),
        entry.value,
        stallId,
      );
    }
    if (deduct) {
      remaining.forEach(
        (id, stock) => tx.update(products.doc(id), {'stock': stock}),
      );
    }
  }
}

typedef OrderFeed = ({List<PickupOrder> orders, int invalid});

OrderFeed decodeOrders(
  Iterable<MapEntry<String, Map<String, dynamic>>> documents, {
  required bool staff,
}) {
  final orders = <PickupOrder>[];
  var invalid = 0;
  for (final doc in documents) {
    final data = doc.value;
    if (!staff && data['hiddenByCustomer'] == true) continue;
    try {
      final items = data['items'] as Map;
      if (items.isEmpty) throw const FormatException('Empty order');
      final basket = <String, OrderLine>{};
      for (final entry in items.entries) {
        final line = entry.value as Map;
        final quantity = line['quantity'] as num;
        final price = line['price'] as num;
        if (!quantity.isFinite || quantity < 1 || quantity % 1 != 0 ||
            !price.isFinite || price < 0) {
          throw const FormatException('Invalid order line');
        }
        basket[entry.key as String] = (
          name: line['name'] as String,
          price: price,
          quantity: quantity.toInt(),
        );
      }
      orders.add(PickupOrder(
        doc.key,
        data['stallName'] as String,
        OrderStatus.values.byName(data['status'] as String),
        (data['created'] as Timestamp?)?.toDate(),
        basket,
      ));
    } on TypeError {
      invalid++;
    } on ArgumentError {
      invalid++;
    } on FormatException {
      invalid++;
    }
  }
  orders.sort((a, b) => (b.created?.millisecondsSinceEpoch ?? 0)
      .compareTo(a.created?.millisecondsSinceEpoch ?? 0));
  return (orders: orders, invalid: invalid);
}
