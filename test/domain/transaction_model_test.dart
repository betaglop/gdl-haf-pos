import 'package:flutter_test/flutter_test.dart';
import 'package:gdl_haf/src/domain/models/transaction.dart';
import 'package:gdl_haf/src/domain/models/transaction_item.dart';
import 'package:gdl_haf/src/domain/models/payment.dart';

void main() {
  group('Transaction', () {
    test('statut par défaut pending', () {
      final tx = Transaction(
        reference: 'V001',
        dayId: 1,
        date: DateTime(2026, 1, 15),
        totalCents: 5000,
        status: TransactionStatus.pending,
      );
      expect(tx.status, TransactionStatus.pending);
      expect(tx.isPaid, false);
    });

    test('transaction payée', () {
      final tx = Transaction(
        reference: 'V001',
        dayId: 1,
        date: DateTime(2026, 1, 15),
        totalCents: 5000,
        status: TransactionStatus.paid,
      );
      expect(tx.isPaid, true);
    });

    test('toMap / fromMap', () {
      final original = Transaction(
        id: 1,
        reference: 'V042',
        dayId: 5,
        date: DateTime(2026, 11, 27, 14, 30),
        totalCents: 12500,
        status: TransactionStatus.paid,
      );
      final map = original.toMap();
      final restored = Transaction.fromMap(map);

      expect(restored.id, original.id);
      expect(restored.reference, original.reference);
      expect(restored.totalCents, original.totalCents);
      expect(restored.total, 125.00);
      expect(restored.status, TransactionStatus.paid);
    });

    test('conversion cents → euros', () {
      final tx = Transaction(
        reference: 'V001',
        dayId: 1,
        date: DateTime(2026, 1, 1),
        totalCents: 100,
        status: TransactionStatus.pending,
      );
      expect(tx.total, 1.00);
    });
  });

  group('TransactionItem', () {
    test('calcul total de ligne', () {
      final item = TransactionItem(
        transactionId: 1,
        productReference: 'REF001',
        productName: 'Produit A',
        barcode: '123456',
        quantity: 3,
        unitPriceCents: 500,
        lineTotalCents: 1500,
      );
      expect(item.lineTotalCents, 1500);
      expect(item.lineTotal, 15.00);
      expect(item.unitPrice, 5.00);
    });

    test('toMap / fromMap', () {
      final original = TransactionItem(
        id: 1,
        transactionId: 5,
        productId: 10,
        productReference: 'R1',
        productName: 'Produit X',
        barcode: '987654',
        quantity: 2,
        unitPriceCents: 750,
        lineTotalCents: 1500,
      );
      final map = original.toMap();
      final restored = TransactionItem.fromMap(map);

      expect(restored.transactionId, original.transactionId);
      expect(restored.productReference, original.productReference);
      expect(restored.quantity, original.quantity);
      expect(restored.unitPriceCents, original.unitPriceCents);
      expect(restored.lineTotalCents, original.lineTotalCents);
    });
  });

  group('Payment', () {
    test('conversion cents → euros', () {
      final pay = Payment(
        transactionId: 1,
        paymentMethod: 'cash',
        amountCents: 3000,
      );
      expect(pay.amount, 30.00);
    });

    test('toMap / fromMap', () {
      final original = Payment(
        id: 1,
        transactionId: 3,
        paymentMethod: 'card',
        amountCents: 2500,
      );
      final map = original.toMap();
      final restored = Payment.fromMap(map);

      expect(restored.transactionId, original.transactionId);
      expect(restored.paymentMethod, original.paymentMethod);
      expect(restored.amountCents, original.amountCents);
    });
  });
}
