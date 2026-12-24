import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../models/product.dart';
import '../../services/store.dart';
import 'product_details_screen.dart';

/// The heart button, filled when the product is in the wishlist.
class HeartButton extends StatefulWidget {
  const HeartButton(this.productId, {super.key});
  final String productId;
  @override
  State<HeartButton> createState() => _HeartButtonState();
}

class _HeartButtonState extends State<HeartButton> {
  late final Stream<bool> _liked = isWishlisted(widget.productId);

  @override
  Widget build(BuildContext context) => StreamBuilder<bool>(
        stream: _liked,
        builder: (context, snapshot) {
          final liked = snapshot.data ?? false;
          return IconButton(
            visualDensity: VisualDensity.compact,
            tooltip: liked ? 'Remove from wishlist' : 'Add to wishlist',
            icon: Icon(liked ? Icons.favorite : Icons.favorite_border, color: C.red),
            onPressed: () => runSafely(context, () => toggleWishlist(widget.productId)),
          );
        },
      );
}

class ProductCard extends StatelessWidget {
  const ProductCard(this.product, {super.key});
  final Product product;

  @override
  Widget build(BuildContext context) => Card(
        child: InkWell(
          onTap: () => Navigator.push(
              context, MaterialPageRoute(builder: (_) => ProductDetailsScreen(product.id))),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Expanded(child: ProductImage(product.image)),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 4, 4),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(product.name,
                    maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
                Text(product.anime,
                    maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: C.grey, fontSize: 12)),
                Row(children: [
                  Expanded(
                    child: Text(product.stock > 0 ? egp(product.price) : 'Sold out',
                        style: const TextStyle(color: C.red, fontWeight: FontWeight.w800)),
                  ),
                  // The key makes each heart stay with its own product when the list is filtered.
                  HeartButton(product.id, key: ValueKey(product.id)),
                ]),
              ]),
            ),
          ]),
        ),
      );
}

/// Two products per row.
class ProductGrid extends StatelessWidget {
  const ProductGrid(this.products, {super.key, this.insideList = false});
  final List<Product> products;

  /// True when the grid sits inside another scrolling list.
  final bool insideList;

  @override
  Widget build(BuildContext context) => GridView.builder(
        shrinkWrap: insideList,
        physics: insideList ? const NeverScrollableScrollPhysics() : null,
        padding: insideList ? EdgeInsets.zero : const EdgeInsets.all(16),
        itemCount: products.length,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2, mainAxisExtent: 232, crossAxisSpacing: 12, mainAxisSpacing: 12),
        itemBuilder: (context, i) => ProductCard(products[i], key: ValueKey(products[i].id)),
      );
}
