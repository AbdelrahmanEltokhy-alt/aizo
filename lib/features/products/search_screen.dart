import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../models/product.dart';
import '../../services/store.dart';
import 'product_card.dart';

/// Search by text, filter by category, anime and price, then sort.
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key, this.category, this.anime});
  final String? category, anime;
  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  late final Stream<List<Product>> _products = productsStream();
  final _text = TextEditingController();
  late String? _category = widget.category;
  late String? _anime = widget.anime;
  String _sort = 'name';
  double _maxPrice = 0; // 0 means "no limit"

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  List<Product> _filter(List<Product> all) {
    final words = _text.text.toLowerCase().split(' ').where((w) => w.isNotEmpty);
    final result = all.where((p) {
      final searchable = '${p.name} ${p.anime} ${p.category} ${p.description}'.toLowerCase();
      return words.every(searchable.contains) &&
          (_category == null || p.category == _category) &&
          (_anime == null || p.anime == _anime) &&
          (_maxPrice == 0 || p.price <= _maxPrice);
    }).toList();
    if (_sort == 'low') result.sort((a, b) => a.price.compareTo(b.price));
    if (_sort == 'high') result.sort((a, b) => b.price.compareTo(a.price));
    return result;
  }

  void _clear() => setState(() {
        _text.clear();
        _category = null;
        _anime = null;
        _maxPrice = 0;
        _sort = 'name';
      });

  void _showFilters(List<Product> all) {
    final animes = all.map((p) => p.anime).toSet().toList()..sort();
    var top = 100.0;
    for (final p in all) {
      if (p.price > top) top = p.price.toDouble();
    }
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      // The sheet has its own state, so we update both the sheet and the screen.
      builder: (context) => StatefulBuilder(builder: (context, setSheet) {
        void change(VoidCallback update) {
          setState(update);
          setSheet(() {});
        }

        final limit = _maxPrice == 0 ? top : _maxPrice.clamp(0.0, top);
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Anime', style: Theme.of(context).textTheme.titleMedium),
              Wrap(spacing: 8, children: [
                for (final a in animes)
                  ChoiceChip(
                      label: Text(a), selected: _anime == a, onSelected: (on) => change(() => _anime = on ? a : null)),
              ]),
              const SizedBox(height: 12),
              Text('Sort by', style: Theme.of(context).textTheme.titleMedium),
              Wrap(spacing: 8, children: [
                for (final s in const [('name', 'Name'), ('low', 'Price: low first'), ('high', 'Price: high first')])
                  ChoiceChip(label: Text(s.$2), selected: _sort == s.$1, onSelected: (_) => change(() => _sort = s.$1)),
              ]),
              const SizedBox(height: 12),
              Text('Maximum price: ${egp(limit.round())}', style: Theme.of(context).textTheme.titleMedium),
              Slider(
                  value: limit,
                  max: top,
                  onChanged: (v) => change(() => _maxPrice = v >= top ? 0 : v.roundToDouble().clamp(1.0, top))),
              Row(children: [
                TextButton(onPressed: () => change(_clear), child: const Text('Clear all')),
                const Spacer(),
                TextButton(onPressed: () => Navigator.pop(context), child: const Text('Done')),
              ]),
            ]),
          ),
        );
      }),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(widget.category ?? widget.anime ?? 'Search')),
        body: AsyncView<List<Product>>(
          stream: _products,
          builder: (context, all) {
            final results = _filter(all);
            final filtered = _anime != null || _maxPrice != 0 || _sort != 'name';
            return Column(children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: Row(children: [
                  Expanded(
                    child: TextField(
                      controller: _text,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        hintText: 'Search',
                        prefixIcon: const Icon(Icons.search),
                        suffixIcon: _text.text.isEmpty
                            ? null
                            : IconButton(icon: const Icon(Icons.close), onPressed: () => setState(_text.clear)),
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Filters',
                    icon: Icon(Icons.tune, color: filtered ? C.red : C.black),
                    onPressed: () => _showFilters(all),
                  ),
                ]),
              ),
              SizedBox(
                height: 48,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: [
                    for (final c in categories)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                            label: Text(c),
                            selected: _category == c,
                            onSelected: (on) => setState(() => _category = on ? c : null)),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: results.isEmpty
                    ? EmptyState(
                        icon: Icons.search_off,
                        title: 'Nothing found',
                        action: TextButton(onPressed: _clear, child: const Text('Clear search and filters')),
                      )
                    : ProductGrid(results),
              ),
            ]);
          },
        ),
      );
}
