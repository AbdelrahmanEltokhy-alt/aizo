const categories = [
  'Costumes',
  'Wigs',
  'Props and Weapons',
  'Apparel',
  'Accessories and Figures',
];

const clothingSizes = ['S', 'M', 'L', 'XL'];

/// One product document from the "products" collection.
class Product {
  const Product({
    required this.id,
    required this.name,
    required this.anime,
    required this.category,
    required this.price,
    required this.stock,
    required this.description,
    this.images = const [],
    this.sizes = const [],
    this.featured = false,
  });

  final String id, name, anime, category, description;
  final int price, stock;

  /// Asset paths (assets/images/...) or internet links (https://...).
  final List<String> images;

  /// Empty when the product has no sizes (wigs, props, figures).
  final List<String> sizes;
  final bool featured;

  String get image => images.isEmpty ? '' : images.first;

  factory Product.fromMap(String id, Map<String, dynamic> map) => Product(
        id: id,
        name: map['name'] ?? '',
        anime: map['anime'] ?? '',
        category: map['category'] ?? '',
        price: (map['price'] as num?)?.toInt() ?? 0,
        stock: (map['stock'] as num?)?.toInt() ?? 0,
        description: map['description'] ?? '',
        images: List<String>.from(map['images'] ?? const []),
        sizes: List<String>.from(map['sizes'] ?? const []),
        featured: map['featured'] ?? false,
      );

  Map<String, dynamic> toMap() => {
        'name': name,
        'anime': anime,
        'category': category,
        'price': price,
        'stock': stock,
        'description': description,
        'images': images,
        'sizes': sizes,
        'featured': featured,
      };
}

/// One line of the cart: users/{uid}/cart/{id}.
class CartItem {
  const CartItem({required this.id, required this.productId, required this.size, required this.quantity});

  final String id, productId, size;
  final int quantity;

  factory CartItem.fromMap(String id, Map<String, dynamic> map) => CartItem(
        id: id,
        productId: map['productId'] ?? '',
        size: map['size'] ?? '',
        quantity: (map['quantity'] as num?)?.toInt() ?? 1,
      );
}
