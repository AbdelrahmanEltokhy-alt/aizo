import 'package:flutter/material.dart';
import '../../models/product.dart';
import '../../services/store.dart';
import '../cart/cart_screen.dart';
import '../products/search_screen.dart';
import '../profile/profile_screen.dart';
import '../wishlist/wishlist_screen.dart';
import 'home_screen.dart';

/// The bottom navigation bar that holds the five main tabs.
class MainShell extends StatefulWidget {
  const MainShell({super.key});
  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _tab = 0;
  late final Stream<List<CartItem>> _cart = cartStream();

  void _open(int tab) => setState(() => _tab = tab);

  @override
  Widget build(BuildContext context) => Scaffold(
        // IndexedStack keeps each tab as you left it.
        body: IndexedStack(index: _tab, children: [
          HomeScreen(onSearch: () => _open(1)),
          const SearchScreen(),
          WishlistScreen(onShop: () => _open(0)),
          CartScreen(onShop: () => _open(0)),
          const ProfileScreen(),
        ]),
        bottomNavigationBar: StreamBuilder<List<CartItem>>(
          stream: _cart,
          builder: (context, snapshot) {
            final count = (snapshot.data ?? []).fold<int>(0, (total, item) => total + item.quantity);
            final cartIcon = Badge(
              isLabelVisible: count > 0,
              label: Text('$count'),
              child: const Icon(Icons.shopping_cart_outlined),
            );
            return NavigationBar(
              selectedIndex: _tab,
              onDestinationSelected: _open,
              destinations: [
                const NavigationDestination(icon: Icon(Icons.home_outlined), label: 'Home'),
                const NavigationDestination(icon: Icon(Icons.search), label: 'Search'),
                const NavigationDestination(icon: Icon(Icons.favorite_border), label: 'Wishlist'),
                NavigationDestination(icon: cartIcon, label: 'Cart'),
                const NavigationDestination(icon: Icon(Icons.person_outline), label: 'Profile'),
              ],
            );
          },
        ),
      );
}
