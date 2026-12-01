import 'dart:convert';

import 'package:sembast/sembast.dart';

import '../../domain/models/product.dart';
import '../../domain/models/barcode.dart';
import '../../domain/repositories/product_repository.dart';
import '../database/app_database.dart';

/// Implémentation Sembast du catalogue produits.
class ProductRepositoryImpl implements ProductRepository {
  final AppDatabase db = AppDatabase.instance;

  @override
  Future<List<Product>> getAllProducts() async {
    final records = await db.queryAll(db.productsStore);
    return records.map((r) => Product.fromMap(r)).toList();
  }

  @override
  Future<List<Product>> searchProducts(String query) async {
    final allProducts = await getAllProducts();
    final allBarcodes = await _getAllBarcodes();
    final q = query.toLowerCase();

    return allProducts.where((product) {
      if (product.reference.toLowerCase().contains(q)) return true;
      if (product.name.toLowerCase().contains(q)) return true;
      if (allBarcodes.where((b) => b.productId == product.id).any((b) => b.barcode.toLowerCase().contains(q))) return true;
      return false;
    }).toList();
  }

  @override
  Future<Product?> getProductById(int id) async {
    final record = await db.getById(db.productsStore, id);
    if (record == null) return null;
    return Product.fromMap(record);
  }

  @override
  Future<Product?> getProductByReference(String reference) async {
    final records = await db.query(db.productsStore, finder: Finder(
      filter: Filter.equals('reference', reference),
    ));
    if (records.isEmpty) return null;
    return Product.fromMap(records.first);
  }

  @override
  Future<Product?> getProductByBarcode(String barcode) async {
    final bcRecords = await db.queryAllWithStringKey(db.barcodesStore);
    for (final bc in bcRecords) {
      if (bc['barcode'] == barcode) {
        final productId = bc['product_id'] as int;
        final productRecord = await db.getById(db.productsStore, productId);
        if (productRecord != null) {
          return Product.fromMap(productRecord);
        }
        return null;
      }
    }
    return null;
  }

  @override
  Future<List<String>> importProducts(List<Product> products, List<Barcode> barcodes) async {
    final errors = <String>[];

    // Supprimer les anciens produits et barcodes
    await db.clearStore(db.productsStore);
    await db.clearStoreStringKey(db.barcodesStore);

    // Insérer les produits
    for (final product in products) {
      if (product.reference.isEmpty || product.name.isEmpty || product.priceCents <= 0) {
        errors.add('Ligne invalide : référence/nom/prix manquants');
        continue;
      }
      try {
        final record = {
          'reference': product.reference,
          'name': product.name,
          'price_cents': product.priceCents,
        };
        final productId = await db.add(db.productsStore, record);
        // Insérer les barcodes associés
        for (final barcode in barcodes.where((b) => b.productId == product.id)) {
          final bcRecord = {
            'product_id': productId,
            'barcode': barcode.barcode,
          };
          try {
            await db.addWithStringKey(db.barcodesStore, bcRecord);
          } catch (_) {
            // Duplication ignorée
          }
        }
      } catch (e) {
        errors.add('Erreur import produit ${product.reference}: $e');
      }
    }

    return errors;
  }

  @override
  Future<void> updateProductPrice(int productId, int newPriceCents) async {
    await db.update(db.productsStore, productId, {
      'price_cents': newPriceCents,
    });
  }

  @override
  Future<int> countProducts() async {
    return db.count(db.productsStore);
  }

  Future<List<Barcode>> _getAllBarcodes() async {
    final records = await db.queryAllWithStringKey(db.barcodesStore);
    return records.map((r) => Barcode.fromMap(r)).toList();
  }
}
