import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:archive/archive.dart';
import 'package:archive/archive_io.dart';
import 'package:file_saver/file_saver.dart';

/// Export des données de vente au format ODS et CSV.
class ExportService {
  /// Logs de diagnostic visibles dans la console JavaScript et Android.
  void _log(String message) {
    final platform = kIsWeb
        ? 'WEB'
        : defaultTargetPlatform.name.toUpperCase();

    debugPrint('[ExportService][$platform] $message');
  }

  /// Journalisation des erreurs avec stacktrace.
  void _logError(
    String operation,
    Object error,
    StackTrace stackTrace,
  ) {
    _log('ERREUR pendant $operation : $error');
    debugPrint(stackTrace.toString());
  }

  /// Nettoie le nom du fichier.
  String _safeFilename(String dayName) {
    return dayName.replaceAll(
      RegExp(r'[\\/:*?"<>|]'),
      '-',
    );
  }

  /// Génère un fichier ODS pour une journée de vente.
  ///
  /// [dayName] le nom de la journée (ex: "2026-11-27").
  /// [transactions] la liste des transactions.
  /// [payments] la liste des paiements par transaction.
  /// [items] la liste des items par transaction.
  ///
  /// Retourne le résultat fourni par file_saver.
  Future<String> exportODS({
    required String dayName,
    required List<Map<String, dynamic>> transactions,
    required Map<int, List<Map<String, dynamic>>> payments,
    required Map<int, List<Map<String, dynamic>>> items,
  }) async {
    try {
      _log('====================================');
      _log('DÉBUT EXPORT ODS');
      _log('Date : $dayName');
      _log('Transactions : ${transactions.length}');
      _log('Groupes de paiements : ${payments.length}');
      _log('Groupes de produits : ${items.length}');

      final filename = 'VENTES_${_safeFilename(dayName)}';

      _log('Construction du fichier ODS...');

      final odsBytes = _buildODS(
        transactions: transactions,
        payments: payments,
        items: items,
      );

      _log('ODS généré : ${odsBytes.length} octets');
      _log('Enregistrement : $filename.ods');

      final result = await _saveODSFile(filename, odsBytes);

      if (result == null) {
        _log('Export ODS annulé par utilisateur.');
        return 'CANCELLED';
      }

      _log('Export ODS terminé avec succès.');
      _log('Résultat : $result');
      _log('====================================');

      return result;
    } catch (e, stackTrace) {
      _logError('exportODS', e, stackTrace);
      rethrow;
    }
  }

  /// Génère un fichier CSV pour une journée de vente.
  Future<String> exportCSV({
    required String dayName,
    required List<Map<String, dynamic>> transactions,
    required Map<int, List<Map<String, dynamic>>> payments,
    required Map<int, List<Map<String, dynamic>>> items,
  }) async {
    try {
      _log('====================================');
      _log('DÉBUT EXPORT CSV');
      _log('Date : $dayName');
      _log('Transactions : ${transactions.length}');
      _log('Groupes de paiements : ${payments.length}');
      _log('Groupes de produits : ${items.length}');

      final filename = 'VENTES_${_safeFilename(dayName)}';

      _log('Construction du fichier CSV...');

      final csvContent = _buildCSV(
        transactions: transactions,
        payments: payments,
        items: items,
      );

      final csvBytes = Uint8List.fromList(
        utf8.encode(csvContent),
      );

      _log('CSV généré : ${csvBytes.length} octets');
      _log('Enregistrement : $filename.csv');

      final result = await _saveCSVFile(filename, csvBytes);

      if (result == null) {
        _log('Export CSV annulé par utilisateur.');
        return 'CANCELLED';
      }


      _log('Export CSV terminé avec succès.');
      _log('Résultat : $result');
      _log('====================================');

      return result;
    } catch (e, stackTrace) {
      _logError('exportCSV', e, stackTrace);
      rethrow;
    }
  }

