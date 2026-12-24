import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../models/product.dart';
import '../../services/store.dart';
import '../orders/orders_screen.dart';

/// Add, edit and delete products. Only admins can open it,
/// and the Firestore rules also block everyone else.
class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});
  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  late final Stream<List<Product>> _products = productsStream();

  void _edit([Product? product]) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => ProductFormScreen(product)));

  Future<void> _seed() => runSafely(context, () async {
        final added = await seedCatalogue();
        if (mounted) showMessage(context, added == 0 ? 'Already loaded' : 'Added $added products');
      });

  Future<void> _delete(Product p) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete product?'),
        content: Text(p.name),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete')),
        ],
      ),
    );
    if (yes == true && mounted) await runSafely(context, () => deleteProduct(p.id), success: 'Deleted');
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Admin panel'), actions: [
          IconButton(
            tooltip: 'Customer orders',
            icon: const Icon(Icons.receipt_long),
            onPressed: () =>
                Navigator.push(context, MaterialPageRoute(builder: (_) => const OrdersScreen(admin: true))),
          ),
          IconButton(tooltip: 'Load starter catalogue', icon: const Icon(Icons.cloud_upload), onPressed: _seed),
        ]),
        floatingActionButton: FloatingActionButton.extended(
          backgroundColor: C.red,
          foregroundColor: C.white,
          onPressed: _edit,
          icon: const Icon(Icons.add),
          label: const Text('Add product'),
        ),
        body: AsyncView<List<Product>>(
          stream: _products,
          builder: (context, products) {
            if (products.isEmpty) {
              return EmptyState(
                icon: Icons.inventory_2_outlined,
                title: 'No products yet',
                action: FilledButton(onPressed: _seed, child: const Text('Load starter catalogue')),
              );
            }
            return ListView.builder(
              padding: const EdgeInsets.only(bottom: 90),
              itemCount: products.length,
              itemBuilder: (context, i) {
                final p = products[i];
                return ListTile(
                  leading: ProductImage(p.image, width: 56, height: 56),
                  title: Text(p.name),
                  subtitle: Text('${egp(p.price)}  ·  stock ${p.stock}'),
                  onTap: () => _edit(p),
                  trailing: IconButton(icon: const Icon(Icons.delete_outline), onPressed: () => _delete(p)),
                );
              },
            );
          },
        ),
      );
}

/// One form for both "add" (product == null) and "edit".
class ProductFormScreen extends StatefulWidget {
  const ProductFormScreen(this.product, {super.key});
  final Product? product;
  @override
  State<ProductFormScreen> createState() => _ProductFormScreenState();
}

class _ProductFormScreenState extends State<ProductFormScreen> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.product?.name);
  late final _anime = TextEditingController(text: widget.product?.anime);
  late final _price = TextEditingController(text: widget.product?.price.toString());
  late final _stock = TextEditingController(text: widget.product?.stock.toString());
  late final _description = TextEditingController(text: widget.product?.description);
  late final _images = TextEditingController(text: widget.product?.images.join('\n'));
  late final _sizes = TextEditingController(text: widget.product?.sizes.join(', '));
  late String _category =
      categories.contains(widget.product?.category) ? widget.product!.category : categories.first;
  late bool _featured = widget.product?.featured ?? false;
  bool _busy = false;

  @override
  void dispose() {
    for (final c in [_name, _anime, _price, _stock, _description, _images, _sizes]) {
      c.dispose();
    }
    super.dispose();
  }

  List<String> _split(String text, String separator) =>
      text.split(separator).map((s) => s.trim()).where((s) => s.isNotEmpty).toList();

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      await saveProduct(Product(
        id: widget.product?.id ?? '',
        name: _name.text.trim(),
        anime: _anime.text.trim(),
        category: _category,
        price: int.parse(_price.text),
        stock: int.parse(_stock.text),
        description: _description.text.trim(),
        images: _split(_images.text, '\n'),
        sizes: _split(_sizes.text.toUpperCase(), ','),
        featured: _featured,
      ));
      if (!mounted) return;
      showMessage(context, 'Product saved');
      Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        showMessage(context, errorText(e), error: true);
        setState(() => _busy = false);
      }
    }
  }

  Widget _field(TextEditingController controller, String label,
          {bool number = false, bool required = true, int lines = 1}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextFormField(
          controller: controller,
          maxLines: lines,
          keyboardType: number ? TextInputType.number : (lines > 1 ? TextInputType.multiline : TextInputType.text),
          inputFormatters: number
              ? [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)]
              : null,
          decoration: InputDecoration(labelText: label),
          validator: required ? (v) => validateRequired(v, 'Required') : null,
        ),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(widget.product == null ? 'Add product' : 'Edit product')),
        body: Form(
          key: _form,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              _field(_name, 'Name'),
              _field(_anime, 'Anime'),
              DropdownButtonFormField<String>(
                initialValue: _category,
                decoration: const InputDecoration(labelText: 'Category'),
                items: [for (final c in categories) DropdownMenuItem(value: c, child: Text(c))],
                onChanged: (v) => _category = v ?? _category,
              ),
              const SizedBox(height: 12),
              _field(_price, 'Price (EGP)', number: true),
              _field(_stock, 'Stock quantity', number: true),
              _field(_description, 'Description', lines: 3),
              _field(_images, 'Image links, one per line', lines: 3),
              _field(_sizes, 'Sizes, e.g. S, M, L (leave empty if none)', required: false),
              SwitchListTile(
                  title: const Text('Show in Featured'),
                  value: _featured,
                  onChanged: (v) => setState(() => _featured = v)),
              const SizedBox(height: 12),
              AizoButton('Save', busy: _busy, onPressed: _save),
            ]),
          ),
        ),
      );
}
