import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../providers/day_provider.dart';
import '../providers/transaction_provider.dart';
import '../providers/payment_provider.dart';
import '../providers/cart_provider.dart';
import '../../domain/models/payment.dart';
import '../../domain/models/transaction.dart';
import '../../domain/services/export_service.dart';
import '../../domain/models/transaction_item.dart';

/// Écran de la journée en cours / passée.
class DayScreen extends ConsumerWidget {
  const DayScreen({
    super.key,
    required this.dayId,
    required this.onNewBasket,
    required this.onCloseDay,
  });

  final int dayId;
  final VoidCallback onNewBasket;
  final VoidCallback onCloseDay;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dayAsync = ref.watch(openDayProvider(dayId));
    final transactionsAsync = ref.watch(transactionsProvider(dayId));
    final paymentsMapAsync = ref.watch(paymentsMapProvider(dayId));
    final openDay = ref.watch(openDayAsync);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Journée'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('/home'),
          tooltip: 'Retour',
        ),
        actions: [
          FilledButton(
            onPressed: () async {
              try {
                final currentDay = dayAsync.value;
                if (currentDay != null && currentDay.isOpen) {
                  // Export + clôture d'une journée ouverte
                  final txRepo = ref.read(transactionRepositoryProvider);
                  final payRepo = ref.read(paymentRepositoryProvider);
                  final txs = await txRepo.getTransactionsByDayId(dayId);

                  final transactions = txs.map((t) => {
                    'reference': t.reference,
                    'date': '${t.date.day.toString().padLeft(2, '0')}/${t.date.month.toString().padLeft(2, '0')}/${t.date.year}',
                    'time': '${t.date.hour.toString().padLeft(2, '0')}:${t.date.minute.toString().padLeft(2, '0')}',
                    'total_cents': t.totalCents,
                    'status': t.status.name,
                  }).toList();

                  final payments = <int, List<Map<String, dynamic>>>{};
                  final items = <int, List<Map<String, dynamic>>>{};

                  for (final t in txs) {
                    final txId = t.id;
                    if (txId == null) continue;

                    // Paiements
                    final paymentList = await payRepo.getPaymentsByTransactionId(txId);
                    if (paymentList.isNotEmpty) {
                      payments[txId] = paymentList.map((p) => {
                        'reference': t.reference,
                        'date': '${t.date.day.toString().padLeft(2, '0')}/${t.date.month.toString().padLeft(2, '0')}/${t.date.year}',
                        'time': '${t.date.hour.toString().padLeft(2, '0')}:${t.date.minute.toString().padLeft(2, '0')}',
                        'method': p.paymentMethod,
                        'amount_cents': p.amountCents,
                      }).toList();
                    }

                    // Items
                    final itemList = await txRepo.getItemsByTransactionId(txId);
                    if (itemList.isNotEmpty) {
                      items[txId] = itemList.map((i) => {
                        'reference': t.reference,
                        'barcode': i.barcode,
                        'product_reference': i.productReference,
                        'product_name': i.productName,
                        'quantity': i.quantity,
                        'unit_price_cents': i.unitPriceCents,
                        'line_total_cents': i.lineTotalCents,
                      }).toList();
                    }
                  }

                  final dayName = '${currentDay!.openDate.day.toString().padLeft(2, '0')}/${currentDay.openDate.month.toString().padLeft(2, '0')}/${currentDay.openDate.year}';
                  final exportService = ExportService();
                  final exportPath = await exportService.exportODS(
                    dayName: dayName,
                    transactions: transactions,
                    payments: payments,
                    items: items,
                  );

                  if (exportPath == 'CANCELLED') {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Export annulé. Journée non clôturée.'),
                        ),
                      );
                    }
                    return;
                  }

                  // Clôture
                  final id = openDay.value?.id;
                  if (id != null) {
                    await ref.read(openDayAsync.notifier).close(id);
                  }

                  // Rester sur la même journée
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Export de $txs transactions effectué et journée clôturée')),
                    );
                    context.go('/day/$dayId');
                  }
                } else {
                  // Export d'une journée déjà clôturée
                  final txRepo = ref.read(transactionRepositoryProvider);
                  final payRepo = ref.read(paymentRepositoryProvider);
                  final txs = await txRepo.getTransactionsByDayId(dayId);

                  final transactions = txs.map((t) => {
                    'reference': t.reference,
                    'date': '${t.date.day.toString().padLeft(2, '0')}/${t.date.month.toString().padLeft(2, '0')}/${t.date.year}',
                    'time': '${t.date.hour.toString().padLeft(2, '0')}:${t.date.minute.toString().padLeft(2, '0')}',
                    'total_cents': t.totalCents,
                    'status': t.status.name,
                  }).toList();

                  final payments = <int, List<Map<String, dynamic>>>{};
                  final items = <int, List<Map<String, dynamic>>>{};

                  for (final t in txs) {
                    final txId = t.id;
                    if (txId == null) continue;

                    final paymentList = await payRepo.getPaymentsByTransactionId(txId);
                    if (paymentList.isNotEmpty) {
                      payments[txId] = paymentList.map((p) => {
                        'reference': t.reference,
                        'date': '${t.date.day.toString().padLeft(2, '0')}/${t.date.month.toString().padLeft(2, '0')}/${t.date.year}',
                        'time': '${t.date.hour.toString().padLeft(2, '0')}:${t.date.minute.toString().padLeft(2, '0')}',
                        'method': p.paymentMethod,
                        'amount_cents': p.amountCents,
                      }).toList();
                    }

                    final itemList = await txRepo.getItemsByTransactionId(txId);
                    if (itemList.isNotEmpty) {
                      items[txId] = itemList.map((i) => {
                        'reference': t.reference,
                        'barcode': i.barcode,
                        'product_reference': i.productReference,
                        'product_name': i.productName,
                        'quantity': i.quantity,
                        'unit_price_cents': i.unitPriceCents,
                        'line_total_cents': i.lineTotalCents,
                      }).toList();
                    }
                  }

                  final dayName = '${currentDay?.openDate.day.toString().padLeft(2, '0')}/${currentDay?.openDate.month.toString().padLeft(2, '0')}/${currentDay?.openDate.year}';
                  final exportService = ExportService();
                  final exportPath = await exportService.exportODS(
                    dayName: dayName,
                    transactions: transactions,
                    payments: payments,
                    items: items,
                  );

                  if (exportPath == 'CANCELLED') {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Export annulé. Journée non clôturée.'),
                        ),
                      );
                    }
                    return;
                  }

                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Export de $dayName effectué (${transactions.length} transactions)')),
                    );
                  }
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Erreur export: $e')),
                  );
                }
              }
            },
            child: const Text('Exporter'),
          ),
        ],
      ),
      body: SafeArea(
        child: dayAsync.when(
          data: (day) {
            if (day == null) {
              return const Center(child: Text('Journée introuvable'));
            }
            final isOpen = day.isOpen;
            return SingleChildScrollView(
              child: Column(
                children: [
                  // Bouton nouveau panier (TOUJOURS au-dessus des transactions et du CA)
                  if (isOpen)
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: SizedBox(
                        width: double.infinity,
                        height: 60,
                        child: FilledButton.icon(
                          onPressed: onNewBasket,
                          icon: const Icon(Icons.add_shopping_cart, size: 28),
                          label: const Text(
                            'NOUVEAU PANIER',
                            style: TextStyle(fontSize: 20),
                          ),
                          style: FilledButton.styleFrom(
                            backgroundColor: Colors.green.shade600,
                          ),
                        ),
                      ),
                    ),
                  // Info journée
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildInfoRow('Date', _formatDate(day.openDate)),
                            if (!isOpen && day.closeDate != null)
                              _buildInfoRow('Clôture', _formatDate(day.closeDate!)),
                          ],
                        ),
                      ),
                    ),
                  ),
                  // Stats
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          transactionsAsync.when(
                            data: (transactions) {
                              final totalRevenue =
                                  transactions.fold(0, (sum, t) => sum + t.totalCents);
                              return _buildStatRow('Transactions', '${transactions.length}');
                            },
                            loading: () => const CircularProgressIndicator(),
                            error: (_, __) => const Text('Erreur de chargement'),
                          ),
                          transactionsAsync.when(
                            data: (transactions) {
                              final totalRevenue =
                                  transactions.fold(0, (sum, t) => sum + t.totalCents);
                              return _buildStatRow(
                                'Chiffre d\'affaires',
                                _formatMoney(totalRevenue),
                                highlight: true,
                              );
                            },
                            loading: () => const CircularProgressIndicator(),
                            error: (_, __) => const Text('Erreur de chargement'),
                          ),
                          if (isOpen) ...[
                            const Divider(),
                            const Text(
                              'Répartition des encaissements',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 8),
                            paymentsMapAsync.when(
                              data: (map) {
                                if (map.isEmpty) {
                                  return const Text('Aucun encaissement');
                                }
                                return Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: map.entries.map(
                                    (e) => Padding(
                                      padding: const EdgeInsets.symmetric(vertical: 2),
                                      child: Text('${e.key}: ${_formatMoney(e.value)}'),
                                    ),
                                  ).toList(),
                                );
                              },
                              loading: () => const CircularProgressIndicator(),
                              error: (_, __) => const Text('Erreur de chargement'),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  // Transactions récentes
                  transactionsAsync.when(
                    data: (transactions) {
                      if (transactions.isEmpty) return const SizedBox.shrink();
                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Transactions',
                              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 8),
                            ...transactions.map((t) => _buildTransactionTile(context, ref, t)),
                          ],
                        ),
                      );
                    },
                    loading: () => const Center(child: CircularProgressIndicator()),
                    error: (_, __) => const Center(child: Text('Erreur de chargement')),
                  ),
                ],
              ),
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, __) => const Center(child: Text('Erreur de chargement')),
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    final d = date.day.toString().padLeft(2, '0');
    final m = date.month.toString().padLeft(2, '0');
    final y = date.year;
    return '$d/$m/$y';
  }

  String _formatMoney(int cents) {
    final euros = cents / 100;
    return '${euros.toStringAsFixed(2)} €';
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
          Text(value),
        ],
      ),
    );
  }

  Widget _buildStatRow(String label, String value, {bool highlight = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label),
          Text(
            value,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: highlight ? Colors.green.shade700 : null,
              fontSize: highlight ? 18 : null,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTransactionTile(BuildContext context, WidgetRef ref, Transaction t) {
    return ListTile(
      leading: CircleAvatar(
        child: Text(t.reference),
      ),
      title: Text(_formatMoney(t.totalCents)),
      subtitle: Text(t.status.name),
      trailing: PopupMenuButton<String>(
        onSelected: (action) => _handleTransactionAction(context, ref, action, t),
        itemBuilder: (ctx) => [
          const PopupMenuItem(value: 'view', child: Text('Voir détails')),
          if (t.status != TransactionStatus.cancelled)
            const PopupMenuItem(value: 'cancel', child: Text('Modifier')),
          const PopupMenuItem(value: 'delete', child: Text('Supprimer', style: TextStyle(color: Colors.red))),
        ],
      ),
    );
  }

  Future<void> _handleTransactionAction(
    BuildContext context,
    WidgetRef ref,
    String action,
    Transaction t,
  ) async {
    // FIX: Vérifier t.id != null AVANT de l'utiliser
    if (t.id == null) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Transaction sans ID')),
        );
      }
      return;
    }

    if (action == 'view') {
      // Voir les détails de la transaction
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (ctx) => TransactionDetailsScreen(transaction: t),
        ),
      );
    } else if (action == 'cancel') {
      // Annuler la transaction et restaurer les articles dans le panier
      try {
        final repo = ref.read(transactionRepositoryProvider);
        final items = await repo.getItemsByTransactionId(t.id!);
        await repo.cancelTransaction(t.id!);
        if (items.isNotEmpty && context.mounted) {
          final cart = ref.read(cartProvider.notifier);
          cart.clearPreservingDay();
          cart.restoreTransactionItems(items.map((i) => i.toMap()).toList());
          context.go('/day/$dayId/basket');
        } else if (context.mounted) {
          ref.invalidate(transactionsProvider(dayId));
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Transaction annulée')),
          );
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Erreur: $e')),
          );
        }
      }
    } else if (action == 'delete') {
      // Supprimer la transaction
      try {
        final repo = ref.read(transactionRepositoryProvider);
        await repo.deleteTransaction(t.id!);
        ref.invalidate(transactionsProvider(dayId));
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Transaction supprimée')),
          );
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Erreur: $e')),
          );
        }
      }
    }
  }
}

