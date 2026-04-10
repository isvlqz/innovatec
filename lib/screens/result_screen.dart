import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/user_allergies.dart';
import '../services/allergy_detector.dart';
import '../services/storage_service.dart';
import 'alternatives_screen.dart';

class ResultScreen extends StatelessWidget {
  final Map<String, dynamic> product;
  final DetectionResult result;
  final AllergySettings settings;
  final String? activeProfileName;

  const ResultScreen({
    super.key,
    required this.product,
    required this.result,
    required this.settings,
    this.activeProfileName,
  });

  String get _barcode => product['code'] ?? '';
  String get _nombre => product['product_name'] ?? 'Producto sin nombre';
  String get _marca => product['brands'] ?? 'Marca no especificada';

  List<String> get _ingredientsList {
    final raw = product['ingredients_text']?.toString() ?? '';
    if (raw.isEmpty) return [];
    return raw
        .split(RegExp(r'[,;]'))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
  }

  bool get _isSafe => result.isSafe && result.warnings.isEmpty;
  bool get _hasWarnings => result.isSafe && result.warnings.isNotEmpty;
  bool get _isDangerous => !result.isSafe;

  // Calcula el peor nivel nutricional del producto
  _NutrientLevel get _worstNutrientLevel {
    final nutriments = product['nutriments'] as Map<String, dynamic>?;
    if (nutriments == null) return _NutrientLevel.low;
    var worst = _NutrientLevel.low;
    for (final entry in ResultScreen._thresholds.entries) {
      final value = (nutriments['${entry.key}_100g'] as num?)?.toDouble()
                 ?? (nutriments[entry.key] as num?)?.toDouble();
      if (value == null) continue;
      final warn = entry.value['warn'] as double;
      final high = entry.value['high'] as double;
      final level = value >= high ? _NutrientLevel.high
                  : value >= warn ? _NutrientLevel.medium
                                  : _NutrientLevel.low;
      if (level.index > worst.index) worst = level;
    }
    return worst;
  }

  // Si no hay alérgenos pero hay nutrientes altos, el header refleja eso
  bool get _isNutritionWarning =>
      _isSafe && _worstNutrientLevel == _NutrientLevel.medium;
  bool get _isNutritionDanger =>
      _isSafe && _worstNutrientLevel == _NutrientLevel.high;

  Color get _statusColor {
    if (_isDangerous) return const Color(0xFFE53935);
    if (_hasWarnings || _isNutritionDanger) return const Color(0xFFE53935);
    if (_isNutritionWarning) return const Color(0xFFFB8C00);
    return const Color(0xFF2E7D32);
  }

  Color get _headerStart {
    if (_isDangerous) return const Color(0xFFB71C1C);
    if (_hasWarnings || _isNutritionDanger) return const Color(0xFFB71C1C);
    if (_isNutritionWarning) return const Color(0xFFE65100);
    return const Color(0xFF1B5E20);
  }

  Color get _headerEnd {
    if (_isDangerous) return const Color(0xFFE53935);
    if (_hasWarnings || _isNutritionDanger) return const Color(0xFFE53935);
    if (_isNutritionWarning) return const Color(0xFFFB8C00);
    return const Color(0xFF43A047);
  }

  String get _statusLabel {
    if (_isDangerous) return '¡NO APTO PARA TI!';
    if (_hasWarnings) return 'REVISAR CON CUIDADO';
    if (_isNutritionDanger) return '¡ALTO EN NUTRIENTES!';
    if (_isNutritionWarning) return 'REVISAR NUTRICIÓN';
    return '¡PRODUCTO SEGURO!';
  }

