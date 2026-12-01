import '../models/cart_item.dart';
import '../models/product.dart';

/// Service de gestion du panier en cours.
///
/// Le panier est une liste d'articles avec quantités et prix modifiables.
/// Il n'est pas persisté dans la base — c'est un état temporaire.
class CartService {
  final List<CartItem> _items;

  CartService([List<CartItem>? items]) : _items = items ?? [];

  /// Articles du panier.
  List<CartItem> get items => List.unmodifiable(_items);

  /// Montant total du panier.
  int get totalCents => _items.fold(0, (sum, item) => sum + item.lineTotalCents);

  double get total => totalCents / 100;

  /// Nombre d'articles différents.
  int get itemCount => _items.length;

  /// Crée une copie du service.
  CartService copyWith({List<CartItem>? items}) {
    return CartService(items ?? List.unmodifiable(_items));
  }

  /// Ajoute un produit au panier.
  ///
  /// Si le produit est déjà présent, incrémente la quantité.
  CartService addProduct(Product product) {
    final items = List<CartItem>.from(_items);
    final existingIndex = items.indexWhere(
      (item) => item.productReference == product.reference,
    );

    if (existingIndex >= 0) {
      items[existingIndex] = CartItem(
        productReference: items[existingIndex].productReference,
        productName: items[existingIndex].productName,
        barcode: items[existingIndex].barcode,
        quantity: items[existingIndex].quantity + 1,
        unitPriceCents: items[existingIndex].unitPriceCents,
      );
    } else {
      items.add(CartItem(
        productReference: product.reference,
        productName: product.name,
        barcode: _findFirstBarcode(product),
        quantity: 1,
        unitPriceCents: product.priceCents,
      ));
    }

    return CartService(items);
  }

  /// Ajoute un produit manuel (pas depuis le catalogue).
  CartService addManualProduct({
    required String reference,
    required String name,
    required String barcode,
    required int unitPriceCents,
  }) {
    final items = List<CartItem>.from(_items);
    items.add(CartItem(
      productReference: reference,
      productName: name,
      barcode: barcode,
      quantity: 1,
      unitPriceCents: unitPriceCents,
    ));
    return CartService(items);
  }

  /// Augmente la quantité d'un article.
  CartService incrementQuantity(int index) {
    if (index < 0 || index >= _items.length) return this;
    final items = List<CartItem>.from(_items);
    final item = items[index];
    items[index] = CartItem(
      productReference: item.productReference,
      productName: item.productName,
      barcode: item.barcode,
      quantity: item.quantity + 1,
      unitPriceCents: item.unitPriceCents,
    );
    return CartService(items);
  }

  /// Diminue la quantité d'un article (supprime si <= 0).
  CartService decrementQuantity(int index) {
    if (index < 0 || index >= _items.length) return this;
    final item = _items[index];
    if (item.quantity <= 1) {
      final items = List<CartItem>.from(_items)..removeAt(index);
      return CartService(items);
    }
    final items = List<CartItem>.from(_items);
    items[index] = CartItem(
      productReference: item.productReference,
      productName: item.productName,
      barcode: item.barcode,
      quantity: item.quantity - 1,
      unitPriceCents: item.unitPriceCents,
    );
    return CartService(items);
  }

  /// Modifie la quantité d'un article.
  CartService setQuantity(int index, int quantity) {
    if (index < 0 || index >= _items.length) return this;
    final items = List<CartItem>.from(_items);
    if (quantity <= 0) {
      items.removeAt(index);
      return CartService(items);
    }
    final item = items[index];
    items[index] = CartItem(
      productReference: item.productReference,
      productName: item.productName,
      barcode: item.barcode,
      quantity: quantity,
      unitPriceCents: item.unitPriceCents,
    );
    return CartService(items);
  }

  /// Supprime un article.
  CartService removeItem(int index) {
    if (index < 0 || index >= _items.length) return this;
    final items = List<CartItem>.from(_items)..removeAt(index);
    return CartService(items);
  }

  /// Modifie le prix unitaire d'un article.
  CartService setUnitPrice(int index, int priceCents) {
    if (index < 0 || index >= _items.length) return this;
    final items = List<CartItem>.from(_items);
    final item = items[index];
    items[index] = CartItem(
      productReference: item.productReference,
      productName: item.productName,
      barcode: item.barcode,
      quantity: item.quantity,
      unitPriceCents: priceCents,
    );
    return CartService(items);
  }

  /// Crée un nouveau panier avec les articles d'une transaction réactivée.
  /// Accepte à la fois les clés camelCase (modèle) et snake_case (DB).
  CartService restoreTransactionItems(List<Map<String, dynamic>> items) {
    final newItems = items.map((item) {
      return CartItem(
        productReference: item['productReference'] ?? item['product_reference'] as String,
        productName: item['productName'] ?? item['product_name'] as String,
        barcode: item['barcode'] as String,
        quantity: item['quantity'] as int,
        unitPriceCents: item['unitPriceCents'] ?? item['unit_price_cents'] as int,
      );
    }).toList();
    return CartService(newItems);
  }

  /// Vide le panier.
  CartService clear() => CartService([]);

  /// Articles du panier prêts à être convertis en TransactionItems.
  List<Map<String, dynamic>> getCartItemsForTransaction() {
    return _items.map((item) {
      return {
        'productReference': item.productReference,
        'productName': item.productName,
        'barcode': item.barcode,
        'quantity': item.quantity,
        'unitPriceCents': item.unitPriceCents,
        'lineTotalCents': item.lineTotalCents,
      };
    }).toList();
  }

  String _findFirstBarcode(Product product) {
    return '';
  }
}
