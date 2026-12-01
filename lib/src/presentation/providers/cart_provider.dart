import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/models/cart_item.dart';
import '../../domain/models/product.dart';
import '../../domain/services/cart_service.dart';

/// Panier global de l'application.
///
/// Le panier est persisté dans le provider Riverpod pour qu'il soit
/// partagé entre tous les écrans (scan, recherche, paiement).
class CartNotifier extends StateNotifier<CartService> {
  CartNotifier() : super(CartService());

  /// Jour associé au panier en cours (pour la navigation retour).
  int? _dayId;

  int? get dayId => _dayId;

  /// Initialise un nouveau panier pour un jour donné.
  void newBasket(int dayId) {
    _dayId = dayId;
    clear();
  }

  /// Ajoute un produit au panier.
  ///
  /// Si le produit est déjà présent, incrémente la quantité.
  void addProduct(Product product) {
    state = state.addProduct(product);
  }

  /// Ajoute un produit manuel (pas depuis le catalogue).
  void addManualProduct({
    required String reference,
    required String name,
    required String barcode,
    required int unitPriceCents,
  }) {
    state = state.addManualProduct(
      reference: reference,
      name: name,
      barcode: barcode,
      unitPriceCents: unitPriceCents,
    );
  }

  /// Augmente la quantité d'un article.
  void incrementQuantity(int index) {
    state = state.incrementQuantity(index);
  }

  /// Diminue la quantité d'un article (supprime si <= 0).
  bool decrementQuantity(int index) {
    final newCart = state.decrementQuantity(index);
    final removed = newCart.itemCount < state.itemCount;
    state = newCart;
    return removed;
  }

  /// Modifie la quantité d'un article.
  void setQuantity(int index, int quantity) {
    state = state.setQuantity(index, quantity);
  }

  /// Supprime un article.
  void removeItem(int index) {
    state = state.removeItem(index);
  }

  /// Modifie le prix unitaire d'un article.
  void setUnitPrice(int index, int priceCents) {
    state = state.setUnitPrice(index, priceCents);
  }

  /// Vide le panier.
  void clear() {
    state = state.clear();
  }

  /// Vide le panier en préservant le jour associé.
  void clearPreservingDay() {
    state = state.clear();
  }

  /// Articles du panier.
  List<CartItem> get items => state.items;

  /// Montant total du panier.
  int get totalCents => state.totalCents;

  /// Nombre d'articles différents.
  int get itemCount => state.itemCount;

  /// Restaure les articles d'une transaction annulée dans le panier.
  void restoreTransactionItems(List<Map<String, dynamic>> items) {
    state = state.restoreTransactionItems(items);
  }
}

final cartProvider =
    StateNotifierProvider<CartNotifier, CartService>((ref) {
  return CartNotifier();
});
