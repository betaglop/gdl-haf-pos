import 'dart:convert';

import 'package:csv/csv.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:file_picker/file_picker.dart';
import 'package:go_router/go_router.dart';

import '../../domain/models/product.dart';
import '../providers/product_provider.dart';

/// Écran du catalogue : liste, recherche, import.
class CatalogScreen extends ConsumerWidget {
  const CatalogScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final productsAsync = ref.watch(productsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Catalogue'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('/home'),
          tooltip: 'Retour',
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.file_upload),
            onPressed: () => _importCatalog(context, ref),
            tooltip: 'Importer',
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(8),
            child: SearchBar(
              hintText: 'Rechercher...',
              leading: const Icon(Icons.search),
              onSubmitted: (query) {},
            ),
          ),

          Padding(
            padding: const EdgeInsets.symmetric(
                horizontal: 16, vertical: 4),
            child: productsAsync.when(
              data: (products) => Text(
                '${products.length} produit${products.length > 1 ? 's' : ''}',
                style: const TextStyle(color: Colors.grey),
              ),
              loading: () => const CircularProgressIndicator(),
              error: (_, __) => const Text('Erreur'),
            ),
          ),

          Expanded(
            child: productsAsync.when(
              data: (products) {
                if (products.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.inventory_2_outlined,
                          size: 64,
                          color: Colors.grey,
                        ),
                        const SizedBox(height: 16),
                        const Text('Aucun produit\ndans le catalogue'),
                        const SizedBox(height: 16),
                        const Text(
                          'Importez un catalogue\npour commencer',
                          style: TextStyle(
                              color: Colors.grey, fontSize: 12),
                        ),
                        const SizedBox(height: 8),
                        TextButton(
                          onPressed: () =>
                              _showImportFormatDialog(context),
                          child: const Text(
                            'ℹ️ Format du fichier attendu',
                            style: TextStyle(fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  itemCount: products.length,
                  itemBuilder: (context, index) {
                    final product = products[index];

                    return ListTile(
                      leading: CircleAvatar(
                        backgroundColor: Colors.blue.shade100,
                        child: Text(
                          product.reference.substring(
                            0,
                            product.reference.length.clamp(0, 2),
                          ),
                          style: const TextStyle(
                              fontWeight: FontWeight.bold),
                        ),
                      ),
                      title: Text(product.name),
                      subtitle: Text('Réf: ${product.reference}'),
                      trailing: Text(
                        _formatMoney(product.priceCents),
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      onTap: () =>
                          _showProductDetails(context, product),
                    );
                  },
                );
              },
              loading: () =>
                  const Center(child: CircularProgressIndicator()),
              error: (_, __) =>
                  const Center(child: Text('Erreur de chargement')),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // IMPORT DU CATALOGUE
  // ============================================================

  Future<void> _importCatalog(
      BuildContext context, WidgetRef ref) async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['csv'],
        allowMultiple: false,
        withData: true,
      );

      if (result == null || result.files.isEmpty) {
        return;
      }

      final file = result.files.single;

      if (file.bytes == null) {
        throw Exception('Impossible de lire le contenu du fichier');
      }

      // Lecture du fichier
      final bytes = file.bytes!;

      String content;

      try {
        content = utf8.decode(bytes);
      } catch (_) {
        content = latin1.decode(bytes);
      }

      // Suppression éventuelle du BOM UTF-8
      content = content.replaceFirst('\uFEFF', '');

      debugPrint('========== DIAGNOSTIC ENCODAGE ==========');
      debugPrint('Longueur contenu : ${content.length}');
      debugPrint('Premiers caractères : ${content.codeUnits.take(100).toList()}');

      debugPrint('Présence LF (10) : ${content.contains('\n')}');
      debugPrint('Présence CR (13) : ${content.contains('\r')}');
      debugPrint('Présence CRLF : ${content.contains('\r\n')}');

      debugPrint('=========================================');

      // Normalisation des fins de ligne
      content = content
          .replaceAll('\r\n', '\n')
          .replaceAll('\r', '\n');

      // TEST 2 : découpage manuel
      final lines = content.split('\n');

      debugPrint('========== TEST DÉCOUPAGE ==========');
      debugPrint('Nombre de lignes : ${lines.length}');

      for (int i = 0; i < lines.length; i++) {
        debugPrint('Ligne $i : ${lines[i]}');
      }

      debugPrint('====================================');

      // Parsing CSV
      final rows = CsvToListConverter(
        fieldDelimiter: ',',
        textDelimiter: '"',
        eol: '\n',
        shouldParseNumbers: false,
      ).convert(content);

      // Diagnostic
      debugPrint('========== DIAGNOSTIC CSV ==========');
      debugPrint('Nombre de lignes : ${rows.length}');

      for (int i = 0; i < rows.length; i++) {
        debugPrint('Ligne $i : ${rows[i]}');
        debugPrint('Nombre de colonnes : ${rows[i].length}');
      }

      debugPrint('====================================');

      if (rows.isEmpty) {
        _showMessage(context, 'Fichier vide');
        return;
      }

      // Vérification de la structure
      if (rows.first.length != 5) {
        _showMessage(
          context,
          'Erreur CSV : ${rows.first.length} colonnes détectées au lieu de 5',
        );
        return;
      }


      if (rows.isEmpty) {
        _showMessage(context, 'Fichier vide');
        return;
      }

      debugPrint('Nombre de lignes CSV : ${rows.length}');
      debugPrint('Première ligne : ${rows.first}');

      // Détection de l'en-tête
      final int startRow = _hasHeader(rows) ? 1 : 0;

      final List<Product> products = [];

      int ignoredRows = 0;

      for (int i = startRow; i < rows.length; i++) {
        final row = rows[i];

        // Vérification du nombre de colonnes
        if (row.length < 5) {
          ignoredRows++;
          debugPrint('Ligne ${i + 1} ignorée : colonnes insuffisantes');
          continue;
        }

        try {
          final barcode = _clean(row[0]);
          final priceCents = _parsePrice(row[1]);
          final reference = _clean(row[3]);
          final name = _clean(row[4]);

          // Vérification des données obligatoires
          if (reference.isEmpty ||
              name.isEmpty ||
              priceCents <= 0) {

            debugPrint('LIGNE REJETÉE ${i + 1}:');
            debugPrint('EAN       : "$barcode"');
            debugPrint('PRIX BRUT : "${row[1]}"');
            debugPrint('PRIX CENTS: $priceCents');
            debugPrint('REFERENCE : "$reference"');
            debugPrint('NOM       : "$name"');

            ignoredRows++;
            continue;
          }


          products.add(
            Product(
              reference: reference,
              name: name,
              priceCents: priceCents,
            ),
          );

          debugPrint(
            'Produit lu : $reference - $name - '
            '${_formatMoney(priceCents)} (EAN: $barcode)',
          );
        } catch (e) {
          ignoredRows++;
          debugPrint('Erreur ligne ${i + 1} : $e');
        }
      }

      // Aucun produit valide
      if (products.isEmpty) {
        _showMessage(
          context,
          'Aucun produit valide trouvé. '
          'Vérifiez le format du fichier CSV.',
        );
        return;
      }

      // Import en base de données
      final repo = ref.read(productRepositoryProvider);

      await repo.importProducts(products, []);

      // Actualisation de la liste
      ref.invalidate(productsProvider);

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '${products.length} produits importés avec succès'
              '${ignoredRows > 0 ? ' ($ignoredRows lignes ignorées)' : ''}',
            ),
          ),
        );
      }

      debugPrint('====================================');
      debugPrint('IMPORT TERMINÉ');
      debugPrint('Produits importés : ${products.length}');
      debugPrint('Lignes ignorées : $ignoredRows');
      debugPrint('====================================');
    } catch (e, stackTrace) {
      debugPrint('ERREUR IMPORT : $e');
      debugPrint('$stackTrace');

      if (context.mounted) {
        _showMessage(context, 'Erreur import : $e');
      }
    }
  }

  // ============================================================
  // NETTOYAGE DES DONNÉES
  // ============================================================

  String _clean(dynamic value) {
    if (value == null) return '';

    return value.toString().trim();
  }

  // ============================================================
  // CONVERSION DU PRIX
  // ============================================================

  int _parsePrice(dynamic value) {
    if (value == null) return 0;

    String s = value.toString().trim();

    if (s.isEmpty) return 0;

    // Gestion des espaces éventuels
    s = s.replaceAll(RegExp(r'\s+'), '');

    // Conversion de la virgule décimale
    s = s.replaceAll(',', '.');

    final amount = double.tryParse(s);

    if (amount == null || amount <= 0) {
      return 0;
    }

    // Conversion en centimes
    return (amount * 100).round();
  }

  // ============================================================
  // DÉTECTION DE L'EN-TÊTE
  // ============================================================

  bool _hasHeader(List<List<dynamic>> rows) {
    if (rows.isEmpty || rows.first.isEmpty) {
      return false;
    }

    final first = _clean(rows.first.first);

    return first.toLowerCase() == 'ean' ||
        first.toLowerCase() == 'code_barre' ||
        first.toLowerCase() == 'code barre' ||
        double.tryParse(first) == null;
  }

  // ============================================================
  // AFFICHAGE DES MESSAGES
  // ============================================================

  void _showMessage(BuildContext context, String message) {
    if (!context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  // ============================================================
  // DÉTAILS PRODUIT
  // ============================================================

  void _showProductDetails(BuildContext context, Product product) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(product.name),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _detailRow('Référence', product.reference),
            _detailRow(
              'Prix unitaire',
              _formatMoney(product.priceCents),
            ),
          ],
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Fermer'),
          ),
        ],
      ),
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: const TextStyle(color: Colors.grey),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // FORMAT DU FICHIER
  // ============================================================

  void _showImportFormatDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Format du fichier d\'import'),
        content: const SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Fichier CSV (séparateur : virgule)',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 4),
              Text('Colonnes (première ligne = en-tête)'),
              SizedBox(height: 4),
              Text('1. ean (code-barre)'),
              Text('2. prix'),
              Text('3. expédition (ignoré)'),
              Text('4. code produit'),
              Text('5. désignation'),
              SizedBox(height: 12),
              Text('Exemple :'),
              SizedBox(height: 4),
              Text('ean,prix,expédition,code produit,désignation'),
              Text('3760440521134,"2,5",,FE0101,Chou Pointu'),
              Text('3760440520762,6,,FR0415,Haricot Nain'),
              SizedBox(height: 12),
              Text('Remarques :'),
              SizedBox(height: 4),
              Text('• La première ligne est ignorée'),
              Text('• Le prix accepte , ou .'),
              Text('• Les lignes invalides sont ignorées'),
            ],
          ),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // FORMATAGE MONÉTAIRE
  // ============================================================

  String _formatMoney(int cents) {
    final euros = cents / 100;
    return '${euros.toStringAsFixed(2)} €';
  }
}
