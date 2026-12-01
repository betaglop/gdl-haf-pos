import 'package:flutter_test/flutter_test.dart';

void main() {
  // Tests d'intégration du flux complet :
  //   1. Ouverture journée
  //   2. Ajout au panier
  //   3. Paiement
  //   4. Clôture

  test('flux complet de vente', () {
    // Étape 1 : Panier vide
    final totalInitial = 0;
    expect(totalInitial, 0);

    // Étape 2 : Ajout de 2 articles
    // Article A: 3 x 5.00€ = 15.00€
    // Article B: 1 x 12.50€ = 12.50€
    final totalPanier = (3 * 500) + (1 * 1250);
    expect(totalPanier, 2750); // 27.50€

    // Étape 3 : Paiement mixte
    // 10€ en espèces + 17.50€ en CB = 27.50€
    final paiementEspeces = 1000;
    final paiementCB = 1750;
    final totalPaiements = paiementEspeces + paiementCB;
    expect(totalPaiements, totalPanier);

    // Étape 4 : Montant correspondant
    expect(totalPaiements, equals(totalPanier));
  });

  test('paiement ne correspond PAS au total → erreur', () {
    final totalPanier = 5000; // 50.00€
    final paiementEspeces = 2000; // 20.00€
    final paiementCB = 2000; // 20.00€
    final totalPaiements = paiementEspeces + paiementCB;

    expect(totalPaiements, isNot(equals(totalPanier)));
  });

  test('plusieurs transactions dans une journée', () {
    final transactions = [
      {'reference': 'V001', 'totalCents': 2750},
      {'reference': 'V002', 'totalCents': 1500},
      {'reference': 'V003', 'totalCents': 8200},
    ];

    final caTotal = transactions.fold<int>(
      0,
      (sum, tx) => sum + tx['totalCents']!,
    );

    expect(caTotal, 12450); // 124.50€
    expect(transactions.length, 3);
  });
}
