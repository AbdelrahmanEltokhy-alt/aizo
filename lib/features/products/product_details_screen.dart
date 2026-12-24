import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../models/product.dart';
import '../../services/store.dart';
import '../cart/cart_screen.dart';
import 'product_card.dart';

class ProductDetailsScreen extends StatefulWidget {
  const ProductDetailsScreen(this.productId, {super.key});
  final String productId;
  @override
  State<ProductDetailsScreen> createState() => _ProductDetailsScreenState();
}

class _ProductDetailsScreenState extends State<ProductDetailsScreen> {
  late final Stream<List<Product>> _products = productsStream();
  String _size = '';
  int _quantity = 1;
  int _photo = 0;
  bool _busy = false;

  Future<void> _add(Product p) async {
    if (p.sizes.isNotEmpty && !p.sizes.contains(_size)) {
      showMessage(context, 'Choose a size first', error: true);
      return;
    }
    setState(() => _busy = true);
    await runSafely(context, () => addToCart(p, size: _size, quantity: _quantity), success: 'Added to your cart');
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) => Material(
        color: C.white,
        child: AsyncView<List<Product>>(
        stream: _products,
        builder: (context, all) {
          final matches = all.where((p) => p.id == widget.productId);
          if (matches.isEmpty) {
            return Scaffold(
                appBar: AppBar(),
                body: const EmptyState(icon: Icons.remove_shopping_cart, title: 'This product was removed'));
          }
          return _page(matches.first, all);
        },
      ),
      );

  Widget _page(Product p, List<Product> all) {
    final related = all.where((o) => o.anime == p.anime && o.id != p.id).toList();
    final quantity = p.stock > 0 ? _quantity.clamp(1, p.stock) : 1;
    final titles = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: Text(p.anime), actions: [
        IconButton(
          tooltip: 'Open cart',
          icon: const Icon(Icons.shopping_cart_outlined),
          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CartScreen())),
        ),
      ]),
      body: ListView(children: [
        // Swipe to see the other photos.
        AspectRatio(
          aspectRatio: 4 / 3,
          child: PageView.builder(
            itemCount: p.images.isEmpty ? 1 : p.images.length,
            onPageChanged: (i) => setState(() => _photo = i),
            itemBuilder: (context, i) => ProductImage(p.images.isEmpty ? '' : p.images[i]),
          ),
        ),
        if (p.images.length > 1)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              for (var i = 0; i < p.images.length; i++)
                Container(
                  width: 8,
                  height: 8,
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  decoration: BoxDecoration(shape: BoxShape.circle, color: i == _photo ? C.red : C.light),
                ),
            ]),
          ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: Text(p.name, style: titles.titleLarge)),
              HeartButton(p.id),
            ]),
            Text('${p.anime}  ·  ${p.category}', style: const TextStyle(color: C.grey)),
            const SizedBox(height: 10),
            Text(egp(p.price), style: const TextStyle(color: C.red, fontSize: 24, fontWeight: FontWeight.w900)),
            const SizedBox(height: 4),
            Text(
              p.stock <= 0 ? 'Out of stock' : (p.stock <= 3 ? 'Only ${p.stock} left!' : 'In stock'),
              style: TextStyle(color: p.stock <= 3 ? C.orange : C.blue, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 16),
            Text('Description', style: titles.titleMedium),
            const SizedBox(height: 4),
            Text(p.description, style: const TextStyle(height: 1.5)),
            if (p.sizes.isNotEmpty) ...[
              const SizedBox(height: 16),
              Text('Size', style: titles.titleMedium),
              Wrap(spacing: 8, children: [
                for (final s in p.sizes)
                  ChoiceChip(label: Text(s), selected: _size == s, onSelected: (_) => setState(() => _size = s)),
              ]),
            ],
            if (p.stock > 0) ...[
              const SizedBox(height: 16),
              Row(children: [
                Text('Quantity', style: titles.titleMedium),
                const Spacer(),
                IconButton(
                    icon: const Icon(Icons.remove_circle_outline),
                    onPressed: quantity > 1 ? () => setState(() => _quantity = quantity - 1) : null),
                Text('$quantity', style: titles.titleMedium),
                IconButton(
                    icon: const Icon(Icons.add_circle_outline),
                    onPressed: quantity < p.stock ? () => setState(() => _quantity = quantity + 1) : null),
              ]),
            ],
            if (related.isNotEmpty) ...[
              const SizedBox(height: 16),
              Text('More from ${p.anime}', style: titles.titleMedium),
              const SizedBox(height: 10),
              ProductGrid(related, insideList: true),
            ],
          ]),
        ),
      ]),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: p.stock > 0
              ? AizoButton('Add to cart  ·  ${egp(p.price * quantity)}', busy: _busy, onPressed: () => _add(p))
              : const FilledButton(onPressed: null, child: Text('Sold out')),
        ),
      ),
    );
  }
}