  /// Construit le contenu binaire d'un fichier ODS.
  List<int> _buildODS({
    required List<Map<String, dynamic>> transactions,
    required Map<int, List<Map<String, dynamic>>> payments,
    required Map<int, List<Map<String, dynamic>>> items,
  }) {
    final archive = Archive();

    // mimetype (doit être premier, non compressé)
    final mimetypeContent =
        'application/vnd.oasis.opendocument.spreadsheet'.codeUnits;

    archive.addFile(
      ArchiveFile(
        'mimetype',
        mimetypeContent.length,
        mimetypeContent,
      ),
    );

    // content.xml (les 3 feuilles)
    final xmlContent = _buildContentXML(
      transactions,
      payments,
      items,
    );

    final xmlBytes = utf8.encode(xmlContent);

    archive.addFile(
      ArchiveFile(
        'content.xml',
        xmlBytes.length,
        xmlBytes,
      ),
    );

    // META-INF/manifest.xml
    final manifest = _buildManifest();
    final manifestBytes = utf8.encode(manifest);

    archive.addFile(
      ArchiveFile(
        'META-INF/manifest.xml',
        manifestBytes.length,
        manifestBytes,
      ),
    );

    // Compression ZIP
    final encoder = ZipEncoder();
    final output = encoder.encode(archive);

    if (output == null) {
      throw Exception('Échec de la compression ZIP');
    }

    return output;
  }

