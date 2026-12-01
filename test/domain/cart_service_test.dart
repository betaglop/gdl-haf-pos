import 'package:flutter_test/flutter_test.dart';
import 'package:gdl_haf/src/domain/services/cart_service.dart';
import 'package:gdl_haf/src/domain/models/cart_item.dart';

void main() {
  group('CartService', () {
    late CartService cart;

    setUp(() {
      cart = CartService();
    });

    test('panier vide au départ', () {
      expect(cart.items, isEmpty);
      expect(cart.totalCents, 0);
      expect(cart.itemCount, 0);
    });

    test('ajoute un article', () {
      final item = CartItem(
        productReference: 'REF001',
        productName: 'Produit A',
        barcode: '123456789',
        quantity: 1,
        unitPriceCents: 1500,
      );
      cart.items.add(item);
      expect(cart.itemCount, 1);
      expect(cart.totalCents, 1500);
    });

    test('incrémente la quantité', () {
      final item = CartItem(
        productReference: 'REF001',
        productName: 'Produit A',
        barcode: '123456789',
        quantity: 2,
        unitPriceCents: 1500,
      );
      cart.items.add(item);
      cart.incrementQuantity(0);
      expect(cart.items[0].quantity, 3);
      expect(cart.totalCents, 4500);
    });

    test('décrémente la quantité, supprime si <= 0', () {
      final item = CartItem(
        productReference: 'REF001',
        productName: 'Produit A',
        barcode: '123456789',
        quantity: 1,
        unitPriceCents: 1500,
      );
      cart.items.add(item);
      cart.decrementQuantity(0);
      expect(cart.items, isEmpty);
      expect(cart.totalCents, 0);
    });

    test('modifie le prix unitaire', () {
      final item = CartItem(
        productReference: 'REF001',
        productName: 'Produit A',
        barcode: '123456789',
        quantity: 2,
        unitPriceCents: 1500,
      );
      cart.items.add(item);
      cart.setUnitPrice(0, 2000);
      expect(cart.items[0].unitPriceCents, 2000);
      expect(cart.totalCents, 4000);
    });

    test('supprime un article', () {
      cart.items.addAll([
        CartItem(productReference: 'A', productName: 'A', barcode: '', quantity: 1, unitPriceCents: 100),
        CartItem(productReference: 'B', productName: 'B', barcode: '', quantity: 1, unitPriceCents: 200),
      ]);
      cart.removeItem(0);
      expect(cart.items.length, 1);
      expect(cart.items[0].productReference, 'B');
    });

    test('vide le panier', () {
      cart.items.addAll([
        CartItem(productReference: 'A', productName: 'A', barcode: '', quantity: 1, unitPriceCents: 100),
      ]);
      cart.clear();
      expect(cart.items, isEmpty);
      expect(cart.totalCents, 0);
    });

    test('calcul total multi-articles', () {
      cart.items.addAll([
        CartItem(productReference: 'A', productName: 'A', barcode: '', quantity: 3, unitPriceCents: 500),
        CartItem(productReference: 'B', productName: 'B', barcode: '', quantity: 1, unitPriceCents: 2000),
      ]);
      expect(cart.totalCents, 3500);
      expect(cart.total, 35.0);
    });
  });
}
