import 'dart:async';
import 'dart:io' show Directory;

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sembast/sembast.dart';

import '../../domain/utils/deep_copy.dart';
import 'database_factory.dart';

/// Service de base de données Sembast.
/// Singleton gérant une unique connexion DB et les accès par store.
class AppDatabase {
  AppDatabase._();

  static final AppDatabase instance = AppDatabase._();

  Database? _db;
  static const _dbName = 'gdl_haf';

  /// Ouvre la base de données si ce n'est pas déjà fait.
  Future<Database> open() async {
    if (_db != null) return _db!;

    if (_isWeb) {
      _db = await databaseFactory.openDatabase(_dbName);
    } else {
      final dir = await _getDatabaseDirectory();
      final dbPath = p.join(dir.path, '$_dbName.db');
      _db = await databaseFactory.openDatabase(dbPath);
    }
    return _db!;
  }

  Future<Directory> _getDatabaseDirectory() async {
    return await getApplicationDocumentsDirectory();
  }

  bool get _isWeb => kIsWeb;

  // ─── Stores (intMapStoreFactory / stringMapStoreFactory) ───────────

  final StoreRef<int, Map<String, dynamic>> daysStore =
      intMapStoreFactory.store('days');
  final StoreRef<int, Map<String, dynamic>> productsStore =
      intMapStoreFactory.store('products');
  final StoreRef<String, Map<String, dynamic>> barcodesStore =
      stringMapStoreFactory.store('barcodes');
  final StoreRef<int, Map<String, dynamic>> transactionsStore =
      intMapStoreFactory.store('transactions');
  final StoreRef<int, Map<String, dynamic>> transactionItemsStore =
      intMapStoreFactory.store('transaction_items');
  final StoreRef<int, Map<String, dynamic>> paymentsStore =
      intMapStoreFactory.store('payments');
  final StoreRef<String, Map<String, dynamic>> settingsStore =
      stringMapStoreFactory.store('settings');

  // ─── Helpers CRUD ─────────────────────────────────────

  /// Ajoute un enregistrement. Retourne la clé.
  Future<int> add(StoreRef<int, Map<String, dynamic>> store,
      Map<String, dynamic> record) async {
    final database = await open();
    // Copie fraîche pour éviter les erreurs "read only" sur IndexedDB
    final freshRecord = deepCopyMap(record);
    return store.add(database, freshRecord);
  }

  /// Ajoute un enregistrement avec clé string. Retourne la clé.
  Future<String> addWithStringKey(
      StoreRef<String, Map<String, dynamic>> store,
      Map<String, dynamic> record) async {
    final database = await open();
    final freshRecord = deepCopyMap(record);
    return store.add(database, freshRecord);
  }

  /// Met à jour un enregistrement par clé.
  Future<void> update(StoreRef<int, Map<String, dynamic>> store, int id,
      Map<String, dynamic> record) async {
    final database = await open();
    final freshRecord = deepCopyMap(record);
    await store.record(id).update(database, freshRecord);
  }

  /// Met à jour un enregistrement par clé string.
  Future<void> updateWithStringKey(
      StoreRef<String, Map<String, dynamic>> store,
      String key,
      Map<String, dynamic> record) async {
    final database = await open();
    final freshRecord = deepCopyMap(record);
    await store.record(key).update(database, freshRecord);
  }

  /// Supprime un enregistrement par clé int.
  Future<void> delete(StoreRef<int, Map<String, dynamic>> store, int id) async {
    final database = await open();
    await store.record(id).delete(database);
  }

  /// Supprime un enregistrement par clé string.
  Future<void> deleteWithStringKey(
      StoreRef<String, Map<String, dynamic>> store, String key) async {
    final database = await open();
    await store.record(key).delete(database);
  }

  /// Récupère un enregistrement par clé int.
  /// Retourne une copie profonde pour éviter les erreurs "read only" sur web.
  Future<Map<String, dynamic>?> getById(
      StoreRef<int, Map<String, dynamic>> store, int id) async {
    final database = await open();
    final record = await store.record(id).get(database);
    if (record == null) return null;
    return deepCopyMap(record);
  }

  /// Récupère un enregistrement par clé string.
  /// Retourne une copie profonde pour éviter les erreurs "read only" sur web.
  Future<Map<String, dynamic>?> getByStringKey(
      StoreRef<String, Map<String, dynamic>> store, String key) async {
    final database = await open();
    final record = await store.record(key).get(database);
    if (record == null) return null;
    return deepCopyMap(record);
  }

  /// Liste tous les enregistrements d'un store.
  Future<List<Map<String, dynamic>>> queryAll(
      StoreRef<int, Map<String, dynamic>> store) async {
    final database = await open();
    return _findMapAll(database, store);
  }

  /// Liste tous les enregistrements d'un store avec clé string.
  Future<List<Map<String, dynamic>>> queryAllWithStringKey(
      StoreRef<String, Map<String, dynamic>> store) async {
    final database = await open();
    return _findMapAll(database, store);
  }

  /// Helper common pour queryAll
  Future<List<Map<String, dynamic>>> _findMapAll<K extends Object?>(
      Database database, StoreRef<K, Map<String, dynamic>> store) async {
    final snapshots = await store.find(database);
    return snapshots.map((snap) {
      final map = deepCopyMap(snap.value);
      if (snap.key is int) {
        map['id'] = snap.key as int;
      }
      return map;
    }).toList();
  }

  /// Liste les enregistrements avec filtres.
  Future<List<Map<String, dynamic>>> query(
      StoreRef<int, Map<String, dynamic>> store,
      {Finder? finder}) async {
    final database = await open();
    final snapshots = await store.find(database, finder: finder);
    return snapshots.map((snap) {
      final map = deepCopyMap(snap.value);
      if (snap.key is int) {
        map['id'] = snap.key as int;
      }
      return map;
    }).toList();
  }

  /// Liste les enregistrements avec leurs clés (pour suppression).
  Future<List<RecordSnapshot<int, Map<String, dynamic>>>> querySnapshots(
      StoreRef<int, Map<String, dynamic>> store,
      {Finder? finder}) async {
    final database = await open();
    return store.find(database, finder: finder);
  }

  /// Compte les enregistrements d'un store avec filtres.
  Future<int> count(StoreRef<int, Map<String, dynamic>> store,
      {Finder? finder}) async {
    final database = await open();
    final snapshots = await store.find(database, finder: finder);
    return snapshots.length;
  }

  /// Supprime tous les enregistrements d'un store.
  Future<void> clearStore(StoreRef<int, Map<String, dynamic>> store) async {
    final database = await open();
    final records = await store.find(database);
    for (final record in records) {
      await store.record(record.key).delete(database);
    }
  }

  /// Supprime tous les enregistrements d'un store avec clé string.
  Future<void> clearStoreStringKey(
      StoreRef<String, Map<String, dynamic>> store) async {
    final database = await open();
    final records = await store.find(database);
    for (final record in records) {
      await store.record(record.key).delete(database);
    }
  }
}