  /// Construit le XML content.xml avec les 3 feuilles.
  String _buildContentXML(
    List<Map<String, dynamic>> transactions,
    Map<int, List<Map<String, dynamic>>> payments,
    Map<int, List<Map<String, dynamic>>> items,
  ) {
    final transactionRows = transactions.map((t) {
      return '''<table:table-row>
        <table:table-cell office:value-type="string"><text:p>${_xmlEscape(t['reference'] ?? '')}</text:p></table:table-cell>
        <table:table-cell office:value-type="string"><text:p>${_xmlEscape(t['date'] ?? '')}</text:p></table:table-cell>
        <table:table-cell office:value-type="string"><text:p>${_xmlEscape(t['time'] ?? '')}</text:p></table:table-cell>
        <table:table-cell office:value-type="float" office:value="${_centsToDouble(t['total_cents'] ?? 0)}"><text:p>${_formatMoney(t['total_cents'] ?? 0)}</text:p></table:table-cell>
        <table:table-cell office:value-type="string"><text:p>${_xmlEscape(t['status'] ?? '')}</text:p></table:table-cell>
      </table:table-row>''';
    }).join('\n        ');

    final paymentRows = payments.entries.expand((entry) {
      return entry.value.map((pay) {
        return '''<table:table-row>
          <table:table-cell office:value-type="string"><text:p>${_xmlEscape(pay['reference'] ?? '')}</text:p></table:table-cell>
          <table:table-cell office:value-type="string"><text:p>${_xmlEscape(pay['date'] ?? '')}</text:p></table:table-cell>
          <table:table-cell office:value-type="string"><text:p>${_xmlEscape(pay['time'] ?? '')}</text:p></table:table-cell>
          <table:table-cell office:value-type="string"><text:p>${_xmlEscape(pay['method'] ?? '')}</text:p></table:table-cell>
          <table:table-cell office:value-type="float" office:value="${_centsToDouble(pay['amount_cents'] ?? 0)}"><text:p>${_formatMoney(pay['amount_cents'] ?? 0)}</text:p></table:table-cell>
        </table:table-row>''';
      });
    }).join('\n        ');

    final productRows = items.entries.expand((entry) {
      return entry.value.map((item) {
        return '''<table:table-row>
          <table:table-cell office:value-type="string"><text:p>${_xmlEscape(item['reference'] ?? '')}</text:p></table:table-cell>
          <table:table-cell office:value-type="string"><text:p>${_xmlEscape(item['barcode'] ?? '')}</text:p></table:table-cell>
          <table:table-cell office:value-type="string"><text:p>${_xmlEscape(item['product_reference'] ?? '')}</text:p></table:table-cell>
          <table:table-cell office:value-type="string"><text:p>${_xmlEscape(item['product_name'] ?? '')}</text:p></table:table-cell>
          <table:table-cell office:value-type="integer" office:value="${item['quantity'] ?? 0}"><text:p>${item['quantity'] ?? 0}</text:p></table:table-cell>
          <table:table-cell office:value-type="float" office:value="${_centsToDouble(item['unit_price_cents'] ?? 0)}"><text:p>${_formatMoney(item['unit_price_cents'] ?? 0)}</text:p></table:table-cell>
          <table:table-cell office:value-type="float" office:value="${_centsToDouble(item['line_total_cents'] ?? 0)}"><text:p>${_formatMoney(item['line_total_cents'] ?? 0)}</text:p></table:table-cell>
        </table:table-row>''';
      });
    }).join('\n        ');

    return '''<?xml version="1.0" encoding="UTF-8"?>
<office:document-content xmlns:office="urn:oasis:names:tc:opendocument:xmlns:office:1.0"
    xmlns:table="urn:oasis:names:tc:opendocument:xmlns:table:1.0"
    xmlns:style="urn:oasis:names:tc:opendocument:xmlns:style:1.0"
    xmlns:text="urn:oasis:names:tc:opendocument:xmlns:text:1.0"
    office:version="1.2">
  <office:body>
    <office:spreadsheet>
      <office:master-styles/>

      <!-- FEUILLE 1: TRANSACTIONS -->
      <table:table table:name="TRANSACTIONS">
        <table:table-column table:number-columns-repeated="5"/>
        <table:table-row>
          <table:table-cell office:value-type="string"><text:p>Reference transaction</text:p></table:table-cell>
          <table:table-cell office:value-type="string"><text:p>Date</text:p></table:table-cell>
          <table:table-cell office:value-type="string"><text:p>Heure</text:p></table:table-cell>
          <table:table-cell office:value-type="float"><text:p>Montant total</text:p></table:table-cell>
          <table:table-cell office:value-type="string"><text:p>Statut</text:p></table:table-cell>
        </table:table-row>
        $transactionRows
      </table:table>

      <!-- FEUILLE 2: ENCAISSEMENTS -->
      <table:table table:name="ENCAISSEMENTS">
        <table:table-column table:number-columns-repeated="5"/>
        <table:table-row>
          <table:table-cell office:value-type="string"><text:p>Reference transaction</text:p></table:table-cell>
          <table:table-cell office:value-type="string"><text:p>Date</text:p></table:table-cell>
          <table:table-cell office:value-type="string"><text:p>Heure</text:p></table:table-cell>
          <table:table-cell office:value-type="string"><text:p>Moyen de paiement</text:p></table:table-cell>
          <table:table-cell office:value-type="float"><text:p>Montant encaisse</text:p></table:table-cell>
        </table:table-row>
        $paymentRows
      </table:table>

      <!-- FEUILLE 3: PRODUITS_VENDUS -->
      <table:table table:name="PRODUITS_VENDUS">
        <table:table-column table:number-columns-repeated="7"/>
        <table:table-row>
          <table:table-cell office:value-type="string"><text:p>Reference transaction</text:p></table:table-cell>
          <table:table-cell office:value-type="string"><text:p>Code-barres</text:p></table:table-cell>
          <table:table-cell office:value-type="string"><text:p>Reference produit</text:p></table:table-cell>
          <table:table-cell office:value-type="string"><text:p>Designation</text:p></table:table-cell>
          <table:table-cell office:value-type="integer"><text:p>Quantite</text:p></table:table-cell>
          <table:table-cell office:value-type="float"><text:p>Prix unitaire</text:p></table:table-cell>
          <table:table-cell office:value-type="float"><text:p>Montant ligne</text:p></table:table-cell>
        </table:table-row>
        $productRows
      </table:table>

    </office:spreadsheet>
  </office:body>
</office:document-content>''';
  }

  /// Construit le manifest.xml.
  String _buildManifest() {
    return '''<?xml version="1.0" encoding="UTF-8"?>
<manifest:manifest xmlns:manifest="urn:oasis:names:tc:opendocument:xmlns:manifest:1.0" manifest:version="1.2">
  <manifest:file-entry manifest:full-path="/" manifest:version="1.2" manifest:media-type="application/vnd.oasis.opendocument.spreadsheet">
    <manifest:metadata manifest:value-name="MetaInfo"/>
  </manifest:file-entry>
  <manifest:file-entry manifest:full-path="content.xml" manifest:media-type="text/xml"/>
  <manifest:file-entry manifest:full-path="mimetype" manifest:media-type="application/vnd.oasis.opendocument.spreadsheet"/>
  <manifest:file-entry manifest:full-path="META-INF/manifest.xml" manifest:media-type="application/xml"/>
</manifest:manifest>''';
  }