  IconData get _statusIcon {
    if (_isDangerous) return Icons.dangerous_rounded;
    if (_hasWarnings || _isNutritionDanger) return Icons.dangerous_rounded;
    if (_isNutritionWarning) return Icons.warning_amber_rounded;
    return Icons.verified_rounded;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F4F8),
      body: SafeArea(
        child: Column(
          children: [
            // ── Header con gradiente ──
            _buildHeader(context),

            // ── Contenido scrollable ──
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                child: Column(
                  children: [
                    // Card principal
                    _buildMainCard(),
                    const SizedBox(height: 12),

                    // Alérgenos detectados
                    if (result.foundAllergens.isNotEmpty)
                      _buildAllergenCard(),

                    // Advertencias
                    if (result.warnings.isNotEmpty)
                      _buildWarningsCard(),

                    // Seguro sin advertencias
                    if (_isSafe)
                      _buildSafeCard(),

                    const SizedBox(height: 12),

                    // Ingredientes
                    if (_ingredientsList.isNotEmpty)
                      _buildIngredientsCard(),

                    const SizedBox(height: 12),

                    // Semáforo nutricional
                    _buildNutritionCard(),

                    const SizedBox(height: 12),

                    // Fuentes revisadas
                    _buildSourcesCard(),

                    const SizedBox(height: 20),

                    // Botones de acción
                    _buildActions(context),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Header ────────────────────────────────────────────────────────────────

  Widget _buildHeader(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_headerStart, _headerEnd],
        ),
      ),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
      child: Column(
        children: [
          // Barra superior: logo + título + cerrar
          Row(
            children: [
              // Logo
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                padding: const EdgeInsets.all(6),
                child: CustomPaint(
                  painter: _LogoPainter(),
                ),
              ),
              const SizedBox(width: 10),
              const Text(
                'Escáner de Alérgenos',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.3,
                ),
              ),
              const Spacer(),
              // Botón cerrar
              GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.close, color: Colors.white, size: 20),
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),

          // Icono de estado grande
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.15),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white.withOpacity(0.4), width: 2),
            ),
            child: Icon(_statusIcon, color: Colors.white, size: 40),
          ),

          const SizedBox(height: 12),

          // Etiqueta de estado
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white.withOpacity(0.4)),
            ),
            child: Text(
              _statusLabel,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 15,
                letterSpacing: 0.5,
              ),
            ),
          ),

          // Perfil activo
          if (activeProfileName != null) ...[
            const SizedBox(height: 8),
            Text(
              'Perfil: $activeProfileName',
              style: TextStyle(
                color: Colors.white.withOpacity(0.8),
                fontSize: 12,
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ─── Card principal (nombre, código, marca) ────────────────────────────────

  Widget _buildMainCard() {
    return Container(
      margin: const EdgeInsets.only(top: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _nombre,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1A1A2E),
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              const Icon(Icons.qr_code, size: 14, color: Colors.grey),
              const SizedBox(width: 4),
              Text(
                'Código: $_barcode',
                style: const TextStyle(color: Colors.grey, fontSize: 13),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Row(
            children: [
              const Icon(Icons.business, size: 14, color: Colors.grey),
              const SizedBox(width: 4),
              Text(
                'Marca: $_marca',
                style: const TextStyle(color: Colors.grey, fontSize: 13),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ─── Card de alérgenos ─────────────────────────────────────────────────────

  Widget _buildAllergenCard() {
    return Container(
      margin: const EdgeInsets.only(top: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFFFCDD2), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.red.withOpacity(0.08),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header rojo
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: const BoxDecoration(
              color: Color(0xFFFFEBEE),
              borderRadius: BorderRadius.vertical(top: Radius.circular(14)),
            ),
            child: Row(
              children: [
                const Icon(Icons.warning_amber_rounded,
                    color: Color(0xFFE53935), size: 20),
                const SizedBox(width: 8),
                const Text(
                  'ALÉRGENOS DETECTADOS:',
                  style: TextStyle(
                    color: Color(0xFFE53935),
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                    letterSpacing: 0.5,
                  ),
                ),
              ],
            ),
          ),

          // Lista de alérgenos
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '• Contiene:',
                  style: TextStyle(
                    color: Color(0xFF5D4037),
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: result.foundAllergens.map((allergen) {
                    return Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFEBEE),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: const Color(0xFFEF9A9A)),
                      ),
                      child: Text(
                        allergen,
                        style: const TextStyle(
                          color: Color(0xFFB71C1C),
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ─── Card de advertencias ──────────────────────────────────────────────────

  Widget _buildWarningsCard() {
    return Container(
      margin: const EdgeInsets.only(top: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFFFE0B2), width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: const BoxDecoration(
              color: Color(0xFFFFF3E0),
              borderRadius: BorderRadius.vertical(top: Radius.circular(14)),
            ),
            child: Row(
              children: [
                const Icon(Icons.info_outline,
                    color: Color(0xFFFB8C00), size: 20),
                const SizedBox(width: 8),
                const Text(
                  'ADVERTENCIAS:',
                  style: TextStyle(
                    color: Color(0xFFFB8C00),
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                    letterSpacing: 0.5,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: result.warnings
                  .map((w) => Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('• ',
                                style: TextStyle(
                                    color: Color(0xFFFB8C00),
                                    fontWeight: FontWeight.bold)),
                            Expanded(
                              child: Text(
                                w,
                                style: const TextStyle(
                                    color: Color(0xFF5D4037), fontSize: 13),
                              ),
                            ),
                          ],
                        ),
                      ))
                  .toList(),
            ),
          ),
        ],
      ),
    );
  }

  // ─── Card producto seguro ──────────────────────────────────────────────────

  Widget _buildSafeCard() {
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _isNutritionDanger
            ? const Color(0xFFFFEBEE)
            : _isNutritionWarning
                ? const Color(0xFFFFF3E0)
                : const Color(0xFFE8F5E9),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: _isNutritionDanger
              ? const Color(0xFFEF9A9A)
              : _isNutritionWarning
                  ? const Color(0xFFFFCC80)
                  : const Color(0xFFA5D6A7),
          width: 1.5,
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: _isNutritionDanger
                  ? const Color(0xFFE53935)
                  : _isNutritionWarning
                      ? const Color(0xFFFB8C00)
                      : const Color(0xFF2E7D32),
              shape: BoxShape.circle,
            ),
            child: Icon(
              _isNutritionDanger || _isNutritionWarning
                  ? Icons.warning_amber_rounded
                  : Icons.check,
              color: Colors.white,
              size: 22,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _isNutritionDanger
                      ? 'Sin alérgenos, pero alto en nutrientes'
                      : _isNutritionWarning
                          ? 'Sin alérgenos, revisar nutrición'
                          : 'Sin alérgenos detectados',
                  style: TextStyle(
                    color: _isNutritionDanger
                        ? const Color(0xFFB71C1C)
                        : _isNutritionWarning
                            ? const Color(0xFFE65100)
                            : const Color(0xFF1B5E20),
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _isNutritionDanger
                      ? 'Revisa el semáforo nutricional abajo.'
                      : _isNutritionWarning
                          ? 'Algunos valores nutricionales son elevados.'
                          : 'Este producto es seguro según tu perfil.',
                  style: TextStyle(
                    color: _isNutritionDanger
                        ? const Color(0xFFE53935)
                        : _isNutritionWarning
                            ? const Color(0xFFFB8C00)
                            : const Color(0xFF388E3C),
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ─── Card de ingredientes ──────────────────────────────────────────────────

  Widget _buildIngredientsCard() {
    final preview = _ingredientsList.take(5).toList();
    final hasMore = _ingredientsList.length > 5;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.receipt_long, size: 18, color: Color(0xFF1565C0)),
              SizedBox(width: 8),
              Text(
                'Ingredientes:',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                  color: Color(0xFF1A1A2E),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ...preview.map((ing) {
            // Resaltar ingrediente si coincide con un alérgeno
            final isAllergen = result.foundAllergens.any((a) {
              final keywords = UserAllergies.allergenKeywords[a] ?? [a.toLowerCase()];
              return keywords.any((k) => ing.toLowerCase().contains(k));
            });

            return Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    isAllergen ? Icons.circle : Icons.circle_outlined,
                    size: 8,
                    color: isAllergen
                        ? const Color(0xFFE53935)
                        : const Color(0xFF90A4AE),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      ing,
                      style: TextStyle(
                        fontSize: 13,
                        color: isAllergen
                            ? const Color(0xFFB71C1C)
                            : const Color(0xFF455A64),
                        fontWeight: isAllergen
                            ? FontWeight.bold
                            : FontWeight.normal,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
          if (hasMore)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                '... y ${_ingredientsList.length - 5} más ingredientes',
                style: const TextStyle(
                    color: Color(0xFF90A4AE), fontSize: 12),
              ),
            ),
        ],
      ),
    );
  }

  // ─── Card fuentes revisadas ────────────────────────────────────────────────

  // ─── Semáforo nutricional ──────────────────────────────────────────────────

  // Umbrales por 100g (basados en etiquetado europeo / OMS)
  static const _thresholds = {
    'sugars':          {'warn': 10.0, 'high': 22.5, 'unit': 'g',   'label': 'Azúcar'},
    'saturated-fat':   {'warn': 3.0,  'high': 5.0,  'unit': 'g',   'label': 'Grasas saturadas'},
    'salt':            {'warn': 0.75, 'high': 1.5,  'unit': 'g',   'label': 'Sal'},
    'energy-kcal':     {'warn': 300.0,'high': 450.0,'unit': 'kcal','label': 'Calorías'},
    'fat':             {'warn': 10.0, 'high': 20.0, 'unit': 'g',   'label': 'Grasas totales'},
    'sodium':          {'warn': 0.3,  'high': 0.6,  'unit': 'g',   'label': 'Sodio'},
  };

  Widget _buildNutritionCard() {
    final nutriments = product['nutriments'] as Map<String, dynamic>?;

    // Si no hay datos nutricionales
    if (nutriments == null || nutriments.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 8, offset: const Offset(0, 3))],
        ),
        child: Row(
          children: [
            Icon(Icons.info_outline, color: Colors.grey.shade400, size: 20),
            const SizedBox(width: 10),
            Text('Sin datos nutricionales disponibles',
                style: TextStyle(color: Colors.grey.shade500, fontSize: 13)),
          ],
        ),
      );
    }

    // Construir filas de nutrientes
    final rows = <_NutrientRow>[];
    for (final key in _thresholds.keys) {
      final info = _thresholds[key]!;
      // Open Food Facts usa key_100g
      final value = (nutriments['${key}_100g'] as num?)?.toDouble()
                 ?? (nutriments[key] as num?)?.toDouble();
      if (value == null) continue;

      final warn = info['warn'] as double;
      final high = info['high'] as double;
      final level = value >= high ? _NutrientLevel.high
                  : value >= warn ? _NutrientLevel.medium
                                  : _NutrientLevel.low;
      rows.add(_NutrientRow(
        label: info['label'] as String,
        value: value,
        unit: info['unit'] as String,
        level: level,
        warnThreshold: warn,
        highThreshold: high,
      ));
    }

    if (rows.isEmpty) return const SizedBox.shrink();

    // Nivel general de la card
    final worstLevel = rows.fold<_NutrientLevel>(
      _NutrientLevel.low,
      (prev, r) => r.level.index > prev.index ? r.level : prev,
    );

    final headerColor = worstLevel == _NutrientLevel.high
        ? const Color(0xFFFFEBEE)
        : worstLevel == _NutrientLevel.medium
            ? const Color(0xFFFFF3E0)
            : const Color(0xFFE8F5E9);
    final headerIconColor = worstLevel == _NutrientLevel.high
        ? const Color(0xFFE53935)
        : worstLevel == _NutrientLevel.medium
            ? const Color(0xFFFB8C00)
            : const Color(0xFF43A047);
    final headerTitle = worstLevel == _NutrientLevel.high
        ? 'Alto contenido en algunos nutrientes'
        : worstLevel == _NutrientLevel.medium
            ? 'Consumir con moderación'
            : 'Valores nutricionales aceptables';

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 8, offset: const Offset(0, 3))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: headerColor,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
            ),
            child: Row(
              children: [
                Icon(Icons.monitor_heart_outlined, color: headerIconColor, size: 20),
                const SizedBox(width: 8),
                Text(
                  'SEMÁFORO NUTRICIONAL',
                  style: TextStyle(
                    color: headerIconColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                    letterSpacing: 0.5,
                  ),
                ),
                const Spacer(),
                Text(
                  'por 100g',
                  style: TextStyle(color: headerIconColor.withOpacity(0.7), fontSize: 11),
                ),
              ],
            ),
          ),

          // Sub-título resumen
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
            child: Text(
              headerTitle,
              style: TextStyle(
                fontSize: 12,
                color: headerIconColor,
                fontStyle: FontStyle.italic,
              ),
            ),
          ),

          // Filas de nutrientes
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 14),
            child: Column(
              children: rows.map((r) => _buildNutrientRow(r)).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNutrientRow(_NutrientRow row) {
    final Color color;
    final Color bgColor;
    final IconData icon;
    final String levelLabel;

    switch (row.level) {
      case _NutrientLevel.high:
        color = const Color(0xFFE53935);
        bgColor = const Color(0xFFFFEBEE);
        icon = Icons.circle;
        levelLabel = 'ALTO';
        break;
      case _NutrientLevel.medium:
        color = const Color(0xFFFB8C00);
        bgColor = const Color(0xFFFFF3E0);
        icon = Icons.circle;
        levelLabel = 'MEDIO';
        break;
      case _NutrientLevel.low:
        color = const Color(0xFF43A047);
        bgColor = const Color(0xFFE8F5E9);
        icon = Icons.circle;
        levelLabel = 'BAJO';
        break;
    }

    // Porcentaje para la barra (relativo al umbral alto)
    final barPercent = (row.value / (row.highThreshold * 1.5)).clamp(0.0, 1.0);

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 10, color: color),
              const SizedBox(width: 8),
              Text(
                row.label,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: Color(0xFF1A1A2E),
                ),
              ),
              const Spacer(),
              Text(
                '${row.value % 1 == 0 ? row.value.toInt() : row.value.toStringAsFixed(1)} ${row.unit}',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  levelLabel,
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                    color: color,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          // Barra de progreso
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: barPercent,
              minHeight: 5,
              backgroundColor: color.withOpacity(0.15),
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
        ],
      ),
    );
  }

  // ─── Semáforo nutricional ──────────────────────────────────────────────────

  Widget _buildSourcesCard() {
    final allergenCount = settings.selectedAllergies.length;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF5F5F5),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                'Fuentes revisadas:',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey,
                  letterSpacing: 0.5,
                ),
              ),
              const Spacer(),
              // Badge: cuántos alérgenos tiene el perfil
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: allergenCount == 0
                      ? Colors.orange.shade100
                      : Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: allergenCount == 0
                        ? Colors.orange.shade300
                        : Colors.blue.shade200,
                  ),
                ),
                child: Text(
                  allergenCount == 0
                      ? '⚠️ Perfil sin alérgenos'
                      : '$allergenCount alérgenos en perfil',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: allergenCount == 0
                        ? Colors.orange.shade800
                        : Colors.blue.shade700,
                  ),
                ),
              ),
            ],
          ),
          if (allergenCount == 0) ...[
            const SizedBox(height: 6),
            Text(
              'Ve a Perfil y configura tus alérgenos para obtener alertas.',
              style: TextStyle(fontSize: 11, color: Colors.orange.shade700),
            ),
          ],
          const SizedBox(height: 6),
          _sourceRow('Etiqueta de alérgenos', true),
          _sourceRow('Lista de ingredientes', result.checkedIngredients),
          _sourceRow('Trazas declaradas', settings.enableTraceWarnings),
        ],
      ),
    );
  }

  Widget _sourceRow(String label, bool active) {
    return Padding(
      padding: const EdgeInsets.only(top: 3),
      child: Row(
        children: [
          Icon(
            active ? Icons.check_circle : Icons.radio_button_unchecked,
            size: 14,
            color: active ? const Color(0xFF43A047) : Colors.grey,
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: active ? const Color(0xFF1A1A2E) : Colors.grey,
            ),
          ),
        ],
      ),
    );
  }

  // ─── Botones de acción ─────────────────────────────────────────────────────

  Widget _buildActions(BuildContext context) {
    return Column(
      children: [
        // Botón principal: Escanear otro
        SizedBox(
          width: double.infinity,
          height: 52,
          child: ElevatedButton(
            onPressed: () => Navigator.pop(context),
            style: ElevatedButton.styleFrom(
              backgroundColor: _statusColor,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(26),
              ),
              elevation: 0,
            ),
            child: const Text(
              'Escanear otro',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.5,
              ),
            ),
          ),
        ),

        const SizedBox(height: 10),

        // Botones secundarios
        Row(
          children: [
            // Ver alternativas
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => AlternativesScreen(
                        productName: _nombre,
                        barcode: _barcode,
                        allergensToAvoid: settings.selectedAllergies,
                        originalProduct: product,
                      ),
                    ),
                  );
                },
                icon: const Icon(Icons.swap_horiz, size: 16),
                label: const Text('Alternativas'),
                style: OutlinedButton.styleFrom(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
              ),
            ),

            const SizedBox(width: 10),

            // Guardar favorito (solo si es seguro)
            if (result.isSafe)
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () async {
                    await StorageService.saveFavorite({
                      'barcode': _barcode,
                      'productName': _nombre,
                      'brands': _marca,
                      'isSafe': true,
                      'ingredients': product['ingredients_text'],
                    });
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('⭐ Guardado en favoritos'),
                          backgroundColor: Color(0xFF2E7D32),
                          duration: Duration(seconds: 2),
                        ),
                      );
                    }
                  },
                  icon: const Icon(Icons.star_border, size: 16),
                  label: const Text('Favorito'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF2E7D32),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

