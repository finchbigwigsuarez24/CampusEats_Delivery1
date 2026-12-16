import 'package:material_ui/material_ui.dart';
import 'package:firebase_core/firebase_core.dart';

import '../../models/product.dart';
import '../../services/product_service.dart';
import '../../widgets/primary_button.dart';

class ProductFormScreen extends StatefulWidget {
  final String stallId;
  final Product? product;

  const ProductFormScreen({
    super.key,
    required this.stallId,
    this.product,
  });

  @override
  State<ProductFormScreen> createState() => _ProductFormScreenState();
}

class _ProductFormScreenState extends State<ProductFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _priceController = TextEditingController();
  final _stockController = TextEditingController();
  final _productService = ProductService();

  bool _isAvailable = true;
  bool _isSaving = false;

  bool get _isEditing => widget.product != null;

  @override
  void initState() {
    super.initState();
    final product = widget.product;
    if (product != null) {
      _nameController.text = product.name;
      _priceController.text = product.price.toString();
      _stockController.text = product.stock.toString();
      _isAvailable = product.isAvailable;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _priceController.dispose();
    _stockController.dispose();
    super.dispose();
  }

  Future<void> _saveProduct() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);
    try {
      final name = _nameController.text.trim();
      final price = num.parse(_priceController.text.trim());
      final stock = int.parse(_stockController.text.trim());

      if (_isEditing) {
        await _productService.updateProduct(
          productId: widget.product!.id,
          name: name,
          price: price,
          stallId: widget.stallId,
          isAvailable: _isAvailable,
          stock: stock,
        );
      } else {
        await _productService.addProduct(
          name: name,
          price: price,
          stallId: widget.stallId,
          isAvailable: _isAvailable,
          stock: stock,
        );
      }

      if (!mounted) return;
      Navigator.pop(context, true);
    } on FirebaseException catch (error) {
      _showError(error.message ?? 'Unable to save product.');
    } catch (_) {
      _showError('Unable to save product. Please try again.');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  String? _validateName(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Enter a product name.';
    }
    return null;
  }

  String? _validatePrice(String? value) {
    final price = num.tryParse(value?.trim() ?? '');
    if (price == null || !price.isFinite || price < 0) {
      return 'Enter a valid price (zero or higher).';
    }
    return null;
  }

  String? _validateStock(String? value) {
    final stock = int.tryParse(value?.trim() ?? '');
    if (stock == null || stock < 0) {
      return 'Enter a whole number (zero or higher).';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Product' : 'Add Product'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  _isEditing ? 'Update product details' : 'Enter the product details',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF174B35),
                  ),
                ),
                const SizedBox(height: 20),
                const Text('Product Name'),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _nameController,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    hintText: 'e.g. Chicken Rice Meal',
                    prefixIcon: Icon(Icons.fastfood_outlined),
                  ),
                  validator: _validateName,
                ),
                const SizedBox(height: 18),
                const Text('Price (₱)'),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _priceController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    hintText: 'e.g. 75.00',
                    prefixIcon: Icon(Icons.payments_outlined),
                  ),
                  validator: _validatePrice,
                ),
                const SizedBox(height: 18),
                const Text('Stock'),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _stockController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    hintText: 'Available quantity',
                    prefixIcon: Icon(Icons.inventory_2_outlined),
                  ),
                  validator: _validateStock,
                ),
                const SizedBox(height: 12),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  activeThumbColor: const Color(0xFF176B45),
                  title: const Text(
                    'Product available',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(_isAvailable ? 'Customers can order this product' : 'Hidden from ordering as unavailable'),
                  value: _isAvailable,
                  onChanged: (value) => setState(() => _isAvailable = value),
                ),
                const SizedBox(height: 24),
                PrimaryButton(
                  label: _isEditing ? 'Save Changes' : 'Add Product',
                  onPressed: _saveProduct,
                  isLoading: _isSaving,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
