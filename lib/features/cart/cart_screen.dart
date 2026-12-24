import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../models/product.dart';
import '../../services/store.dart';
import '../products/product_details_screen.dart';
import 'checkout_screen.dart';

class CartScreen extends StatefulWidget {
  const CartScreen({super.key, this.onShop});
  final VoidCallback? onShop;
  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  late final Stream<List<Product>> _products = productsStream();
  late final Stream<List<CartItem>> _cart = cartStream();

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('My cart')),
        body: AsyncView<List<Product>>(
          stream: _products,
          builder: (context, products) => AsyncView<List<CartItem>>(
            stream: _cart,
            builder: (context, items) => _content({for (final p in products) p.id: p}, items),
          ),
        ),
      );

  Widget _content(Map<String, Product> products, List<CartItem> items) {
    if (items.isEmpty) {
      return EmptyState(
        icon: Icons.shopping_cart_outlined,
        title: 'Your cart is empty',
        action: widget.onShop == null
            ? null
            : TextButton(onPressed: widget.onShop, child: const Text('Start shopping')),
      );
    }

    // Count how many of each product are in the cart, over all sizes.
    final wanted = <String, int>{};
    var subtotal = 0;
    var count = 0;
    for (final item in items) {
      wanted[item.productId] = (wanted[item.productId] ?? 0) + item.quantity;
      subtotal += (products[item.productId]?.price ?? 0) * item.quantity;
      count += item.quantity;
    }
    final problem = wanted.entries.any((e) => (products[e.key]?.stock ?? 0) < e.value);

    return Column(children: [
      Expanded(
        child: ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: items.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (context, i) {
            final item = items[i];
            return _line(item, products[item.productId], wanted[item.productId]!);
          },
        ),
      ),
      Container(
        padding: const EdgeInsets.all(16),
        color: C.light,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text('Subtotal ($count items)'),
            Text(egp(subtotal), style: Theme.of(context).textTheme.titleLarge),
          ]),
          Text(
            subtotal >= freeDeliveryFrom
                ? 'You get free delivery!'
                : 'Add ${egp(freeDeliveryFrom - subtotal)} more for free delivery',
            style: const TextStyle(color: C.grey, fontSize: 12),
          ),
          const SizedBox(height: 10),
          FilledButton(
            onPressed: problem
                ? null
                : () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CheckoutScreen())),
            child: Text(problem ? 'Fix the items marked above' : 'Checkout'),
          ),
        ]),
      ),
    ]);
  }

  Widget _line(CartItem item, Product? p, int wanted) {
    if (p == null) {
      return Card(
        child: ListTile(
          title: const Text('This product is no longer sold'),
          trailing: IconButton(
              icon: const Icon(Icons.delete_outline),
              onPressed: () => runSafely(context, () => removeFromCart(item))),
        ),
      );
    }
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          InkWell(
            onTap: () =>
                Navigator.push(context, MaterialPageRoute(builder: (_) => ProductDetailsScreen(p.id))),
            child: ClipRRect(
                borderRadius: BorderRadius.circular(10), child: ProductImage(p.image, width: 84, height: 84)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(p.name, style: const TextStyle(fontWeight: FontWeight.w700)),
              if (item.size.isNotEmpty) Text('Size ${item.size}', style: const TextStyle(color: C.grey)),
              Text(egp(p.price * item.quantity),
                  style: const TextStyle(color: C.red, fontWeight: FontWeight.w800)),
              if (wanted > p.stock)
                Text(p.stock == 0 ? 'Sold out: please remove' : 'Only ${p.stock} available',
                    style: const TextStyle(color: C.orange, fontWeight: FontWeight.w700)),
              Row(children: [
                IconButton(
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.remove_circle_outline),
                    onPressed: () => runSafely(context, () => setQuantity(item, item.quantity - 1))),
                Text('${item.quantity}'),
                IconButton(
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.add_circle_outline),
                    onPressed: wanted < p.stock
                        ? () => runSafely(context, () => setQuantity(item, item.quantity + 1))
                        : null),
                const Spacer(),
                IconButton(
                    visualDensity: VisualDensity.compact,
                    tooltip: 'Remove',
                    icon: const Icon(Icons.delete_outline, color: C.grey),
                    onPressed: () => runSafely(context, () => removeFromCart(item))),
              ]),
            ]),
          ),
        ]),
      ),
    );
  }
}