// ─── Painter del logo personalizado ───────────────────────────────────────────

class _LogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paintBlue = Paint()
      ..color = const Color(0xFF29B6F6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.1
      ..strokeCap = StrokeCap.round;

    final paintGreen = Paint()
      ..color = const Color(0xFF66BB6A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.1
      ..strokeCap = StrokeCap.round;

    final w = size.width;
    final h = size.height;
    final r = w * 0.18; // radio de esquinas
    final corner = w * 0.28; // longitud de cada esquina

    // ── Esquinas del marco (azul top-left, top-right; verde bottom-left, bottom-right)
    // Top-left (azul)
    canvas.drawLine(Offset(0, corner), Offset(0, r), paintBlue);
    canvas.drawLine(Offset(r, 0), Offset(corner, 0), paintBlue);

    // Top-right (verde)
    canvas.drawLine(Offset(w - corner, 0), Offset(w - r, 0), paintGreen);
    canvas.drawLine(Offset(w, r), Offset(w, corner), paintGreen);

    // Bottom-left (verde)
    canvas.drawLine(Offset(0, h - corner), Offset(0, h - r), paintGreen);
    canvas.drawLine(Offset(r, h), Offset(corner, h), paintGreen);

    // Bottom-right (azul)
    canvas.drawLine(Offset(w - corner, h), Offset(w - r, h), paintBlue);
    canvas.drawLine(Offset(w, h - r), Offset(w, h - corner), paintBlue);

    // ── QR dots (azul) ──
    final dotPaint = Paint()
      ..color = const Color(0xFF29B6F6)
      ..style = PaintingStyle.fill;

    final dotR = w * 0.07;
    final positions = [
      Offset(w * 0.28, h * 0.32),
      Offset(w * 0.50, h * 0.32),
      Offset(w * 0.28, h * 0.50),
      Offset(w * 0.50, h * 0.58),
      Offset(w * 0.72, h * 0.50),
    ];
    for (final p in positions) {
      canvas.drawCircle(p, dotR, dotPaint);
    }

    // ── Check verde ──
    final checkPaint = Paint()
      ..color = const Color(0xFF66BB6A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.12
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final path = Path()
      ..moveTo(w * 0.32, h * 0.55)
      ..lineTo(w * 0.48, h * 0.70)
      ..lineTo(w * 0.72, h * 0.38);
    canvas.drawPath(path, checkPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ─── Clases helper para semáforo nutricional ───────────────────────────────

enum _NutrientLevel { low, medium, high }

class _NutrientRow {
  final String label;
  final double value;
  final String unit;
  final _NutrientLevel level;
  final double warnThreshold;
  final double highThreshold;

  const _NutrientRow({
    required this.label,
    required this.value,
    required this.unit,
    required this.level,
    required this.warnThreshold,
    required this.highThreshold,
  });
}