  /// Construit le contenu CSV.
  String _buildCSV({
    required List<Map<String, dynamic>> transactions,
    required Map<int, List<Map<String, dynamic>>> payments,
    required Map<int, List<Map<String, dynamic>>> items,
  }) {
    final buffer = StringBuffer();

    // Transactions
    buffer.writeln('Reference;Date;Heure;Montant total;Statut');

    for (final t in transactions) {
      buffer.writeln(
        '${t['reference']};${t['date']};${t['time']};${_formatMoney(t['total_cents'] ?? 0)};${t['status']}',
      );
    }

    buffer.writeln('');

    // Encaissements
    buffer.writeln(
      'Reference transaction;Date;Heure;Moyen de paiement;Montant encaisse',
    );

    for (final entry in payments.entries) {
      for (final pay in entry.value) {
        buffer.writeln(
          '${pay['reference']};${pay['date']};${pay['time']};${pay['method']};${_formatMoney(pay['amount_cents'] ?? 0)}',
        );
      }
    }

    buffer.writeln('');

    // Produits vendus
    buffer.writeln(
      'Reference transaction;Code-barres;Reference produit;Designation;Quantite;Prix unitaire;Montant ligne',
    );

    for (final entry in items.entries) {
      for (final item in entry.value) {
        buffer.writeln(
          '${item['reference']};${item['barcode']};${item['product_reference']};${item['product_name']};${item['quantity']};${_formatMoney(item['unit_price_cents'] ?? 0)};${_formatMoney(item['line_total_cents'] ?? 0)}',
        );
      }
    }

    return buffer.toString();
  }

  /// Échappe les caractères spéciaux XML.
  String _xmlEscape(String text) {
    return text
        .replaceAll('&', '&amp;')
        .replaceAll('<', '&lt;')
        .replaceAll('>', '&gt;')
        .replaceAll('"', '&quot;')
        .replaceAll("'", '&apos;');
  }

  /// Convertit les centimes en double pour le XML ODS.
  double _centsToDouble(int cents) => cents / 100;

  /// Formate les centimes en monnaie (ex: 1234 -> "12.34").
  String _formatMoney(int cents) {
    final euros = cents / 100;
    return euros.toStringAsFixed(2);
  }

  // ────────────────────────────
  // Sauvegarde de fichier, selon la plateforme
  // ────────────────────────────

  /// Sauvegarde un fichier ODS. Sur le web, `saveFile` est préféré à `saveAs`.
  Future<String?> _saveODSFile(
    String filename,
    List<int> bytes,
  ) {
    if (kIsWeb) {
      _log('Sauvegarde ODS (Web) : saveFile(name, bytes)');
      return FileSaver.instance.saveFile(
        name: filename,
        bytes: Uint8List.fromList(bytes),
      );
    }

    _log('Sauvegarde ODS (Android) : saveAs avec mimeType personnalisé');
    return FileSaver.instance.saveAs(
      name: filename,
      bytes: Uint8List.fromList(bytes),
      ext: 'ods',
      mimeType: MimeType.custom,
      customMimeType: 'application/vnd.oasis.opendocument.spreadsheet',
    );
  }

  /// Sauvegarde un fichier CSV. Sur le web, `saveFile` est préféré à `saveAs`.
  Future<String?> _saveCSVFile(
    String filename,
    List<int> bytes,
  ) {
    if (kIsWeb) {
      _log('Sauvegarde CSV (Web) : saveFile(name, bytes)');
      return FileSaver.instance.saveFile(
        name: filename,
        bytes: Uint8List.fromList(bytes),
      );
    }

    _log('Sauvegarde CSV (Android) : saveAs avec mimeType personnalisé');
    return FileSaver.instance.saveAs(
      name: filename,
      bytes: Uint8List.fromList(bytes),
      ext: 'csv',
      mimeType: MimeType.custom,
      customMimeType: 'text/csv',
    );
  }
}
