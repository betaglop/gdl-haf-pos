import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../providers/day_provider.dart';

/// Écran d'accueil : ouvre une journée, consulte l'historique.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final daysAsync = ref.watch(daysProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('GDL Haf'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () => context.push('/settings'),
            tooltip: 'Paramètres',
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Bouton ouvrir journée
            Expanded(
              flex: 2,
              child: Center(
                child: Consumer(
                  builder: (context, ref, _) {
                    final openDay = ref.watch(openDayAsync).value;
                    final isOpen = openDay != null && openDay.isOpen;
                    return ElevatedButton.icon(
                      onPressed: () => _openOrContinueDay(context, ref),
                      icon: Icon(
                        isOpen ? Icons.play_circle : Icons.play_arrow,
                        size: 48,
                      ),
                      label: Text(
                        isOpen ? 'CONTINUER\nLA JOURNÉE' : 'OUVRIR\nUNE JOURNÉE',
                        style: const TextStyle(fontSize: 24),
                        textAlign: TextAlign.center,
                      ),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.all(32),
                        minimumSize: const Size(250, 150),
                        backgroundColor: isOpen ? Colors.orange.shade300 : null,
                      ),
                    );
                  },
                ),
              ),
            ),
            // Accès catalogue
            Padding(
              padding: const EdgeInsets.all(16),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () => context.push('/catalog'),
                  icon: const Icon(Icons.inventory_2),
                  label: const Text('Catalogue'),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 20),
                    backgroundColor: Colors.blue.shade500,
                  ),
                ),
              ),
            ),
            // Accès historique
            Expanded(
              flex: 3,
              child: Column(
                children: [
                  const Padding(
                    padding: EdgeInsets.all(16),
                    child: Text(
                      'Historique des journées',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                  ),
                  Expanded(
                    child: daysAsync.when(
                      data: (days) {
                        if (days.isEmpty) {
                          return const Center(child: Text('Aucune journée enregistrée'));
                        }
                        return ListView.builder(
                          itemCount: days.length,
                          itemBuilder: (context, index) {
                            final day = days[index];
                            return Card(
                              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                              child: ListTile(
                                title: Text(day.name ?? 'Journée ${_formatDate(day.openDate)}'),
                                subtitle: Text(
                                  day.isOpen ? 'Journée en cours' : 'Clôturée le ${_formatDate(day.closeDate!)}',
                                ),
                                trailing: Icon(
                                  day.isOpen ? Icons.play_circle : Icons.check_circle,
                                  color: day.isOpen ? Colors.orange : Colors.green,
                                ),
                                onTap: () => context.go('/day/${day.id}'),
                              ),
                            );
                          },
                        );
                      },
                      loading: () => const Center(child: CircularProgressIndicator()),
                      error: (_, __) => const Center(child: Text('Erreur de chargement')),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openOrContinueDay(
      BuildContext context, WidgetRef ref) async {
    final openDay = ref.read(openDayAsync).value;
    if (openDay != null) {
      // Journée existante, on navigue dessus
      if (context.mounted && openDay.id != null) {
        context.go('/day/${openDay.id}');
      } else if (context.mounted) {
        // Jour sans ID — on force la réouverture
        final notifier = ref.read(openDayAsync.notifier);
        await notifier.open();
      }
    } else {
      // Pas de journée ouverte, on en ouvre une
      final notifier = ref.read(openDayAsync.notifier);
      await notifier.open();
      // Après open(), le state est à jour
      final newDay = ref.read(openDayAsync).value;
      if (newDay != null && newDay.id != null && context.mounted) {
        context.go('/day/${newDay.id}');
      } else if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Erreur à l\'ouverture de la journée')),
        );
      }
    }
  }

  String _formatDate(DateTime d) => '${d.day}/${d.month}/${d.year}';
}
