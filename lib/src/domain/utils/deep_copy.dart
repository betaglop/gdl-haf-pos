import 'dart:convert';

/// Utilitaire de copie profonde pour les maps/lists de Sembast.
///
/// Sur web (IndexedDB), Sembast retourne des maps **profondément gelées**
/// via `Object.freeze()`. Cette fonction utilise un round-trip JSON pour
/// produire des maps/lists Dart totalement fraîches et modifiables.
Map<String, dynamic> deepCopyMap(Map<String, dynamic> source) {
  try {
    final jsonStr = jsonEncode(_preprocessMap(source));
    final decoded = jsonDecode(jsonStr);
    if (decoded is Map<String, dynamic>) {
      return decoded;
    }
  } catch (_) {}
  // Fallback : copie manuelle
  final result = <String, dynamic>{};
  for (final entry in source.entries) {
    result[entry.key] = _deepCopyValue(entry.value);
  }
  return result;
}

List<dynamic> deepCopyList(List source) {
  try {
    final jsonStr = jsonEncode(source.map(_preprocessValue).toList());
    final decoded = jsonDecode(jsonStr);
    return decoded is List ? decoded.cast<dynamic>() : List.from(source);
  } catch (_) {
    return List<dynamic>.from(source.map(_deepCopyValue));
  }
}

/// Pré-traite une map pour la rendre JSON-encodable :
/// - DateTime → millisecondsSinceEpoch (int)
/// - Maps imbriqués → maps pré-traités
/// - Lists → lists pré-traitées
Map<String, dynamic> _preprocessMap(Map<String, dynamic> map) {
  final result = <String, dynamic>{};
  for (final entry in map.entries) {
    result[entry.key] = _preprocessValue(entry.value);
  }
  return result;
}

dynamic _preprocessValue(dynamic value) {
  if (value is DateTime) {
    return value.millisecondsSinceEpoch;
  }
  if (value is Map<String, dynamic>) {
    return _preprocessMap(value);
  }
  if (value is List) {
    return value.map(_preprocessValue).toList();
  }
  return value;
}

/// Copie manuelle (fallback si JSON échoue)
dynamic _deepCopyValue(dynamic value) {
  if (value is Map<String, dynamic>) {
    return deepCopyMap(value);
  }
  if (value is List) {
    return deepCopyList(value);
  }
  return value;
}
