import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/pickup_order.dart';
import '../models/product.dart';

class OrderService {
  final _db = FirebaseFirestore.instance;
  String get _uid => FirebaseAuth.instance.currentUser!.uid;
  CollectionReference<Map<String, dynamic>> get _orders =>
      _db.collection('orders');

  Stream<List<PickupOrder>> watch(String? stallId) => _orders
      .where(stallId == null ? 'userId' : 'stallId', isEqualTo: stallId ?? _uid)
      .snapshots()
      .map((snapshot) {
        final orders = snapshot.docs
            .where((doc) {
              return stallId != null || doc.data()['hiddenByCustomer'] != true;
            })
            .map((doc) {
              final data = doc.data();
              final items = data['items'] as Map<String, dynamic>;
              return PickupOrder(
                doc.id,
                data['stallName'],
                OrderStatus.values.byName(data['status']),
                (data['created'] as Timestamp?)?.toDate(),
                items.map<String, OrderLine>(
                  (id, v) => MapEntry(id, (
                    name: v['name'] as String,
                    price: v['price'] as num,
                    quantity: v['quantity'] as int,
                  )),
                ),
              );
            })
            .toList();
        orders.sort(
          (a, b) => (b.created?.millisecondsSinceEpoch ?? 0).compareTo(
            a.created?.millisecondsSinceEpoch ?? 0,
          ),
        );
        return orders;
      });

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
