import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/models/product.dart';
import '../../domain/repositories/product_repository.dart';

/// Repository des produits.
final productRepositoryProvider = Provider<ProductRepository>((ref) {
  throw UnimplementedError('À injecter au niveau de l\'app');
});

/// Liste de tous les produits (chargée une fois).
final productsProvider = FutureProvider<List<Product>>((ref) async {
  final repo = ref.watch(productRepositoryProvider);
  return repo.getAllProducts();
});

/// Recherche de produits (déballonnée).
final searchProvider = FutureProvider.family<List<Product>, String>((ref, query) async {
  if (query.isEmpty) {
    return const [];
  }
  final repo = ref.watch(productRepositoryProvider);
  return repo.searchProducts(query);
});

/// Nombre de produits.
final productCountProvider = FutureProvider<int>((ref) async {
  final repo = ref.watch(productRepositoryProvider);
  return repo.countProducts();
});
