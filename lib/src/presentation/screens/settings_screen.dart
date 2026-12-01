import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../providers/settings_provider.dart';
import '../../domain/models/payment_method.dart';

/// Écran des paramètres : méthodes de paiement, app info.
class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  List<PaymentMethod>? _localMethods;
  bool _hasSavedDefault = false;

  @override
  void initState() {
    super.initState();
    // Lecture asynchrone des méthodes de paiement
    final methodsAsync = ref.read(paymentMethodsProvider);
    _localMethods = methodsAsync.maybeWhen(
      data: (m) => m.toList(),
      orElse: () => [],
    );
    // Si les méthodes sont vides (premier lancement), les méthodes par défaut
    // sont gérées par le repository, on les charge après le premier build.
    _hasSavedDefault = _localMethods != null && _localMethods!.isNotEmpty;
  }

  @override
  Widget build(BuildContext context) {
    final methodsAsync = ref.watch(paymentMethodsProvider);
    final saveState = ref.watch(savePaymentMethodsProvider);

    // Si les méthodes sont vides au build (premier lancement), charger les défauts
    if (!_hasSavedDefault && methodsAsync.hasValue) {
      final data = methodsAsync.value;
      if (data != null && data.isNotEmpty) {
        _localMethods = data.toList();
        _hasSavedDefault = true;
        setState(() {});
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Paramètres'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
          tooltip: 'Retour',
        ),
        actions: [
          saveState.when(
            data: (_) => FilledButton(
              onPressed: () => _saveMethods(context),
              child: const Text('Sauvegarder'),
            ),
            loading: () => const Padding(
              padding: EdgeInsets.all(16),
              child: CircularProgressIndicator(),
            ),
            error: (_, __) => const SizedBox.shrink(),
          ),
        ],
      ),
      body: SafeArea(
        child: _localMethods == null || _localMethods!.isEmpty
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                children: [
                  // Méthodes de paiement
                  const Padding(
                    padding: EdgeInsets.all(16),
                    child: Text(
                      'Moyens de paiement',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                  ),
                  Column(
                    children: _localMethods!.map((method) {
                      return _PaymentMethodTile(
                        method: method,
                        onSave: (updated) {
                          setState(() {
                            final index = _localMethods!.indexWhere((m) => m.id == updated.id);
                            if (index != -1) {
                              _localMethods![index] = updated;
                            }
                          });
                        },
                      );
                    }).toList(),
                  ),
                  // Ajouter méthode
                  ListTile(
                    leading: const Icon(Icons.add),
                    title: const Text('Ajouter un moyen de paiement'),
                    onTap: () => _showAddMethodDialog(context),
                  ),
                  const Divider(),
                  // À propos
                  ListTile(
                    leading: const Icon(Icons.info),
                    title: const Text('À propos'),
                    onTap: () => _showAboutDialog(context),
                  ),
                  const SizedBox(height: 32),
                ],
              ),
      ),
    );
  }

  Future<void> _saveMethods(BuildContext context) async {
    if (_localMethods == null || _localMethods!.isEmpty) return;
    final notifier = ref.read(savePaymentMethodsProvider.notifier);
    await notifier.save(_localMethods!);
    ref.invalidate(paymentMethodsProvider);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Méthodes sauvegardées')),
      );
    }
  }

  void _showAddMethodDialog(BuildContext context) {
    final labelCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Nouveau moyen de paiement'),
        content: TextField(
          controller: labelCtrl,
          decoration: const InputDecoration(labelText: 'Libellé'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () {
              final label = labelCtrl.text.trim();
              if (label.isNotEmpty) {
                final id = 'custom_${DateTime.now().millisecondsSinceEpoch}';
                final newMethod = PaymentMethod(id: id, label: label, enabled: true);
                setState(() {
                  _localMethods!.add(newMethod);
                });
                Navigator.pop(ctx);
              }
            },
            child: const Text('Ajouter'),
          ),
        ],
      ),
    );
  }

  void _showAboutDialog(BuildContext context) {
    showAboutDialog(
      context: context,
      applicationName: 'GDL Haf',
      applicationVersion: '1.0.0',
      applicationLegalese: 'Licence : GNU GPL v3\nCopyright © Graines de Liberté - Hadoù ar Frankiz\n<contact@grainesdeliberte.coop>',
    );
  }
}

class _PaymentMethodTile extends StatelessWidget {
  const _PaymentMethodTile({
    required this.method,
    required this.onSave,
  });

  final PaymentMethod method;
  final Function(PaymentMethod) onSave;

  @override
  Widget build(BuildContext context) {
    return SwitchListTile(
      title: Text(method.label),
      subtitle: Text(method.id),
      value: method.enabled,
      onChanged: (value) {
        onSave(method.copyWith(enabled: value));
      },
    );
  }
}
