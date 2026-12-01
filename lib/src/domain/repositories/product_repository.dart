import '../models/product.dart';
import '../models/barcode.dart';

/// Interface pour la gestion du catalogue produits.
abstract class ProductRepository {
  /// Tous les produits.
  Future<List<Product>> getAllProducts();

  /// Recherche produits par référence, nom ou code-barres.
  Future<List<Product>> searchProducts(String query);

  /// Produit par son id.
  Future<Product?> getProductById(int id);

  /// Produit par référence.
  Future<Product?> getProductByReference(String reference);

  /// Produit par code-barres.
  Future<Product?> getProductByBarcode(String barcode);

  /// Importe un catalogue (remplace les anciens produits).
  /// Retourne les erreurs (lignes non importées).
  Future<List<String>> importProducts(
    List<Product> products,
    List<Barcode> barcodes,
  );

  /// Met à jour le prix d'un produit existant.
  Future<void> updateProductPrice(int productId, int newPriceCents);

  /// Nombre de produits dans le catalogue.
  Future<int> countProducts();
}
