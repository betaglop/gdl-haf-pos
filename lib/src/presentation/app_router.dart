import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import './providers/cart_provider.dart';
import './providers/day_provider.dart';
import './providers/transaction_provider.dart';
import 'screens/payment_screen.dart';
import 'screens/home_screen.dart';
import 'screens/day_screen.dart';
import 'screens/basket_screen.dart';
import 'screens/catalog_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/scan_screen.dart';

/// Routeur de l'application.
///
/// Structure hiérarchique :
/// /home (HomeScreen)
/// /day/:dayId (DayScreen)
///   /basket (BasketScreen)
///     /payment (PaymentScreen)
/// /catalog (CatalogScreen)
/// /settings (SettingsScreen)
///
/// Navigation avec Navigator.pop() :
///   payment → basket
///   basket → day
///   day → home (via context.go)
final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/home',
    redirect: (context, state) {
      if (state.fullPath == '/') return '/home';
      if (state.fullPath != null && state.fullPath!.contains('/day/null')) {
        return '/home';
      }
      return null;
    },
    routes: [
      GoRoute(
        path: '/home',
        name: 'home',
        builder: (context, state) => const HomeScreen(),
      ),
      GoRoute(
        path: '/day/:dayId',
        name: 'day',
        builder: (context, state) {
          final dayIdParam = state.pathParameters['dayId'];
          if (dayIdParam == null || dayIdParam == 'null') return const HomeScreen();
          final dayId = int.tryParse(dayIdParam);
          if (dayId == null) return const HomeScreen();
          return DayScreen(
            dayId: dayId,
            onNewBasket: () => context.go('/day/$dayId/basket'),
            onCloseDay: () => context.go('/home'),
          );
        },
        routes: [
          GoRoute(
            path: 'basket',
            name: 'basket',
            builder: (context, state) {
              final dayIdParam = state.pathParameters['dayId']!;
              final dayId = int.tryParse(dayIdParam) ?? 0;
              return BasketScreen(
                dayId: dayId,
                onCheckout: () => context.go('/day/$dayId/basket/payment'),
              );
            },
            routes: [
              GoRoute(
                path: 'scan',
                name: 'scan',
                builder: (context, state) {
                  final dayIdParam = state.pathParameters['dayId']!;
                  final dayId = int.tryParse(dayIdParam) ?? 0;
                  return ScanScreen(dayId: dayId);
                },
              ),
              GoRoute(
                path: 'payment',
                name: 'payment',
                pageBuilder: (context, state) {
                  return const NoTransitionPage(child: _PaymentRoute());
                },
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/catalog',
        name: 'catalog',
        builder: (context, state) => const CatalogScreen(),
      ),
      GoRoute(
        path: '/settings',
        name: 'settings',
        builder: (context, state) => const SettingsScreen(),
      ),
    ],
  );
});

/// Route pour le paiement : lit l'état Riverpod pour passer les bons paramètres.
class _PaymentRoute extends ConsumerWidget {
  const _PaymentRoute();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cart = ref.watch(cartProvider);
    final openDay = ref.watch(openDayAsync);
    final day = openDay.value;

    // Si aucune journée ouverte, retour à l'accueil
    if (day == null || day.id == null || !day.isOpen) {
      return const HomeScreen();
    }

    final dayId = day.id!;

    final countFuture = dayId > 0
        ? ref.read(transactionRepositoryProvider).countTransactionsByDayId(dayId)
        : Future.value(0);

    return FutureBuilder<int>(
      future: countFuture,
      initialData: 0,
      builder: (context, snapshot) {
        final count = snapshot.data ?? 0;
        final nextRef = 'V${(count + 1).toString().padLeft(3, '0')}';
        return PaymentScreen(
          totalCents: cart.totalCents,
          cartItems: cart.items,
          dayId: dayId,
          nextReference: nextRef,
          onConfirm: () {
            // Après paiement, retour à la journée
            context.go('/day/$dayId');
          },
        );
      },
    );
  }
}
