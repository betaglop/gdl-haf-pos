import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sembast/sembast.dart';

import 'src/presentation/app.dart';
import 'src/presentation/providers/payment_provider.dart';
import 'src/data/database/app_database.dart';
import 'src/data/repositories/day_repository_impl.dart';
import 'src/data/repositories/product_repository_impl.dart';
import 'src/data/repositories/transaction_repository_impl.dart';
import 'src/data/repositories/payment_repository_impl.dart';
import 'src/data/repositories/settings_repository_impl.dart';
import 'src/presentation/providers/day_provider.dart';
import 'src/presentation/providers/product_provider.dart';
import 'src/presentation/providers/transaction_provider.dart';
import 'src/presentation/providers/settings_provider.dart';

/// Point d'entrée de l'application.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    // Initialisation de la base de données Sembast.
    await AppDatabase.instance.open();
    print('Sembast DB opened successfully on ${kIsWeb ? "web" : "native"}');
  } catch (e, st) {
    print('ERROR opening Sembast DB: $e');
    print(st);
    runApp(
      ProviderScope(
        child: MaterialApp(
          title: 'GDL Haf',
          home: Scaffold(
            appBar: AppBar(title: const Text('GDL Haf')),
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text('Erreur critique au démarrage', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 16),
                    Text('DB: $e', style: const TextStyle(color: Colors.red)),
                    const SizedBox(height: 8),
                    const Text('Vérifiez les logs de la console (F12).', textAlign: TextAlign.center),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    return;
  }

  runApp(
    ProviderScope(
      overrides: [
        // Injection des repositories via l'app
        dayRepositoryProvider.overrideWithValue(
          DayRepositoryImpl(),
        ),
        productRepositoryProvider.overrideWithValue(
          ProductRepositoryImpl(),
        ),
        transactionRepositoryProvider.overrideWithValue(
          TransactionRepositoryImpl(),
        ),
        paymentRepositoryProvider.overrideWithValue(
          PaymentRepositoryImpl(),
        ),
        settingsRepositoryProvider.overrideWithValue(
          SettingsRepositoryImpl(),
        ),
      ],
      child: MyApp(),
    ),
  );
}
