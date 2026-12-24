import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../models/product.dart';
import '../../services/store.dart';
import '../products/product_card.dart';
import '../products/search_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.onSearch});
  final VoidCallback onSearch;
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final Stream<List<Product>> _products = productsStream();

  static const _icons = [Icons.checkroom, Icons.face_3, Icons.hardware, Icons.dry_cleaning, Icons.auto_awesome];

  void _browse({String? category, String? anime}) => Navigator.push(
      context, MaterialPageRoute(builder: (_) => SearchScreen(category: category, anime: anime)));

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Logo(size: 22)),
        body: AsyncView<List<Product>>(
          stream: _products,
          builder: (context, products) {
            if (products.isEmpty) {
              return const EmptyState(
                icon: Icons.storefront_outlined,
                title: 'The store is being stocked',
                text: 'Admins: open Profile, then Admin panel, and load the starter catalogue.',
              );
            }
            final featured = products.where((p) => p.featured).toList();
            final animes = products.map((p) => p.anime).toSet().toList()..sort();
            return ListView(padding: const EdgeInsets.all(16), children: [
              TextField(
                readOnly: true,
                onTap: widget.onSearch,
                decoration: const InputDecoration(hintText: 'Search gear, wigs, anime...', prefixIcon: Icon(Icons.search)),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(color: C.black, borderRadius: BorderRadius.circular(20)),
                child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('GEAR UP', style: TextStyle(color: C.white, fontSize: 28, fontWeight: FontWeight.w900)),
                  Text('Become your favourite character', style: TextStyle(color: C.white)),
                  SizedBox(height: 8),
                  Text('Free delivery from EGP $freeDeliveryFrom',
                      style: TextStyle(color: C.orange, fontWeight: FontWeight.w700)),
                ]),
              ),
              _title('Categories'),
              SizedBox(
                height: 92,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: categories.length,
                  itemBuilder: (context, i) => SizedBox(
                    width: 88,
                    child: InkWell(
                      onTap: () => _browse(category: categories[i]),
                      child: Column(children: [
                        CircleAvatar(radius: 26, backgroundColor: C.light, child: Icon(_icons[i], color: C.red)),
                        const SizedBox(height: 4),
                        Text(categories[i],
                            maxLines: 2,
                            textAlign: TextAlign.center,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 11)),
                      ]),
                    ),
                  ),
                ),
              ),
              _title('Shop by anime'),
              Wrap(spacing: 8, children: [
                for (final anime in animes) ActionChip(label: Text(anime), onPressed: () => _browse(anime: anime)),
              ]),
              if (featured.isNotEmpty) ...[
                _title('Featured'),
                SizedBox(
                  height: 232,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: featured.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 12),
                    itemBuilder: (context, i) => SizedBox(width: 190, child: ProductCard(featured[i])),
                  ),
                ),
              ],
              _title('All products'),
              ProductGrid(products, insideList: true),
            ]);
          },
        ),
      );

  Widget _title(String text) => Padding(
        padding: const EdgeInsets.only(top: 20, bottom: 10),
        child: Text(text, style: Theme.of(context).textTheme.titleMedium),
      );
}
