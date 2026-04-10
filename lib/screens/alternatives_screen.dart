import 'package:flutter/material.dart';
import '../services/product_comparator.dart';

class AlternativesScreen extends StatefulWidget {
  final String productName;
  final String barcode;
  final List<String> allergensToAvoid;
  final Map<String, dynamic>? originalProduct; // para comparar nutriments

  const AlternativesScreen({
    super.key,
    required this.productName,
    required this.barcode,
    required this.allergensToAvoid,
    this.originalProduct,
  });

  @override
  State<AlternativesScreen> createState() => _AlternativesScreenState();
}

class _AlternativesScreenState extends State<AlternativesScreen> {
  AlternativesResult? _result;
  bool _isLoading = true;
  String _loadingMessage = 'Buscando alternativas...';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _isLoading = true; _loadingMessage = 'Buscando alternativas...'; });

    Future.delayed(const Duration(seconds: 2), () {
      if (mounted && _isLoading) setState(() => _loadingMessage = 'Verificando alérgenos...');
    });
    Future.delayed(const Duration(seconds: 4), () {
      if (mounted && _isLoading) setState(() => _loadingMessage = 'Comparando valores nutricionales...');
    });

    final nutriments = widget.originalProduct?['nutriments'] as Map<String, dynamic>?;

    final result = await ProductComparator.findAlternatives(
      widget.productName,
      widget.barcode,
      widget.allergensToAvoid,
      originalNutriments: nutriments,
    );

    if (mounted) setState(() { _result = result; _isLoading = false; });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F4F8),
      appBar: AppBar(
        title: const Text('Alternativas'),
        backgroundColor: const Color(0xFF1565C0),
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          if (!_isLoading)
            IconButton(icon: const Icon(Icons.refresh), onPressed: _load),
        ],
      ),
      body: Column(
        children: [
          _buildBanner(),
          Expanded(
            child: _isLoading
                ? _buildLoading()
                : (_result?.isEmpty ?? true)
                    ? _buildEmpty()
                    : _buildContent(),
          ),
        ],
      ),
    );
  }

  // ─── Banner ───────────────────────────────────────────────────────────────

  Widget _buildBanner() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
      decoration: const BoxDecoration(
        color: Color(0xFF1565C0),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(16)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Alternativas para:', style: TextStyle(color: Colors.white70, fontSize: 12)),
          const SizedBox(height: 2),
          Text(widget.productName,
              style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
              maxLines: 1, overflow: TextOverflow.ellipsis),
          if (widget.allergensToAvoid.isNotEmpty) ...[
            const SizedBox(height: 5),
            Row(children: [
              const Icon(Icons.shield, size: 13, color: Colors.greenAccent),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  'Evitando: ${widget.allergensToAvoid.take(4).join(', ')}${widget.allergensToAvoid.length > 4 ? '...' : ''}',
                  style: const TextStyle(color: Colors.greenAccent, fontSize: 11),
                  maxLines: 1, overflow: TextOverflow.ellipsis,
                ),
              ),
            ]),
          ],
        ],
      ),
    );
  }

  // ─── Loading ──────────────────────────────────────────────────────────────

  Widget _buildLoading() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(width: 52, height: 52,
              child: CircularProgressIndicator(strokeWidth: 3, color: Color(0xFF1565C0))),
          const SizedBox(height: 24),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 400),
            child: Text(_loadingMessage, key: ValueKey(_loadingMessage),
                style: const TextStyle(fontSize: 15, color: Color(0xFF455A64),
                    fontWeight: FontWeight.w500)),
          ),
          const SizedBox(height: 6),
          Text('Buscando productos similares en la base de datos',
              style: TextStyle(fontSize: 12, color: Colors.grey.shade500)),
        ],
      ),
    );
  }

  // ─── Empty ────────────────────────────────────────────────────────────────

  Widget _buildEmpty() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(color: Colors.blue.shade50, shape: BoxShape.circle),
              child: Icon(Icons.search_off, size: 64, color: Colors.blue.shade200),
            ),
            const SizedBox(height: 24),
            const Text('Sin resultados encontrados',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1A1A2E))),
            const SizedBox(height: 8),
            Text('No encontramos productos similares en la base de datos.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14, color: Colors.grey.shade600, height: 1.5)),
            const SizedBox(height: 28),
            ElevatedButton.icon(
              onPressed: _load,
              icon: const Icon(Icons.refresh),
              label: const Text('Buscar de nuevo'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1565C0), foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Contenido principal ──────────────────────────────────────────────────

  Widget _buildContent() {
    final safe     = _result!.safe;
    final healthier = _result!.healthier;

    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
      children: [

        // ── Sección: seguros ──
        if (safe.isNotEmpty) ...[
          _sectionHeader(
            icon: Icons.verified,
            color: const Color(0xFF2E7D32),
            title: '✓ Alternativas seguras',
            subtitle: '${safe.length} productos sin tus alérgenos',
            bgColor: const Color(0xFFE8F5E9),
          ),
          ...safe.map((p) => _buildCard(p, showAllergenBadge: false)),
          const SizedBox(height: 16),
        ],

        // ── Sección: menos malos (fallback) ──
        if (healthier.isNotEmpty) ...[
          _sectionHeader(
            icon: Icons.trending_down,
            color: const Color(0xFFE65100),
            title: safe.isEmpty
                ? 'Opciones con mejor nutrición'
                : 'También encontramos',
            subtitle: safe.isEmpty
                ? 'Pueden contener tus alérgenos — úsalos como referencia'
                : '${healthier.length} productos con menos azúcar/grasas (verificar alérgenos)',
            bgColor: const Color(0xFFFFF3E0),
          ),
          if (safe.isEmpty)
            Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFFEBEE),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFEF9A9A)),
              ),
              child: const Row(children: [
                Icon(Icons.warning_amber_rounded, color: Color(0xFFE53935), size: 18),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Estos productos pueden contener tus alérgenos. Revisa siempre la etiqueta antes de consumir.',
                    style: TextStyle(fontSize: 12, color: Color(0xFFB71C1C)),
                  ),
                ),
              ]),
            ),
          ...healthier.map((p) => _buildCard(p, showAllergenBadge: true)),
        ],
      ],
    );
  }

  Widget _sectionHeader({
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
    required Color bgColor,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: TextStyle(fontWeight: FontWeight.bold, color: color, fontSize: 14)),
              Text(subtitle, style: TextStyle(fontSize: 11, color: color.withOpacity(0.8))),
            ],
          ),
        ),
      ]),
    );
  }

  // ─── Card ─────────────────────────────────────────────────────────────────

  Widget _buildCard(AlternativeProduct alt, {required bool showAllergenBadge}) {
    final hasComparison = alt.nutrientComparison.isNotEmpty;

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 5),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      elevation: 1.5,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => _showDetails(alt),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Imagen
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: alt.imageUrl != null
                    ? Image.network(alt.imageUrl!,
                        width: 60, height: 60, fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => _imgPlaceholder())
                    : _imgPlaceholder(),
              ),
              const SizedBox(width: 12),

              // Info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(alt.name,
                        style: const TextStyle(fontWeight: FontWeight.bold,
                            fontSize: 14, color: Color(0xFF1A1A2E)),
                        maxLines: 2, overflow: TextOverflow.ellipsis),
                    if (alt.brand.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(alt.brand,
                          style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                          maxLines: 1, overflow: TextOverflow.ellipsis),
                    ],
                    const SizedBox(height: 6),

                    // Badges
                    Wrap(spacing: 5, runSpacing: 4, children: [
                      if (!showAllergenBadge)
                        _badge('✓ Seguro', const Color(0xFF2E7D32), const Color(0xFFE8F5E9)),
                      if (showAllergenBadge)
                        _badge('⚠ Verificar alérgenos', const Color(0xFFE65100), const Color(0xFFFFF3E0)),
                      if (alt.nutriscore != null) _nutriscoreBadge(alt.nutriscore!),
                      if (alt.novaGroup != null) _novaBadge(alt.novaGroup.toString()),
                    ]),

                    // Mini comparación nutricional (top 3 mejoras)
                    if (hasComparison) ...[
                      const SizedBox(height: 8),
                      _buildMiniComparison(alt.nutrientComparison),
                    ],
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: Colors.grey.shade400, size: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMiniComparison(Map<String, NutrientDiff> comparison) {
    // Mostrar solo nutrientes con diferencia significativa
    final notable = comparison.values
        .where((d) => d.diff.abs() > 0.5)
        .toList()
      ..sort((a, b) => b.improvementPct.abs().compareTo(a.improvementPct.abs()));
    final preview = notable.take(3).toList();
    if (preview.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: preview.map((d) {
        final better = d.isBetter;
        final color = better ? const Color(0xFF2E7D32) : const Color(0xFFE53935);
        final icon = better ? '↓' : '↑';
        final pct = d.improvementPct.abs().toStringAsFixed(0);
        return Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Row(children: [
            Text(icon, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 12)),
            const SizedBox(width: 3),
            Text('${d.label}: ',
                style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
            Text(
              '${d.alternative % 1 == 0 ? d.alternative.toInt() : d.alternative.toStringAsFixed(1)}g',
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: color),
            ),
            Text(' ($icon$pct%)',
                style: TextStyle(fontSize: 10, color: color.withOpacity(0.8))),
          ]),
        );
      }).toList(),
    );
  }

  Widget _imgPlaceholder() => Container(
        width: 60, height: 60,
        decoration: BoxDecoration(
            color: Colors.grey.shade100, borderRadius: BorderRadius.circular(10)),
        child: Icon(Icons.image_outlined, color: Colors.grey.shade400, size: 28),
      );

  Widget _badge(String label, Color text, Color bg) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(8)),
        child: Text(label,
            style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: text)),
      );

  Widget _nutriscoreBadge(String grade) {
    const colors = {
      'a': (Color(0xFF1B5E20), Color(0xFFE8F5E9)),
      'b': (Color(0xFF33691E), Color(0xFFF1F8E9)),
      'c': (Color(0xFFF57F17), Color(0xFFFFFDE7)),
      'd': (Color(0xFFE65100), Color(0xFFFFF3E0)),
      'e': (Color(0xFFB71C1C), Color(0xFFFFEBEE)),
    };
    final pair = colors[grade.toLowerCase()];
    if (pair == null) return const SizedBox.shrink();
    return _badge('Nutri-${grade.toUpperCase()}', pair.$1, pair.$2);
  }

  Widget _novaBadge(String nova) {
    final n = int.tryParse(nova) ?? 4;
    const colors = [
      null,
      (Color(0xFF1B5E20), Color(0xFFE8F5E9)),
      (Color(0xFF33691E), Color(0xFFF1F8E9)),
      (Color(0xFFE65100), Color(0xFFFFF3E0)),
      (Color(0xFFB71C1C), Color(0xFFFFEBEE)),
    ];
    if (n < 1 || n > 4) return const SizedBox.shrink();
    final pair = colors[n]!;
    return _badge('NOVA $nova', pair.$1, pair.$2);
  }

  // ─── Detalle ──────────────────────────────────────────────────────────────

  void _showDetails(AlternativeProduct alt) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.6,
        minChildSize: 0.3,
        maxChildSize: 0.9,
        expand: false,
        builder: (_, ctrl) => SingleChildScrollView(
          controller: ctrl,
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40, height: 4,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(2)),
                ),
              ),

              // Header
              Row(children: [
                if (alt.imageUrl != null)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.network(alt.imageUrl!,
                        width: 72, height: 72, fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const SizedBox()),
                  ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(alt.name,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    if (alt.brand.isNotEmpty)
                      Text(alt.brand,
                          style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
                    Text('Código: ${alt.barcode}',
                        style: TextStyle(color: Colors.grey.shade400, fontSize: 11)),
                  ]),
                ),
              ]),

              const SizedBox(height: 16),

              // Badge seguridad
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: alt.isSafe ? const Color(0xFFE8F5E9) : const Color(0xFFFFF3E0),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                      color: alt.isSafe
                          ? const Color(0xFFA5D6A7)
                          : const Color(0xFFFFCC80)),
                ),
                child: Row(children: [
                  Icon(
                    alt.isSafe ? Icons.verified : Icons.warning_amber_rounded,
                    color: alt.isSafe ? const Color(0xFF2E7D32) : const Color(0xFFE65100),
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      alt.isSafe
                          ? 'Verificado seguro para tu perfil'
                          : 'Puede contener tus alérgenos — revisa la etiqueta',
                      style: TextStyle(
                        color: alt.isSafe
                            ? const Color(0xFF1B5E20)
                            : const Color(0xFFE65100),
                        fontWeight: FontWeight.w500,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ]),
              ),

              // Comparación nutricional completa
              if (alt.nutrientComparison.isNotEmpty) ...[
                const SizedBox(height: 20),
                const Text('Comparación nutricional (por 100g)',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                const SizedBox(height: 4),
                Text('vs. ${widget.productName}',
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade500)),
                const SizedBox(height: 10),
                ...alt.nutrientComparison.values.map(_buildNutrientRow),
              ],

              // Calificaciones
              if (alt.nutriscore != null || alt.novaGroup != null) ...[
                const SizedBox(height: 16),
                const Text('Calificaciones',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                const SizedBox(height: 8),
                Wrap(spacing: 8, children: [
                  if (alt.nutriscore != null) _nutriscoreBadge(alt.nutriscore!),
                  if (alt.novaGroup != null) _novaBadge(alt.novaGroup.toString()),
                ]),
                const SizedBox(height: 4),
                Text(
                  'Nutri-Score: calidad nutricional (A=mejor) · NOVA: procesamiento (1=menos procesado)',
                  style: TextStyle(fontSize: 10, color: Colors.grey.shade500,
                      fontStyle: FontStyle.italic),
                ),
              ],

              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(ctx),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1565C0), foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                  ),
                  child: const Text('Cerrar'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNutrientRow(NutrientDiff d) {
    final color = d.isBetter
        ? const Color(0xFF2E7D32)
        : d.isWorse
            ? const Color(0xFFE53935)
            : Colors.grey.shade600;
    final icon = d.isBetter ? Icons.arrow_downward : d.isWorse ? Icons.arrow_upward : Icons.remove;
    final pct = d.improvementPct.abs().toStringAsFixed(0);

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 3),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: d.isBetter
            ? const Color(0xFFE8F5E9)
            : d.isWorse
                ? const Color(0xFFFFEBEE)
                : Colors.grey.shade50,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 6),
        Expanded(
          child: Text(d.label,
              style: const TextStyle(fontSize: 13, color: Color(0xFF1A1A2E))),
        ),
        // Original → alternativa
        Text(
          '${d.original % 1 == 0 ? d.original.toInt() : d.original.toStringAsFixed(1)}',
          style: TextStyle(fontSize: 12, color: Colors.grey.shade500,
              decoration: TextDecoration.lineThrough),
        ),
        const Text(' → ', style: TextStyle(fontSize: 12, color: Colors.grey)),
        Text(
          '${d.alternative % 1 == 0 ? d.alternative.toInt() : d.alternative.toStringAsFixed(1)}g',
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: color),
        ),
        const SizedBox(width: 6),
        Text(
          d.isBetter ? '-$pct%' : d.isWorse ? '+$pct%' : '=',
          style: TextStyle(fontSize: 11, color: color, fontWeight: FontWeight.bold),
        ),
      ]),
    );
  }
}