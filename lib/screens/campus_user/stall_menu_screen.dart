import 'package:material_ui/material_ui.dart';

import '../../models/product.dart';
import '../../services/product_service.dart';

class StallMenuScreen extends StatefulWidget {
  final String stallId;
  final String stallName;

  const StallMenuScreen({super.key, required this.stallId, required this.stallName});

  @override
  State<StallMenuScreen> createState() => _StallMenuScreenState();
}

class _StallMenuScreenState extends State<StallMenuScreen> {
  late final Stream<List<Product>> _products =
      ProductService().getProductsForStall(widget.stallId);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.stallName)),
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
              return Card(
                child: ListTile(
                  title: Text(product.name),
                  subtitle: Text(available ? 'In stock: ${product.stock}' : 'Unavailable'),
                  trailing: Text('₱${product.price.toStringAsFixed(2)}'),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