/// Écran de détails d'une transaction.
class TransactionDetailsScreen extends ConsumerWidget {
  const TransactionDetailsScreen({super.key, required this.transaction});

  final Transaction transaction;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final itemsAsync = ref.watch(transactionItemsProvider(transaction.id!));
    final paymentsAsync = ref.watch(paymentsByTransactionProvider(transaction.id!));

    return Scaffold(
      appBar: AppBar(
        title: Text('Transaction ${transaction.reference}'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildInfoRow('Référence', transaction.reference),
              _buildInfoRow('Date', _formatDate(transaction.date)),
              _buildInfoRow('Total', _formatMoney(transaction.totalCents)),
              _buildInfoRow('Statut', transaction.status.name),
              const SizedBox(height: 16),
              const Text(
                'Articles',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              itemsAsync.when(
                data: (items) {
                  if (items.isEmpty) return const Text('Aucun article');
                  return Column(
                    children: items.map((item) => _buildItemRow(item)).toList(),
                  );
                },
                loading: () => const CircularProgressIndicator(),
                error: (_, __) => const Text('Erreur de chargement'),
              ),
              const SizedBox(height: 16),
              const Text(
                'Paiements',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              paymentsAsync.when(
                data: (payments) {
                  if (payments.isEmpty) return const Text('Aucun paiement');
                  return Column(
                    children: payments.map((p) => _buildPaymentRow(p)).toList(),
                  );
                },
                loading: () => const CircularProgressIndicator(),
                error: (_, __) => const Text('Erreur de chargement'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
          Text(value),
        ],
      ),
    );
  }

  Widget _buildItemRow(TransactionItem item) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text('${item.productName} x${item.quantity}'),
          ),
          Text(_formatMoney(item.lineTotalCents)),
        ],
      ),
    );
  }

  Widget _buildPaymentRow(Payment payment) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(payment.paymentMethod),
          Text(_formatMoney(payment.amountCents)),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    final d = date.day.toString().padLeft(2, '0');
    final m = date.month.toString().padLeft(2, '0');
    final y = date.year;
    final h = date.hour.toString().padLeft(2, '0');
    final min = date.minute.toString().padLeft(2, '0');
    return '$d/$m/$y $h:$min';
  }

  String _formatMoney(int cents) {
    final euros = cents / 100;
    return '${euros.toStringAsFixed(2)} €';
  }
}
