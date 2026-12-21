import 'package:cloud_firestore/cloud_firestore.dart' show FirebaseException;
import 'package:material_ui/material_ui.dart';
import '../models/pickup_order.dart';
import '../services/order_service.dart';

class OrderSummary extends StatelessWidget {
  final Basket items;
  const OrderSummary(this.items, {super.key});
  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (final line in items.values)
        Row(
          children: [
            Expanded(child: Text('${line.quantity} × ${line.name}')),
            Text(money(line.price * line.quantity)),
          ],
        ),
      const Divider(),
      Align(
        alignment: Alignment.centerRight,
        child: Text(
          'Total: ${total(items)}',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
    ],
  );
}

class OrdersScreen extends StatefulWidget {
  final String? stallId;
  const OrdersScreen({super.key, this.stallId});
  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  final service = OrderService();
  late Stream<OrderFeed> orders = service.watch(widget.stallId);
  final busy = <String>{};
  bool get staff => widget.stallId != null;

  Future<void> removeFromHistory(PickupOrder order) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete from history?'),
        content: Text(
          'This removes the order from ${order.stallName} from your history only. The stall keeps its record.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Keep'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    setState(() => busy.add(order.id));
    try {
      await service.removeFromHistory(order);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not delete from history. Try again.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => busy.remove(order.id));
    }
  }

  Future<void> change(PickupOrder order, OrderStatus next) async {
    if (next == OrderStatus.completed) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Confirm pickup'),
          content: Text(
            'Have you received ${total(order.items)} at the stall and handed over the order?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Not yet'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Paid and picked up'),
            ),
          ],
        ),
      );
      if (!mounted || confirmed != true) return;
    }
    setState(() => busy.add(order.id));
    try {
      await service.change(order, next, widget.stallId);
      if (mounted && next.archived) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${next.label} · Moved to History')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              e is StateError
                  ? e.message
                  : 'Could not update order. Try again.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => busy.remove(order.id));
    }
  }

  @override
  Widget build(BuildContext context) => DefaultTabController(
    length: 2,
    child: Scaffold(
      appBar: AppBar(
        title: Text(staff ? 'Manage orders' : 'My orders'),
        bottom: const TabBar(
          tabs: [
            Tab(text: 'Active'),
            Tab(text: 'History'),
          ],
        ),
      ),
      body: StreamBuilder<OrderFeed>(
        stream: orders,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            final error = snapshot.error;
            final denied =
                error is FirebaseException && error.code == 'permission-denied';
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    denied
                        ? (staff
                              ? 'Access denied. Check your stall assignment and Firestore permissions.'
                              : 'Access denied. Check your account permissions.')
                        : 'Unable to load orders. Check your connection.',
                    textAlign: TextAlign.center,
                  ),
                  TextButton(
                    onPressed: () =>
                        setState(() => orders = service.watch(widget.stallId)),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final feed = snapshot.requireData;
          return Column(
            children: [
              if (feed.invalid > 0)
                Text(
                  'Orders with invalid data: ${feed.invalid}. Contact an administrator.',
                ),
              Expanded(
                child: TabBarView(
                  children: [
                    for (final archived in [false, true])
                      orderList(
                        feed.orders
                            .where((o) => o.status.archived == archived)
                            .toList(),
                        archived,
                      ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    ),
  );

  Widget orderList(List<PickupOrder> list, bool archived) {
    if (list.isEmpty) {
      return Center(
        child: Text(archived ? 'No past orders yet.' : 'No active orders.'),
      );
    }
    final local = MaterialLocalizations.of(context);
    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: list.length,
      itemBuilder: (context, i) {
        final o = list[i];
        final date = o.created;
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${o.stallName} · #${o.id.substring(0, o.id.length.clamp(0, 6)).toUpperCase()}',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                if (date != null)
                  Text(
                    '${local.formatMediumDate(date)} · ${local.formatTimeOfDay(TimeOfDay.fromDateTime(date))}',
                  ),
                Chip(label: Text(o.status.label)),
                OrderSummary(o.items),
                if (!archived && !staff)
                  const Text(
                    'Show your order number and pay at the stall when ready.',
                  ),
                if (o.status == OrderStatus.completed)
                  const Text('Paid at stall · Picked up'),
                Wrap(
                  spacing: 8,
                  children: [
                    if (archived && !staff)
                      TextButton.icon(
                        onPressed: busy.contains(o.id)
                            ? null
                            : () => removeFromHistory(o),
                        icon: const Icon(Icons.delete_outline),
                        label: const Text('Delete from history'),
                      ),
                    for (final action in o.status.actions(staff))
                      OutlinedButton(
                        onPressed: busy.contains(o.id)
                            ? null
                            : () => change(o, action),
                        child: Text(switch (action) {
                          OrderStatus.preparing => 'Accept & prepare',
                          OrderStatus.ready => 'Mark ready',
                          OrderStatus.completed => 'Confirm payment & pickup',
                          OrderStatus.rejected => 'Reject',
                          _ => 'Cancel order',
                        }),
                      ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
