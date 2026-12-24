import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../core/firebase.dart';
import '../data/seed_products.dart';
import '../models/product.dart';

/// Every Firestore read and write of the shop lives in this file.

String get _uid => auth.currentUser!.uid;
CollectionReference<Map<String, dynamic>> get _products => db.collection('products');
CollectionReference<Map<String, dynamic>> get _orders => db.collection('orders');
DocumentReference<Map<String, dynamic>> get userDoc => db.collection('users').doc(_uid);
CollectionReference<Map<String, dynamic>> get _cart => userDoc.collection('cart');
CollectionReference<Map<String, dynamic>> get _wishlist => userDoc.collection('wishlist');

/// An error with a message that can be shown to the customer.
class StoreException implements Exception {
  StoreException(this.message);
  final String message;
  @override
  String toString() => message;
}

// ------------------------------------------------------------- Products

Stream<List<Product>> productsStream() => _products.snapshots().map((snapshot) {
      final list = snapshot.docs.map((d) => Product.fromMap(d.id, d.data())).toList();
      list.sort((a, b) => a.name.compareTo(b.name));
      return list;
    });

/// Saves a new product (empty id) or updates an existing one.
Future<void> saveProduct(Product p) =>
    p.id.isEmpty ? _products.add(p.toMap()) : _products.doc(p.id).set(p.toMap());

Future<void> deleteProduct(String id) => _products.doc(id).delete();

/// Uploads the starter products that are not in Firestore yet.
Future<int> seedCatalogue() async {
  final existing = (await _products.get()).docs.map((d) => d.id).toSet();
  final batch = db.batch();
  var added = 0;
  for (final p in seedProducts) {
    if (existing.contains(p.id)) continue;
    batch.set(_products.doc(p.id), p.toMap());
    added++;
  }
  await batch.commit();
  return added;
}

// ------------------------------------------------------------- Wishlist

Stream<Set<String>> wishlistStream() => _wishlist.snapshots().map((s) => s.docs.map((d) => d.id).toSet());

Stream<bool> isWishlisted(String productId) => _wishlist.doc(productId).snapshots().map((d) => d.exists);

Future<void> toggleWishlist(String productId) async {
  final doc = _wishlist.doc(productId);
  if ((await doc.get()).exists) {
    await doc.delete();
  } else {
    await doc.set({'addedAt': FieldValue.serverTimestamp()});
  }
}

// ----------------------------------------------------------------- Cart

Stream<List<CartItem>> cartStream() => _cart.snapshots().map((s) {
      final list = s.docs.map((d) => CartItem.fromMap(d.id, d.data())).toList();
      list.sort((a, b) => a.id.compareTo(b.id));
      return list;
    });

/// Adds to the cart without ever going above the stock.
Future<void> addToCart(Product p, {String size = '', int quantity = 1}) async {
  if (p.stock <= 0) throw StoreException('This item is out of stock');
  // All sizes of a product share the same stock.
  final lines = await _cart.where('productId', isEqualTo: p.id).get();
  var inCart = 0;
  var sameSize = 0;
  final id = size.isEmpty ? p.id : '${p.id}_$size';
  for (final d in lines.docs) {
    final item = CartItem.fromMap(d.id, d.data());
    inCart += item.quantity;
    if (item.id == id) sameSize = item.quantity;
  }
  if (inCart >= p.stock) throw StoreException('You already have all ${p.stock} available in your cart');
  final added = min(quantity, p.stock - inCart);
  await _cart.doc(id).set({'productId': p.id, 'size': size, 'quantity': sameSize + added});
}

Future<void> setQuantity(CartItem item, int quantity) =>
    quantity <= 0 ? removeFromCart(item) : _cart.doc(item.id).update({'quantity': quantity});

Future<void> removeFromCart(CartItem item) => _cart.doc(item.id).delete();

// ---------------------------------------------------------------- Orders

const freeDeliveryFrom = 3000;

int deliveryFeeFor(String city, int subtotal) {
  if (subtotal >= freeDeliveryFrom) return 0;
  return city == 'Cairo' || city == 'Giza' ? 60 : 90;
}

/// Creates the order, lowers the stock and empties the cart, all or nothing.
Future<String> placeOrder({
  required List<CartItem> items,
  required int expectedSubtotal,
  required String name,
  required String phone,
  required String city,
  required String address,
  required String paymentMethod,
  String cardLast4 = '',
}) async {
  if (items.isEmpty) throw StoreException('Your cart is empty');
  final uid = _uid;
  final order = _orders.doc();

  // Total quantity per product (the same product can be there in two sizes).
  final wanted = <String, int>{};
  for (final item in items) {
    wanted[item.productId] = (wanted[item.productId] ?? 0) + item.quantity;
  }

  await db.runTransaction((tx) async {
    // A transaction must do all its reads before its first write.
    final products = <String, Product>{};
    for (final id in wanted.keys) {
      final snapshot = await tx.get(_products.doc(id));
      if (!snapshot.exists) throw StoreException('An item in your cart is no longer sold');
      final product = Product.fromMap(id, snapshot.data()!);
      if (product.stock < wanted[id]!) {
        throw StoreException('Only ${product.stock} left of ${product.name}');
      }
      products[id] = product;
    }

    var subtotal = 0;
    final lines = <Map<String, dynamic>>[];
    for (final item in items) {
      final p = products[item.productId]!;
      subtotal += p.price * item.quantity;
      lines.add({
        'productId': p.id,
        'name': p.name,
        'price': p.price,
        'quantity': item.quantity,
        'size': item.size,
        'image': p.image,
      });
    }
    if (subtotal != expectedSubtotal) {
      throw StoreException('Prices changed. Go back to your cart and check the total');
    }
    final fee = deliveryFeeFor(city, subtotal);

    tx.set(order, {
      'userId': uid,
      'items': lines,
      'subtotal': subtotal,
      'deliveryFee': fee,
      'total': subtotal + fee,
      'name': name,
      'phone': phone,
      'city': city,
      'address': address,
      'paymentMethod': paymentMethod,
      'cardLast4': cardLast4,
      'status': 'Placed',
      'createdAt': FieldValue.serverTimestamp(),
    });
    for (final entry in wanted.entries) {
      tx.update(_products.doc(entry.key), {'stock': products[entry.key]!.stock - entry.value});
    }
    for (final item in items) {
      tx.delete(_cart.doc(item.id));
    }
  });
  return order.id;
}

List<Map<String, dynamic>> _newestFirst(QuerySnapshot<Map<String, dynamic>> snapshot) {
  final list = snapshot.docs.map((d) => <String, dynamic>{...d.data(), 'id': d.id}).toList();
  // A brand new order has no server time for a moment, so treat it as "now".
  DateTime time(Map<String, dynamic> o) => (o['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now();
  list.sort((a, b) => time(b).compareTo(time(a)));
  return list;
}

Stream<List<Map<String, dynamic>>> myOrdersStream() =>
    _orders.where('userId', isEqualTo: _uid).snapshots().map(_newestFirst);

/// Admin only (the security rules enforce it).
Stream<List<Map<String, dynamic>>> allOrdersStream() => _orders.snapshots().map(_newestFirst);

Future<void> setOrderStatus(String orderId, String status) => _orders.doc(orderId).update({'status': status});
