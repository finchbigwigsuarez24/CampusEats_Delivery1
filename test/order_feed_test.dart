import 'package:campuseats/services/order_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final order = <String, dynamic>{
    'stallName': 'Cafe',
    'status': 'pending',
    'created': Timestamp(10, 0),
    'items': {
      'rice': {'name': 'Rice', 'quantity': 2.0, 'price': 15},
    },
  };
  final docs = <MapEntry<String, Map<String, dynamic>>>[
    MapEntry('old', {...order, 'status': 'completed', 'hiddenByCustomer': true}),
    MapEntry('bad', {...order, 'items': null}),
    MapEntry('unknown', {...order, 'status': 'unknown'}),
    MapEntry('new', {...order, 'created': Timestamp(20, 0)}),
  ];

  test('staff retain active and hidden history orders despite bad records', () {
    final feed = decodeOrders(docs, staff: true);
    expect(feed.invalid, 2);
    expect(feed.orders.map((o) => o.id), ['new', 'old']);
    expect(feed.orders.first.items['rice']!.quantity, 2);
    expect(feed.orders.last.status.archived, isTrue);
  });

  test('customer history stays hidden', () {
    final feed = decodeOrders(docs, staff: false);
    expect(feed.orders.single.id, 'new');
  });
}
