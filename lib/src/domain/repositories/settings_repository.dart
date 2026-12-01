import '../models/payment_method.dart';

/// Interface pour la gestion des paramètres.
abstract class SettingsRepository {
  /// Récupère les paramètres.
  Future<Map<String, dynamic>> getSettings();

  /// Sauvegarde les paramètres.
  Future<void> saveSettings(Map<String, dynamic> settings);

  /// Méthodes de paiement configurées.
  Future<List<PaymentMethod>> getPaymentMethods();

  /// Sauvegarde les méthodes de paiement.
  Future<void> savePaymentMethods(List<PaymentMethod> methods);
}
