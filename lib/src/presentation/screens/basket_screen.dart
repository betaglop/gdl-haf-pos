import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:go_router/go_router.dart';

import '../providers/cart_provider.dart';
import '../providers/product_provider.dart';
import '../providers/day_provider.dart';
import '../providers/transaction_provider.dart';

/// Écran du panier : scan, recherche, liste, encaissement.
class BasketScreen extends ConsumerWidget {
  const BasketScreen({super.key, required this.dayId, required this.onCheckout});

  final int dayId;
  final VoidCallback onCheckout;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cart = ref.watch(cartProvider);
    final productsAsync = ref.watch(productsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Panier'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
          tooltip: 'Retour',
        ),
        actions: [
          Consumer(
            builder: (context, ref, _) {
              ref.watch(cartProvider); // Force rebuild on cart change
              return IconButton(
                icon: const Icon(Icons.camera_alt),
                onPressed: () => context.push('/day/$dayId/basket/scan'),
                tooltip: 'Scanner',
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Barre de recherche
          Padding(
            padding: const EdgeInsets.all(8),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Rechercher par réf., nom ou code-barres...',
                prefixIcon: const Icon(Icons.search),
                border: const OutlineInputBorder(),
                contentPadding: const EdgeInsets.symmetric(vertical: 0),
              ),
              textInputAction: TextInputAction.search,
              onSubmitted: (query) => _searchAndAdd(context, ref, query),
            ),
          ),
          // Liste des articles
          Expanded(
            child: cart.items.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.shopping_cart_outlined,
                            size: 64, color: Colors.grey.shade400),
                        const SizedBox(height: 16),
                        Text(
                          'Panier vide',
                          style: TextStyle(
                              color: Colors.grey.shade600, fontSize: 18),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    itemCount: cart.items.length,
                    itemBuilder: (context, index) {
                      final item = cart.items[index];
                      return ListTile(
                        title: Text(item.productName),
                        subtitle:
                            Text('Réf: ${item.productReference} • ${_formatMoney(item.unitPriceCents)} / u'),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                                icon: const Icon(Icons.remove),
                                onPressed: () =>
                                    ref.read(cartProvider.notifier).decrementQuantity(index),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                              decoration: BoxDecoration(
                                border: Border.all(color: Colors.grey),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text('${item.quantity}'),
                            ),
                            IconButton(
                              icon: const Icon(Icons.add),
                              onPressed: () =>
                                  ref.read(cartProvider.notifier).incrementQuantity(index),
                            ),
                            Text(
                              _formatMoney(item.lineTotalCents),
                              style: const TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                        onTap: () => _showItemOptions(context, index, ref),
                      );
                    },
                  ),
          ),
          // Total + bouton encaisser
          Container(
            color: Colors.grey.shade200,
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'TOTAL',
                      style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                    ),
                    Text(
                      _formatMoney(cart.totalCents),
                      style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: Colors.green,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: FilledButton(
                    onPressed: cart.items.isEmpty ? null : onCheckout,
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.green.shade600,
                    ),
                    child: const Text(
                      'ENCAISSER',
                      style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _searchAndAdd(BuildContext context, WidgetRef ref, String query) async {
    if (query.isEmpty) return;
    final results = await ref.read(searchProvider(query).future);
    if (results.isEmpty) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Produit introuvable')),
        );
      }
      return;
    }
    // Ajoute le premier résultat
    ref.read(cartProvider.notifier).addProduct(results.first);
    // Vide le champ
    if (context.mounted) {
      FocusScope.of(context).unfocus();
    }
  }

  void _showItemOptions(BuildContext context, int index, WidgetRef ref) {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.remove_circle),
              title: const Text('Retirer 1'),
              onTap: () {
                ref.read(cartProvider.notifier).decrementQuantity(index);
                Navigator.pop(ctx);
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete, color: Colors.red),
              title: const Text('Supprimer'),
              onTap: () {
                ref.read(cartProvider.notifier).removeItem(index);
                Navigator.pop(ctx);
              },
            ),
          ],
        ),
      ),
    );
  }



  String _formatMoney(int cents) {
    final euros = cents / 100;
    return '${euros.toStringAsFixed(2)} €';
  }
}
