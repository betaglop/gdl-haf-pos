import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../domain/models/cart_item.dart';
import '../../domain/models/payment_method.dart';
import '../providers/cart_provider.dart';
import '../providers/settings_provider.dart';
import '../providers/transaction_provider.dart';
import '../providers/payment_provider.dart';
import '../providers/day_provider.dart';

/// Écran de paiement : sélection des moyens et montants.
class PaymentScreen extends ConsumerStatefulWidget {
  const PaymentScreen({
    super.key,
    required this.totalCents,
    required this.cartItems,
    required this.dayId,
    required this.nextReference,
    required this.onConfirm,
  });

  final int totalCents;
  final List<CartItem> cartItems;
  final int dayId;
  final String nextReference;
  final VoidCallback onConfirm;

  @override
  ConsumerState<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends ConsumerState<PaymentScreen> {
  final Map<String, int> _payments = {};

  int get remainingCents => widget.totalCents - _payments.values.fold(0, (a, b) => a + b);

  bool get isComplete => remainingCents <= 0;

  bool _processing = false;

  /// Montant personnalisé par moyen de paiement (en centimes).
  final Map<String, TextEditingController> _controllers = {};

  @override
  void dispose() {
    for (final ctrl in _controllers.values) {
      ctrl.dispose();
    }
    super.dispose();
  }

  /// Alloue le reste à payer à un moyen de paiement.
  /// Si un montant a été saisi dans le champ associé, l'utilise (borné à remainingCents).
  /// Sinon, alloue la totalité du reste.
  void _payRest(String methodId) {
    final inputText = _controllers[methodId]?.text ?? '';
    final inputAmount = _parseEuros(inputText);
    final amount = inputAmount > 0
        ? inputAmount.clamp(0, remainingCents)
        : remainingCents.clamp(0, widget.totalCents);
    if (amount <= 0) return;
    setState(() {
      _payments[methodId] = amount;
      _controllers[methodId]?.text = '${amount / 100}';
    });
  }

  /// Initialise les contrôleurs pour les moyens de paiement disponibles.
  void _ensureControllers(List<PaymentMethod> methods) {
    for (final method in methods) {
      if (!_controllers.containsKey(method.id)) {
        _controllers[method.id] = TextEditingController();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final methodsAsync = ref.watch(paymentMethodsProvider);

    // Initialise les contrôleurs quand les méthodes sont chargées
    methodsAsync.whenData((methods) {
      final enabledMethods = methods.where((m) => m.enabled).toList();
      if (enabledMethods.isNotEmpty) {
        _ensureControllers(enabledMethods);
      }
    });

    return Scaffold(
      appBar: AppBar(
        title: const Text('Paiement'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/day/${widget.dayId}/basket');
            }
          },
          tooltip: 'Retour au panier',
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Montant total à payer
            Container(
              color: Colors.green.shade50,
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  const Text(
                    'MONTANT À PAYER',
                    style: TextStyle(fontSize: 16, color: Colors.grey),
                  ),
                  Text(
                    _formatMoney(widget.totalCents),
                    style: const TextStyle(
                      fontSize: 36,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            // Montant restant
            Container(
              color: isComplete ? Colors.green.shade100 : Colors.orange.shade50,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Reste à payer',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: isComplete ? Colors.green.shade700 : Colors.orange.shade700,
                    ),
                  ),
                  Text(
                    _formatMoney(remainingCents),
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: isComplete ? Colors.green.shade700 : Colors.orange.shade700,
                    ),
                  ),
                ],
              ),
            ),
            // Listes des moyens de paiement
            Expanded(
              child: methodsAsync.when(
                data: (methods) {
                  final enabledMethods = methods.where((m) => m.enabled).toList();
                  if (enabledMethods.isEmpty) {
                    return const Center(child: Text('Aucun moyen de paiement activé'));
                  }
                  return ListView.builder(
                    itemCount: enabledMethods.length,
                    itemBuilder: (context, index) {
                      final method = enabledMethods[index];
                      final amount = _payments[method.id] ?? 0;
                      final controller = _controllers[method.id] ?? TextEditingController();

                      return Card(
                        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                        child: Column(
                          children: [
                            ListTile(
                              title: Text(method.label),
                              subtitle: amount > 0 ? Text(_formatMoney(amount)) : null,
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  // Champ montant compact (40px entre label € et boutons +/-)
                                  SizedBox(
                                    width: 40,
                                    child: TextField(
                                      controller: controller,
                                      keyboardType: TextInputType.numberWithOptions(decimal: true),
                                      decoration: InputDecoration(
                                        labelText: '€',
                                        labelStyle: const TextStyle(fontSize: 11),
                                        border: const OutlineInputBorder(
                                          borderSide: BorderSide(width: 0.5),
                                        ),
                                        contentPadding: const EdgeInsets.symmetric(
                                          horizontal: 4,
                                          vertical: 0,
                                        ),
                                        hintText: '-',
                                        isDense: true,
                                        constraints: const BoxConstraints(maxHeight: 32),
                                        counterText: '',
                                      ),
                                      style: const TextStyle(fontSize: 13),
                                      textAlignVertical: TextAlignVertical.center,
                                      onChanged: (value) {
                                        final amt = _parseEuros(value);
                                        setState(() {
                                          if (amt > 0) {
                                            _payments[method.id] = amt;
                                          } else {
                                            _payments.remove(method.id);
                                          }
                                        });
                                      },
                                    ),
                                  ),
                                  const SizedBox(width: 2),
                                  // Bouton "Payer le reste"
                                  IconButton(
                                    icon: Icon(
                                      Icons.payment_outlined,
                                      color: remainingCents > 0
                                          ? Colors.green.shade700
                                          : Colors.grey,
                                    ),
                                    tooltip: 'Payer le reste (${_formatMoney(remainingCents)})',
                                    onPressed: remainingCents > 0 ? () => _payRest(method.id) : null,
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.remove_circle_outline),
                                    onPressed: () {
                                      final current = _payments[method.id] ?? 0;
                                      final newAmount = (current - 500).clamp(0, remainingCents);
                                      setState(() {
                                        if (newAmount > 0) {
                                          _payments[method.id] = newAmount;
                                          controller.text = '${newAmount / 100}';
                                        } else {
                                          _payments.remove(method.id);
                                          controller.clear();
                                        }
                                      });
                                    },
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.add_circle_outline),
                                    onPressed: () {
                                      setState(() {
                                        final current = _payments[method.id] ?? 0;
                                        final newAmount = (current + 500).clamp(0, widget.totalCents);
                                        if (newAmount > 0) {
                                          _payments[method.id] = newAmount;
                                          controller.text = '${newAmount / 100}';
                                        }
                                      });
                                    },
                                  ),
                                ],
                              ),
                              onTap: () => _showAmountDialog(method.id, controller),
                            ),
                          ],
                        ),
                      );
                    },
                  );
                },
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (_, __) => const Center(child: Text('Erreur de chargement')),
              ),
            ),
            // Bouton valider
            Padding(
              padding: const EdgeInsets.all(16),
              child: SizedBox(
                width: double.infinity,
                height: 56,
                child: FilledButton(
                  onPressed: isComplete && !_processing ? _processPayment : null,
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.green.shade600,
                  ),
                  child: _processing
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Text(
                          'VALIDER LE PAIEMENT',
                          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Parse un montant en euros (formats 12.50 ou 12,50 acceptés).
  int _parseEuros(String value) {
    final s = value.trim().replaceAll(',', '.');
    final amount = double.tryParse(s);
    if (amount == null || amount < 0) return 0;
    return (amount * 100).toInt();
  }

  void _showAmountDialog(String methodId, TextEditingController controller) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Montant (${ref.read(paymentMethodsProvider).maybeWhen(data: (m) => m.firstWhere((mm) => mm.id == methodId).label ?? methodId, orElse: () => methodId)})'),
        content: TextField(
          controller: controller,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(
            labelText: 'Montant en euros',
            prefixText: '€ ',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () {
              final amount = _parseEuros(controller.text);
              if (amount >= 0 && amount <= widget.totalCents) {
                setState(() {
                  if (amount > 0) {
                    _payments[methodId] = amount;
                  } else {
                    _payments.remove(methodId);
                  }
                });
              }
              Navigator.pop(ctx);
            },
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  Future<void> _processPayment() async {
    setState(() {
      _processing = true;
    });

    try {
      final txRepo = ref.read(transactionRepositoryProvider);
      final payRepo = ref.read(paymentRepositoryProvider);

      // Créer la transaction
      final transaction = await txRepo.createTransaction(widget.dayId, widget.nextReference);

      // Ajouter les items
      for (final item in widget.cartItems) {
        await txRepo.createTransactionItem(
          transactionId: transaction.id!,
          productReference: item.productReference,
          productName: item.productName,
          barcode: item.barcode,
          quantity: item.quantity,
          unitPriceCents: item.unitPriceCents,
          lineTotalCents: item.lineTotalCents,
        );
      }

      // Calculer et mettre à jour le total
      final totalCents = widget.cartItems.fold(0, (sum, item) => sum + item.lineTotalCents);
      await txRepo.updateTransactionTotal(transaction.id!, totalCents);

      // Enregistrer les paiements
      for (final entry in _payments.entries) {
        await payRepo.addPayment(
          transactionId: transaction.id!,
          paymentMethod: entry.key,
          amountCents: entry.value,
        );
      }

      // Marquer comme payée
      await txRepo.markTransactionPaid(transaction.id!);

      // Vide le panier
      ref.read(cartProvider.notifier).clear();

      // Invalide les providers liés à la journée pour forcer un rechargement
      ref.invalidate(transactionsProvider);
      ref.invalidate(paymentsMapProvider);
      ref.invalidate(openDayProvider);
      ref.invalidate(daysProvider);

      if (mounted) {
        widget.onConfirm();
      }
    } catch (e, st) {
      final errorMsg = e.toString();
      print('[Payment] Error: $e\n$st');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errorMsg.contains('read only')
                ? 'Erreur base de données. Essayez de vider le cache du navigateur (Ctrl+Maj+Suppr).'
                : 'Erreur paiement: $errorMsg'),
            duration: const Duration(seconds: 5),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _processing = false;
        });
      }
    }
  }

  String _formatMoney(int cents) {
    final euros = cents / 100;
    return '${euros.toStringAsFixed(2)} €';
  }
}
