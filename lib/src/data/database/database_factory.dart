/// Factory de base de données Sembast.
/// Sur web, utilise databaseFactoryWeb (IndexedDB).
/// Sur mobile, utilise databaseFactoryIo (fichier local).
import 'package:flutter/foundation.dart';
import 'package:sembast/sembast.dart';
import 'package:sembast/sembast_io.dart' as sembast_io_lib;
import 'package:sembast_web/sembast_web.dart' as sembast_web_lib;

/// Retourne la factory de base de données adaptée à la plateforme.
DatabaseFactory get databaseFactory {
  return kIsWeb ?sembast_web_lib.databaseFactoryWeb :sembast_io_lib.databaseFactoryIo;
}
