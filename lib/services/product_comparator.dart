import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../models/user_allergies.dart';
import 'allergy_detector.dart';

const _nutrientKeys = [
  'sugars', 'fat', 'saturated-fat', 'salt', 'energy-kcal', 'sodium',
];
const _nutrientLabels = {
  'sugars': 'Azúcar',
  'fat': 'Grasas totales',
  'saturated-fat': 'Grasas saturadas',
  'salt': 'Sal',
  'energy-kcal': 'Calorías',
  'sodium': 'Sodio',
};

class ProductComparator {
  static Future<AlternativesResult> findAlternatives(
    String productName,
    String barcode,
    List<String> allergensToAvoid, {
    Map<String, dynamic>? originalNutriments,
  }) async {
    try {
      final keywords = _extractKeywords(productName);
      if (keywords.isEmpty) return AlternativesResult.empty();

      final results = await Future.wait(keywords.map(_fetchByKeyword));
      final all = results.expand((r) => r).toList();
      final unique = _removeDuplicates(all);
      final filtered = unique.where((p) => p.barcode != barcode).toList();

      final evaluated = await Future.wait(
        filtered.map((p) => _evaluate(p, allergensToAvoid, originalNutriments)),
      );

      final safe = evaluated.where((p) => p.isSafe).toList()
        ..sort((a, b) => b.score.compareTo(a.score));

      // Inseguros que mejoran nutricionalmente respecto al original
      final healthier = evaluated
          .where((p) => !p.isSafe && p.nutritionImprovement > 0)
          .toList()
        ..sort((a, b) => b.nutritionImprovement.compareTo(a.nutritionImprovement));

      return AlternativesResult(
        safe: safe.take(12).toList(),
        healthier: healthier.take(8).toList(),
      );
    } catch (e) {
      debugPrint('Error buscando alternativas: $e');
      return AlternativesResult.empty();
    }
  }

  static Future<List<AlternativeProduct>> _fetchByKeyword(String keyword) async {
    try {
      final uri = Uri.parse(
        'https://world.openfoodfacts.org/cgi/search.pl'
        '?search_terms=${Uri.encodeComponent(keyword)}'
        '&json=1&page_size=10'
        '&fields=code,product_name,brands,allergens,allergens_from_ingredients,'
        'ingredients_text,traces,image_small_url,nutriscore_grade,nova_group,nutriments',
      );
      final response = await http.get(uri).timeout(const Duration(seconds: 10));
      if (response.statusCode != 200) return [];

      final data = json.decode(response.body);
      final products = (data['products'] as List? ?? []).cast<Map<String, dynamic>>();

      return products
          .where((p) => (p['product_name'] ?? '').toString().isNotEmpty)
          .map((p) => AlternativeProduct(
                barcode: p['code'] ?? '',
                name: p['product_name'] ?? 'Sin nombre',
                brand: p['brands'] ?? '',
                imageUrl: p['image_small_url'],
                nutriscore: p['nutriscore_grade'],
                novaGroup: p['nova_group'],
                isSafe: false,
                score: 0,
                nutritionImprovement: 0,
                nutrientComparison: const {},
                rawProduct: p,
              ))
          .toList();
    } catch (_) {
      return [];
    }
  }

  static Future<AlternativeProduct> _evaluate(
    AlternativeProduct product,
    List<String> allergensToAvoid,
    Map<String, dynamic>? originalNutriments,
  ) async {
    final p = product.rawProduct;

    final productAllergens = <String>[];
    if (p['allergens'] != null) {
      productAllergens.addAll(
          p['allergens'].toString().split(',').map((e) => e.trim()));
    }
    final settings = AllergySettings(selectedAllergies: allergensToAvoid);
    final result = AllergyDetector(settings: settings)
        .checkProduct(p, productAllergens);

    final altNutriments = p['nutriments'] as Map<String, dynamic>? ?? {};
    final comparison = <String, NutrientDiff>{};
    double improvement = 0;

    if (originalNutriments != null) {
      for (final key in _nutrientKeys) {
        final origVal = _nutrient(originalNutriments, key);
        final altVal  = _nutrient(altNutriments, key);
        if (origVal == null || altVal == null) continue;

        final diff = altVal - origVal;
        final pct  = origVal > 0 ? (origVal - altVal) / origVal * 100 : 0.0;
        comparison[key] = NutrientDiff(
          label: _nutrientLabels[key] ?? key,
          original: origVal,
          alternative: altVal,
          diff: diff,
          improvementPct: pct,
        );
        if (pct > 10) improvement += pct;
      }
    }

    return product.copyWith(
      isSafe: result.isSafe,
      score: _score(p, result.isSafe, improvement),
      nutritionImprovement: improvement,
      nutrientComparison: comparison,
    );
  }

