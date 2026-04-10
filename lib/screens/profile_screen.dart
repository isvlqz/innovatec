import 'package:flutter/material.dart';
import 'package:allergy_scanner/services/storage_service.dart';
import 'package:allergy_scanner/models/user_allergies.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late AllergySettings _settings;
  late List<String> _selectedAllergies;
  bool _strictMode = false;
  bool _traceWarnings = true;

  // Categorías expandidas en la UI
  final Set<String> _expandedCategories = {};

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  void _loadSettings() {
    _settings = StorageService.getAllergies();
    _selectedAllergies = List.from(_settings.selectedAllergies);
    _strictMode = _settings.enableStrictMode;
    _traceWarnings = _settings.enableTraceWarnings;
  }

  int get _totalSelected => _selectedAllergies.length;

  // Cuántos alérgenos de una categoría están seleccionados
  int _countSelected(List<String> allergens) =>
      allergens.where((a) => _selectedAllergies.contains(a)).length;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mis Alergias'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        actions: [
          // Contador total
          Center(
            child: Container(
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: _totalSelected > 0 ? Colors.red : Colors.white24,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '$_totalSelected seleccionadas',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          TextButton(
            onPressed: _saveSettings,
            child: const Text(
              'Guardar',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // ── Panel de configuración ──
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            color: Colors.blue.shade50,
            child: Column(
              children: [
                SwitchListTile(
                  dense: true,
                  title: const Text('Modo estricto'),
                  subtitle: const Text(
                    'Detecta alérgenos también en la lista de ingredientes (más seguro)',
                  ),
                  value: _strictMode,
                  onChanged: (value) => setState(() => _strictMode = value),
                ),
                SwitchListTile(
                  dense: true,
                  title: const Text('Advertencias de trazas'),
                  subtitle: const Text(
                    'Avisar cuando el producto "puede contener" tu alérgeno',
                  ),
                  value: _traceWarnings,
                  onChanged: (value) =>
                      setState(() => _traceWarnings = value),
                ),
              ],
            ),
          ),

          // ── Barra de búsqueda ──
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Buscar alérgeno...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 10),
              ),
              onChanged: (query) {
                if (query.isNotEmpty) {
                  // Expandir todas las categorías que tengan resultados
                  setState(() {
                    _expandedCategories.addAll(
                      UserAllergies.categories.keys.where((cat) =>
                          UserAllergies.categories[cat]!.any((a) =>
                              a.toLowerCase().contains(query.toLowerCase()))),
                    );
                  });
                }
              },
            ),
          ),

          // ── Lista por categorías ──
          Expanded(
            child: ListView(
              padding: const EdgeInsets.only(bottom: 16),
              children: UserAllergies.categories.entries.map((entry) {
                final category = entry.key;
                final allergens = entry.value;
                final selectedCount = _countSelected(allergens);
                final isExpanded = _expandedCategories.contains(category);

                return Card(
                  margin: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                  elevation: selectedCount > 0 ? 3 : 1,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                    side: selectedCount > 0
                        ? BorderSide(color: Colors.red.shade300, width: 1.5)
                        : BorderSide.none,
                  ),
                  child: ExpansionTile(
                    key: PageStorageKey(category),
                    initiallyExpanded: isExpanded,
                    onExpansionChanged: (expanded) {
                      setState(() {
                        if (expanded) {
                          _expandedCategories.add(category);
                        } else {
                          _expandedCategories.remove(category);
                        }
                      });
                    },
                    leading: Text(
                      category.split(' ').first, // emoji
                      style: const TextStyle(fontSize: 24),
                    ),
                    title: Text(
                      category.split(' ').skip(1).join(' '), // nombre sin emoji
                      style: TextStyle(
                        fontWeight: selectedCount > 0
                            ? FontWeight.bold
                            : FontWeight.normal,
                      ),
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (selectedCount > 0)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.red,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              '$selectedCount',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        const SizedBox(width: 4),
                        Icon(
                          isExpanded
                              ? Icons.expand_less
                              : Icons.expand_more,
                        ),
                      ],
                    ),
                    children: [
                      // Botón seleccionar/deseleccionar toda la categoría
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 4,
                        ),
                        child: Row(
                          children: [
                            TextButton.icon(
                              onPressed: () => _selectAll(allergens),
                              icon: const Icon(Icons.select_all, size: 16),
                              label: const Text('Todos'),
                              style: TextButton.styleFrom(
                                foregroundColor: Colors.blue,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                ),
                              ),
                            ),
                            TextButton.icon(
                              onPressed: () => _deselectAll(allergens),
                              icon: const Icon(Icons.deselect, size: 16),
                              label: const Text('Ninguno'),
                              style: TextButton.styleFrom(
                                foregroundColor: Colors.grey,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Divider(height: 1),
                      // Lista de alérgenos de la categoría
                      ...allergens.map((allergy) {
                        final isSelected =
                            _selectedAllergies.contains(allergy);
                        return CheckboxListTile(
                          dense: true,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                          ),
                          title: Text(
                            allergy,
                            style: TextStyle(
                              fontSize: 14,
                              color: isSelected ? Colors.red : Colors.black87,
                              fontWeight: isSelected
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                            ),
                          ),
                          subtitle: isSelected
                              ? Text(
                                  _getKeywordPreview(allergy),
                                  style: const TextStyle(fontSize: 11),
                                )
                              : null,
                          value: isSelected,
                          activeColor: Colors.red,
                          onChanged: (value) {
                            setState(() {
                              if (value == true) {
                                _selectedAllergies.add(allergy);
                              } else {
                                _selectedAllergies.remove(allergy);
                              }
                            });
                          },
                        );
                      }),
                      const SizedBox(height: 4),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),

      // ── FAB para limpiar todo ──
      floatingActionButton: _totalSelected > 0
          ? FloatingActionButton.extended(
              onPressed: _clearAll,
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.clear_all),
              label: const Text('Limpiar todo'),
            )
          : null,
    );
  }

  void _selectAll(List<String> allergens) {
    setState(() {
      for (final a in allergens) {
        if (!_selectedAllergies.contains(a)) {
          _selectedAllergies.add(a);
        }
      }
    });
  }

  void _deselectAll(List<String> allergens) {
    setState(() {
      _selectedAllergies.removeWhere((a) => allergens.contains(a));
    });
  }

  void _clearAll() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('¿Limpiar selección?'),
        content:
            const Text('Se eliminarán todas las alergias seleccionadas.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'Limpiar',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );
    if (confirm == true) {
      setState(() => _selectedAllergies.clear());
    }
  }

  String _getKeywordPreview(String allergy) {
    final keywords = UserAllergies.allergenKeywords[allergy];
    if (keywords == null || keywords.isEmpty) return '';
    final preview = keywords.take(4).join(', ');
    return 'Detecta: $preview${keywords.length > 4 ? '...' : ''}';
  }

  Future<void> _saveSettings() async {
    final settings = AllergySettings(
      selectedAllergies: _selectedAllergies,
      enableStrictMode: _strictMode,
      enableTraceWarnings: _traceWarnings,
    );

    await StorageService.saveAllergies(settings);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('✅ $_totalSelected alergias guardadas'),
          backgroundColor: Colors.green,
          duration: const Duration(seconds: 2),
        ),
      );
      Navigator.pop(context);
    }
  }
}