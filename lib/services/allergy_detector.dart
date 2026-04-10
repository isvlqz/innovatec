import '../models/user_allergies.dart';

class AllergyDetector {
  final AllergySettings settings;

  AllergyDetector({required this.settings});

  DetectionResult checkProduct(
      Map<String, dynamic> product, List<String> productAllergens) {
    final foundAllergens = <String>{};  // Set para evitar duplicados
    final warnings = <String>{};

    // ── Fuente 1: Campo allergens (alérgenos declarados oficialmente) ──
    // Ej: "en:gluten,en:milk"
    _checkFieldAgainstKeywords(
      fieldValue: product['allergens']?.toString(),
      foundAllergens: foundAllergens,
      isConfirmed: true,
    );

    // ── Fuente 2: allergens_from_ingredients (alérgenos detectados de ingredientes) ──
    _checkFieldAgainstKeywords(
      fieldValue: product['allergens_from_ingredients']?.toString(),
      foundAllergens: foundAllergens,
      isConfirmed: true,
    );

    // ── Fuente 3: Lista de alérgenos pasada como parámetro ──
    for (final allergen in productAllergens) {
      for (final userAllergy in settings.selectedAllergies) {
        if (_matchesAllergen(allergen, userAllergy)) {
          foundAllergens.add(userAllergy);
        }
      }
    }

    // ── Fuente 4: ingredients_text — SIEMPRE (no solo en modo estricto) ──
    // Muchos productos en Open Food Facts no tienen el campo allergens
    // bien completado, pero sí tienen la lista de ingredientes.
    final ingredients =
        product['ingredients_text']?.toString().toLowerCase() ?? '';

    if (ingredients.isNotEmpty) {
      for (final userAllergy in settings.selectedAllergies) {
        final keywords = UserAllergies.allergenKeywords[userAllergy] ??
            [userAllergy.toLowerCase()];

        for (final keyword in keywords) {
          if (ingredients.contains(keyword)) {
            if (foundAllergens.contains(userAllergy)) {
              // Ya confirmado, no agregar warning redundante
              break;
            }
            // En modo estricto → se trata como alérgeno confirmado
            // En modo normal → se trata como advertencia
            if (settings.enableStrictMode) {
              foundAllergens.add(userAllergy);
            } else {
              warnings.add('Contiene "$keyword" en ingredientes ($userAllergy)');
            }
            break; // Una coincidencia por alérgeno es suficiente
          }
        }
      }
    }

    // ── Fuente 5: traces — advertencias de "puede contener" ──
    if (settings.enableTraceWarnings) {
      final traces = product['traces']?.toString().toLowerCase() ?? '';
      if (traces.isNotEmpty) {
        for (final userAllergy in settings.selectedAllergies) {
          if (foundAllergens.contains(userAllergy)) continue;

          final keywords = UserAllergies.allergenKeywords[userAllergy] ??
              [userAllergy.toLowerCase()];

          for (final keyword in keywords) {
            if (traces.contains(keyword)) {
              warnings.add('Puede contener trazas de $userAllergy');
              break;
            }
          }
        }
      }
    }

    final foundList = foundAllergens.toList();
    final warningList = warnings.toList();

    return DetectionResult(
      isSafe: foundList.isEmpty,
      foundAllergens: foundList,
      warnings: warningList,
      confidence: _calculateConfidence(foundList, warningList),
      checkedIngredients: ingredients.isNotEmpty,
    );
  }

  // Revisa un campo de texto (allergens, allergens_from_ingredients)
  // contra las alergias del usuario
  void _checkFieldAgainstKeywords({
    required String? fieldValue,
    required Set<String> foundAllergens,
    required bool isConfirmed,
  }) {
    if (fieldValue == null || fieldValue.isEmpty) return;
    final fieldLower = fieldValue.toLowerCase();

    for (final userAllergy in settings.selectedAllergies) {
      if (foundAllergens.contains(userAllergy)) continue;

      final keywords = UserAllergies.allergenKeywords[userAllergy] ??
          [userAllergy.toLowerCase()];

      // También probar con el nombre del alérgeno directamente
      final allTerms = [userAllergy.toLowerCase(), ...keywords];

      for (final term in allTerms) {
        if (fieldLower.contains(term)) {
          if (isConfirmed) {
            foundAllergens.add(userAllergy);
          }
          break;
        }
      }
    }
  }

  String _calculateConfidence(List<String> found, List<String> warnings) {
    if (found.isNotEmpty) return 'ALTO - Contiene alérgenos';
    if (warnings.isNotEmpty) return 'MEDIO - Revisar ingredientes';
    return 'ALTO - Producto seguro';
  }

  bool _matchesAllergen(String productAllergen, String userAllergy) {
    final productLower = productAllergen.toLowerCase();

    // Coincidencia directa con el nombre del alérgeno
    if (productLower.contains(userAllergy.toLowerCase())) return true;

    // Coincidencia con keywords
    final keywords = UserAllergies.allergenKeywords[userAllergy] ?? [];
    for (final keyword in keywords) {
      if (productLower.contains(keyword)) return true;
    }

    return false;
  }
}

class DetectionResult {
  final bool isSafe;
  final List<String> foundAllergens;
  final List<String> warnings;
  final String confidence;
  final bool checkedIngredients;

  DetectionResult({
    required this.isSafe,
    required this.foundAllergens,
    required this.warnings,
    required this.confidence,
    this.checkedIngredients = false,
  });
}