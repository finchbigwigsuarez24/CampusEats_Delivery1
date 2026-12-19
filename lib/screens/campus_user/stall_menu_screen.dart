import 'package:material_ui/material_ui.dart';

import '../orders_screen.dart';
import '../../models/pickup_order.dart';
import '../../services/order_service.dart';
import '../../models/product.dart';
import '../../services/product_service.dart';

class StallMenuScreen extends StatefulWidget {
  final String stallId;
  final String stallName;

  const StallMenuScreen({
    super.key,
    required this.stallId,
    required this.stallName,
  });

  @override
  State<StallMenuScreen> createState() => _StallMenuScreenState();
}

class _StallMenuScreenState extends State<StallMenuScreen> {
  final Basket basket = {};
  bool placing = false;

  Future<void> checkout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: Text('Pickup at ${widget.stallName}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            OrderSummary(basket),
            const Text(
              'Pay in person when you collect your food. Stock is confirmed when staff accept.',
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Edit'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Place order'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    setState(() => placing = true);
    try {
      await OrderService().place(widget.stallId, widget.stallName, basket);
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const OrdersScreen()),
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => placing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e is StateError
                ? e.message
                : 'Order not placed. Check your connection and try again.',
          ),
        ),
      );
    }
  }

  late final Stream<List<Product>> _products = ProductService()
      .getProductsForStall(widget.stallId);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.stallName)),
      bottomNavigationBar: basket.isEmpty
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    IconButton(
                      tooltip: 'Clear cart',
                      onPressed: placing ? null : () => setState(basket.clear),
                      icon: const Icon(Icons.delete_outline),
                    ),
                    Expanded(
                      child: FilledButton(
                        onPressed: placing ? null : checkout,
                        child: Text(
                          placing
                              ? 'Placing order…'
                              : 'Review order · ${total(basket)}',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
      body: StreamBuilder<List<Product>>(
        stream: _products,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text('Unable to load products.'));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final products = snapshot.data!;
          if (products.isEmpty) {
            return const Center(child: Text('No products available yet.'));
          }
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: products.length,
            itemBuilder: (context, index) {
              final product = products[index];
              final available = product.isAvailable && product.stock > 0;
              final count = basket[product.id]?.quantity ?? 0;
              return Card(
                child: ListTile(
                  title: Text('${product.name} · ${money(product.price)}'),
                  subtitle: Text(
                    available ? 'In stock: ${product.stock}' : 'Unavailable',
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (count > 0) ...[
                        IconButton(
                          tooltip: 'Remove one',
                          onPressed: placing
                              ? null
                              : () => setState(() {
                                  if (count == 1) {
                                    basket.remove(product.id);
                                  } else {
                                    final old = basket[product.id]!;
                                    basket[product.id] = (
                                      name: old.name,
                                      price: old.price,
                                      quantity: count - 1,
                                    );
                                  }
                                }),
                          icon: const Icon(Icons.remove),
                        ),
                        Text('$count'),
                      ],
                      IconButton(
                        tooltip: 'Add one',
                        onPressed:
                            placing || !available || count >= product.stock
                            ? null
                            : () {
                                if (count == 0 && basket.length >= 7) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'Up to 7 different products per order.',
                                      ),
                                    ),
                                  );
                                  return;
                                }
                                setState(
                                  () => basket[product.id] = (
                                    name: product.name,
                                    price: product.price,
                                    quantity: count + 1,
                                  ),
                                );
                              },
                        icon: const Icon(Icons.add_circle_outline),
                      ),
                    ],
                  ),
                  isThreeLine: true,
                ),
              );
            },
          );
        },
      ),
    );
  }
}
