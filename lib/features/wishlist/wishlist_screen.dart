import 'package:flutter/material.dart';
import '../../core/widgets.dart';
import '../../models/product.dart';
import '../../services/store.dart';
import '../products/product_card.dart';

class WishlistScreen extends StatefulWidget {
  const WishlistScreen({super.key, required this.onShop});
  final VoidCallback onShop;
  @override
  State<WishlistScreen> createState() => _WishlistScreenState();
}

class _WishlistScreenState extends State<WishlistScreen> {
  late final Stream<List<Product>> _products = productsStream();
  late final Stream<Set<String>> _liked = wishlistStream();

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Wishlist')),
        body: AsyncView<List<Product>>(
          stream: _products,
          builder: (context, products) => AsyncView<Set<String>>(
            stream: _liked,
            builder: (context, ids) {
              final liked = products.where((p) => ids.contains(p.id)).toList();
              if (liked.isEmpty) {
                return EmptyState(
                  icon: Icons.favorite_border,
                  title: 'Your wishlist is empty',
                  text: 'Tap the heart on any product to save it here.',
                  action: TextButton(onPressed: widget.onShop, child: const Text('Browse products')),
                );
              }
              return ProductGrid(liked);
            },
          ),
        ),
      );
}