  static double? _nutrient(Map<String, dynamic> n, String key) =>
      (n['${key}_100g'] as num?)?.toDouble() ?? (n[key] as num?)?.toDouble();

  static double _score(Map<String, dynamic> p, bool safe, double imp) {
    double s = safe ? 100 : 0;
    s += imp * 0.3;
    if (p['image_small_url'] != null) s += 5;
    switch ((p['nutriscore_grade'] ?? '').toString().toLowerCase()) {
      case 'a': s += 25; break;
      case 'b': s += 18; break;
      case 'c': s += 10; break;
      case 'd': s += 4;  break;
    }
    final nova = int.tryParse(p['nova_group']?.toString() ?? '') ?? 5;
    if (nova == 1)      s += 20;
    else if (nova == 2) s += 12;
    else if (nova == 3) s += 5;
    return s;
  }

  static List<String> _extractKeywords(String name) {
    const stop = {
      'con','sin','de','del','la','el','los','las',
      'and','with','without','the','of','for',
    };
    return name
        .toLowerCase()
        .split(RegExp(r'[\s\-_,]+'))
        .where((w) => w.length > 3 && !stop.contains(w))
        .take(2)
        .toList();
  }

  static List<AlternativeProduct> _removeDuplicates(List<AlternativeProduct> list) {
    final seen = <String>{};
    return list.where((p) => p.barcode.isNotEmpty && seen.add(p.barcode)).toList();
  }
}

// ─── Resultado combinado ──────────────────────────────────────────────────────

class AlternativesResult {
  final List<AlternativeProduct> safe;
  final List<AlternativeProduct> healthier;

  const AlternativesResult({required this.safe, required this.healthier});
  factory AlternativesResult.empty() =>
      const AlternativesResult(safe: [], healthier: []);

  bool get isEmpty => safe.isEmpty && healthier.isEmpty;
}

// ─── Diferencia nutricional ───────────────────────────────────────────────────

class NutrientDiff {
  final String label;
  final double original;
  final double alternative;
  final double diff;
  final double improvementPct; // positivo = alternativa tiene menos

  const NutrientDiff({
    required this.label,
    required this.original,
    required this.alternative,
    required this.diff,
    required this.improvementPct,
  });

  bool get isBetter => diff < -0.5;
  bool get isWorse  => diff > 0.5;
}

// ─── Modelo de producto ───────────────────────────────────────────────────────

class AlternativeProduct {
  final String barcode;
  final String name;
  final String brand;
  final String? imageUrl;
  final bool isSafe;
  final double score;
  final double nutritionImprovement;
  final Map<String, NutrientDiff> nutrientComparison;
  final String? nutriscore;
  final dynamic novaGroup;
  final Map<String, dynamic> rawProduct;

  const AlternativeProduct({
    required this.barcode,
    required this.name,
    required this.brand,
    this.imageUrl,
    required this.isSafe,
    required this.score,
    required this.nutritionImprovement,
    required this.nutrientComparison,
    this.nutriscore,
    this.novaGroup,
    this.rawProduct = const {},
  });

  AlternativeProduct copyWith({
    bool? isSafe,
    double? score,
    double? nutritionImprovement,
    Map<String, NutrientDiff>? nutrientComparison,
  }) =>
      AlternativeProduct(
        barcode: barcode,
        name: name,
        brand: brand,
        imageUrl: imageUrl,
        isSafe: isSafe ?? this.isSafe,
        score: score ?? this.score,
        nutritionImprovement: nutritionImprovement ?? this.nutritionImprovement,
        nutrientComparison: nutrientComparison ?? this.nutrientComparison,
        nutriscore: nutriscore,
        novaGroup: novaGroup,
        rawProduct: rawProduct,
      );
}