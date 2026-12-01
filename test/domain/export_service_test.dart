import 'package:flutter_test/flutter_test.dart';
import 'package:gdl_haf/src/domain/services/export_service.dart';

void main() {
  group('ExportService', () {
    late ExportService service;

    setUp(() {
      service = ExportService();
    });

    test('format monétaire correct', () {
      // Test indirect: le contenu XML doit contenir le bon format
      final xml = service._buildContentXML(
        transactions: [
          {
            'reference': 'V001',
            'date': '2026-11-27',
            'time': '14:30',
            'total_cents': 1250,
            'status': 'paid',
          },
        ],
        payments: {
          1: [
            {
              'reference': 'V001',
              'date': '2026-11-27',
              'time': '14:30',
              'method': 'Espèces',
              'amount_cents': 1250,
            },
          ],
        },
        items: {
          1: [
            {
              'reference': 'V001',
              'barcode': '123456',
              'product_reference': 'REF001',
              'product_name': 'Produit A',
              'quantity': 2,
              'unit_price_cents': 625,
              'line_total_cents': 1250,
            },
          ],
        },
      );

      expect(xml, contains('<?xml version="1.0"'));
      expect(xml, contains('TRANSACTIONS'));
      expect(xml, contains('ENCAISSEMENTS'));
      expect(xml, contains('PRODUITS_VENDUS'));
      expect(xml, contains('V001'));
      expect(xml, contains('12.50'));
    });

    test('fichier ODS contient 3 feuilles', () {
      final xml = service._buildContentXML(
        transactions: [],
        payments: {},
        items: {},
      );

      expect(xml, contains('table:name="TRANSACTIONS"'));
      expect(xml, contains('table:name="ENCAISSEMENTS"'));
      expect(xml, contains('table:name="PRODUITS_VENDUS"'));
    });

    test('colonnes TRANSACTIONS correctes', () {
      final xml = service._buildContentXML(
        transactions: [],
        payments: {},
        items: {},
      );

      expect(xml, contains('Reference transaction'));
      expect(xml, contains('Date'));
      expect(xml, contains('Heure'));
      expect(xml, contains('Montant total'));
      expect(xml, contains('Statut'));
    });

    test('colonnes ENCAISSEMENTS correctes', () {
      final xml = service._buildContentXML(
        transactions: [],
        payments: {},
        items: {},
      );

      expect(xml, contains('Reference transaction'));
      expect(xml, contains('Moyen de paiement'));
      expect(xml, contains('Montant encaisse'));
    });

    test('colonnes PRODUITS_VENDUS correctes', () {
      final xml = service._buildContentXML(
        transactions: [],
        payments: {},
        items: {},
      );

      expect(xml, contains('Code-barres'));
      expect(xml, contains('Reference produit'));
      expect(xml, contains('Designation'));
      expect(xml, contains('Quantite'));
      expect(xml, contains('Prix unitaire'));
      expect(xml, contains('Montant ligne'));
    });

    test('échappe les caractères XML spéciaux', () {
      final xml = service._buildContentXML(
        transactions: [
          {
            'reference': 'V001',
            'date': '2026-11-27',
            'time': '14:30',
            'total_cents': 100,
            'status': 'paid & ok',
          },
        ],
        payments: {},
        items: {},
      );

      expect(xml, contains('&amp;'));
      expect(xml, isNot(contains('paid & ok')));
    });
  });
}
