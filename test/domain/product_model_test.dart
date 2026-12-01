import 'package:flutter_test/flutter_test.dart';
import 'package:gdl_haf/src/domain/models/product.dart';
import 'package:gdl_haf/src/domain/models/barcode.dart';

void main() {
  group('Product', () {
    test('conversion cents → euros', () {
      final p = Product(
        reference: 'REF001',
        name: 'Produit A',
        priceCents: 1250,
      );
      expect(p.price, 12.50);
    });

    test('toMap / fromMap', () {
      final original = Product(
        id: 10,
        reference: 'REF001',
        name: 'Produit A',
        priceCents: 999,
      );
      final map = original.toMap();
      final restored = Product.fromMap(map);

      expect(restored.id, original.id);
      expect(restored.reference, original.reference);
      expect(restored.name, original.name);
      expect(restored.priceCents, original.priceCents);
      expect(restored.price, 9.99);
    });

    test('copyWith', () {
      final p = Product(reference: 'A', name: 'A', priceCents: 100);
      final updated = p.copyWith(priceCents: 200);
      expect(updated.priceCents, 200);
      expect(updated.reference, 'A');
    });
  });

  group('Barcode', () {
    test('toMap / fromMap', () {
      final original = Barcode(
        id: 1,
        productId: 10,
        barcode: '3345678901234',
      );
      final map = original.toMap();
      final restored = Barcode.fromMap(map);

      expect(restored.id, original.id);
      expect(restored.productId, original.productId);
      expect(restored.barcode, original.barcode);
    });
  });
}
