import 'dart:convert';

import 'package:sembast/sembast.dart';

import '../../domain/models/payment_method.dart';
import '../../domain/repositories/settings_repository.dart';
import '../../domain/utils/deep_copy.dart';
import '../database/app_database.dart';

/// Implémentation Sembast des paramètres.
class SettingsRepositoryImpl implements SettingsRepository {
  final AppDatabase db = AppDatabase.instance;

  @override
  Future<Map<String, dynamic>> getSettings() async {
    final record = await db.getByStringKey(db.settingsStore, 'main');
    if (record == null) {
      return {'paymentMethodsJson': '[]'};
    }
    final copy = deepCopyMap(record);
    return {
      'paymentMethodsJson': copy['paymentMethodsJson'] as String,
    };
  }

  @override
  Future<void> saveSettings(Map<String, dynamic> settings) async {
    final paymentMethodsJson = settings['paymentMethodsJson'] as String? ?? '[]';
    final record = {
      'paymentMethodsJson': paymentMethodsJson,
    };
    // Insert or update
    final existing = await db.getByStringKey(db.settingsStore, 'main');
    if (existing != null) {
      await db.updateWithStringKey(db.settingsStore, 'main', record);
    } else {
      await db.addWithStringKey(db.settingsStore, record);
    }
  }

  @override
  Future<List<PaymentMethod>> getPaymentMethods() async {
    final settings = await getSettings();
    try {
      final list = jsonDecode(settings['paymentMethodsJson'] as String) as List;
      if (list.isEmpty) return _defaultMethods();
      return list.map((m) => PaymentMethod.fromMap(m as Map<String, dynamic>)).toList();
    } catch (_) {
      return _defaultMethods();
    }
  }

  List<PaymentMethod> _defaultMethods() {
    return [
      PaymentMethod(id: 'cash', label: 'Espèces', enabled: true),
      PaymentMethod(id: 'card', label: 'Carte bancaire', enabled: true),
      PaymentMethod(id: 'check', label: 'Chèque', enabled: true),
      PaymentMethod(id: 'other', label: 'Autre', enabled: true),
    ];
  }

  @override
  Future<void> savePaymentMethods(List<PaymentMethod> methods) async {
    final jsonList = methods.map((m) => m.toMap()).toList();
    final jsonStr = jsonEncode(jsonList);
    await saveSettings({'paymentMethodsJson': jsonStr});
  }
}
