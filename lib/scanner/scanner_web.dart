import 'dart:js_interop';
import 'dart:async';
import 'dart:convert';
import 'package:web/web.dart' as web;
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:ui_web' as ui;
import 'scanner_interface.dart';

// ─── JS interop ───────────────────────────────────────────────────────────────

@JS('window.barcodeDetectorSupported')
external JSBoolean? get _barcodeDetectorSupported;

@JS('window.detectBarcode')
external JSPromise<JSString?> _detectBarcode(JSObject videoElement);

// ─────────────────────────────────────────────────────────────────────────────

class PlatformScanner extends StatefulWidget {
  final BarcodeDetectedCallback onDetect;
  const PlatformScanner({super.key, required this.onDetect});

  @override
  State<PlatformScanner> createState() => _PlatformScannerWebState();
}

class _PlatformScannerWebState extends State<PlatformScanner>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  // ── Cámara ──
  web.HTMLVideoElement? _video;
  bool _cameraPermissionChecked = false;
  bool _cameraPermissionDenied  = false;
  bool _cameraStarted           = false;
  // viewId fijo — solo se registra una vez por instancia del widget
  final String _viewId =
      'camera-view-${DateTime.now().millisecondsSinceEpoch}';
  bool _viewRegistered = false;

  // ── Detección ──
  Timer? _scanTimer;
  bool   _isDetecting  = false;
  bool   _barcodeFound = false;
  String _scanStatus   = 'Apunta al código de barras';

  // ── Búsqueda por nombre ──
  final _nameController     = TextEditingController();
  String? _nameError;
  bool    _nameLoading      = false;
  List<Map<String, dynamic>> _nameResults = [];
  bool _nameSearched = false;

  // ── Código manual ──
  final _barcodeController = TextEditingController();
  String? _inputError;

  // ─────────────────────────────────────────────
  // initState
  // ─────────────────────────────────────────────

  @override
  void initState() {
    super.initState();
    // Tab 0 = Cámara (tab por defecto)
    _tabController = TabController(length: 3, vsync: this, initialIndex: 0);
    _tabController.addListener(_onTabChanged);
    _injectDetectorScript();
    // Arrancar cámara automáticamente al cargar el widget
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _requestCameraPermission();
    });
  }

  // ─────────────────────────────────────────────
  // Inyectar BarcodeDetector / ZXing en el DOM
  // ─────────────────────────────────────────────

  void _injectDetectorScript() {
    final scriptContent = '''
(function() {
  if (window._barcodeScriptInjected) return;
  window._barcodeScriptInjected = true;

  const nativeSupported = typeof BarcodeDetector !== "undefined";
  window.barcodeDetectorSupported = nativeSupported;

  if (nativeSupported) {
    const detector = new BarcodeDetector({
      formats: ["ean_13","ean_8","upc_a","upc_e","code_128","code_39","itf","codabar","qr_code"]
    });
    window.detectBarcode = async function(video) {
      try {
        const results = await detector.detect(video);
        return results.length > 0 ? results[0].rawValue : null;
      } catch(e) { return null; }
    };
  } else {
    // Placeholder hasta que ZXing cargue
    window.detectBarcode = function() { return Promise.resolve(null); };
    const script = document.createElement("script");
    // ✅ Usar jsDelivr en lugar de unpkg (más confiable globalmente)
    script.src = "https://cdn.jsdelivr.net/npm/@zxing/library@0.19.1/umd/index.min.js";
    script.onload = function() {
      try {
        const reader = new ZXing.BrowserMultiFormatReader();
        window.detectBarcode = async function(video) {
          try {
            const result = await reader.decodeFromVideoElement(video);
            return result ? result.getText() : null;
          } catch(e) { return null; }
        };
        window.barcodeDetectorSupported = true;
      } catch(e) {
        console.warn("ZXing init error:", e);
      }
    };
    document.head.appendChild(script);
  }
})();
''';
    final script = web.HTMLScriptElement()..text = scriptContent;
    web.document.head!.appendChild(script);
  }

  // ─────────────────────────────────────────────
  // Tab listener
  // ─────────────────────────────────────────────

  void _onTabChanged() {
    if (!_tabController.indexIsChanging) return;

    if (_tabController.index == 0) {
      // Volvemos al tab de cámara
      if (!_cameraStarted) {
        if (_cameraPermissionChecked && !_cameraPermissionDenied) {
          _restartCamera();
        } else if (!_cameraPermissionChecked) {
          _requestCameraPermission();
        }
      }
    } else {
      // Salimos del tab de cámara — liberar stream para ahorrar batería/recursos
      if (_cameraStarted) {
        _stopScanning();
        _stopVideoStream();
        setState(() {
          _cameraStarted           = false;
          _cameraPermissionChecked = false;
          _barcodeFound            = false;
          _scanStatus              = 'Apunta al código de barras';
        });
      }
    }
  }

  // ─────────────────────────────────────────────
  // Cámara
  // ─────────────────────────────────────────────

  Future<void> _requestCameraPermission() async {
    if (!mounted) return;
    setState(() {
      _cameraPermissionChecked = false;
      _cameraPermissionDenied  = false;
    });

    try {
      final constraints = web.MediaStreamConstraints(
        video: {
          'facingMode': {'ideal': 'environment'},
          'width':      {'ideal': 1280},
          'height':     {'ideal': 720},
        }.jsify()!,
        audio: false.toJS,
      );

      final stream = await web.window.navigator.mediaDevices
          .getUserMedia(constraints)
          .toDart;

      _video = web.HTMLVideoElement()
        ..srcObject = stream
        ..autoplay = true
        ..setAttribute('playsinline', 'true')
        ..setAttribute('muted', 'true');
      _video!.style.width     = '100%';
      _video!.style.height    = '100%';
      _video!.style.objectFit = 'cover';

      // Registrar la vista HTML nativa (solo una vez por instancia)
      if (!_viewRegistered) {
        _viewRegistered = true;
        ui.platformViewRegistry.registerViewFactory(
          _viewId,
          (int id) => _video!,
        );
      }

      if (mounted) {
        setState(() {
          _cameraPermissionChecked = true;
          _cameraStarted           = true;
          _scanStatus              = 'Apunta al código de barras';
        });
      }

      // Pequeño delay para que el video empiece a decodificar frames
      // ✅ Aumentado a 2 segundos para asegurar readyState >= 3
      await Future.delayed(const Duration(milliseconds: 2000));
      if (mounted) _startScanning();
    } catch (e) {
      debugPrint('Camera error: $e');
      if (mounted) {
        setState(() {
          _cameraPermissionDenied  = true;
          _cameraPermissionChecked = true;
        });
      }
    }
  }

  Future<void> _restartCamera() async {
    _stopScanning();
    _stopVideoStream();
    setState(() {
      _cameraStarted           = false;
      _cameraPermissionChecked = false;
      _cameraPermissionDenied  = false;
      _barcodeFound            = false;
    });
    await _requestCameraPermission();
  }

  void _stopVideoStream() {
    try {
      final srcObj = _video?.srcObject;
      if (srcObj != null) {
        final stream = srcObj as web.MediaStream;
        final tracks = stream.getTracks().toDart;
        for (final track in tracks) {
          track.stop();
        }
      }
      _video?.pause();
      _video?.srcObject = null;
    } catch (_) {}
  }

  // ─────────────────────────────────────────────
  // Detección de barcode
  // ─────────────────────────────────────────────

  void _startScanning() {
    _scanTimer?.cancel();
    _barcodeFound = false;
    _scanTimer = Timer.periodic(const Duration(milliseconds: 500), (_) {
      if (!_isDetecting && !_barcodeFound) _detectFrame();
    });
  }

  void _stopScanning() {
    _scanTimer?.cancel();
    _scanTimer   = null;
    _isDetecting = false;
  }

  Future<void> _detectFrame() async {
    if (_video == null || _isDetecting || _barcodeFound) return;
    if (_video!.readyState < 2) {
      // debugPrint('⚠️ Video not ready. readyState: ${_video!.readyState}');
      return; // HAVE_CURRENT_DATA
    }

    _isDetecting = true;
    try {
      // ✅ Verificar que el detector está disponible
      final isSupported = _barcodeDetectorSupported?.toDart ?? false;
      if (!isSupported) {
        debugPrint('⚠️ Barcode detector not supported yet');
        _isDetecting = false;
        return;
      }

      final jsResult = await _detectBarcode(_video! as JSObject).toDart;
      final barcode  = jsResult?.toDart;

      if (barcode != null && barcode.isNotEmpty && mounted) {
        _barcodeFound = true;
        _stopScanning();
        setState(() => _scanStatus = '✓ Detectado: $barcode');
        debugPrint('✅ BARCODE DETECTED: $barcode');
        await Future.delayed(const Duration(milliseconds: 300));
        widget.onDetect(barcode);
        // Reanudar escaneo después de 2 s para permitir escanear otro producto
        Future.delayed(const Duration(seconds: 2), () {
          if (mounted && _cameraStarted) {
            setState(() {
              _barcodeFound = false;
              _scanStatus   = 'Apunta al código de barras';
            });
            _startScanning();
          }
        });
      }
    } catch (e) {
      debugPrint('❌ Barcode detection error: $e');
    } finally {
      _isDetecting = false;
    }
  }

  // ─────────────────────────────────────────────
  // Búsqueda por nombre
  // ─────────────────────────────────────────────

  Future<void> _searchByName() async {
    final query = _nameController.text.trim();
    if (query.isEmpty) {
      setState(() => _nameError = 'Ingresa el nombre del producto');
      return;
    }
    if (query.length < 3) {
      setState(() => _nameError = 'Escribe al menos 3 caracteres');
      return;
    }

    setState(() {
      _nameError    = null;
      _nameLoading  = true;
      _nameResults  = [];
      _nameSearched = false;
    });

    try {
      final uri = Uri.parse(
        'https://world.openfoodfacts.org/cgi/search.pl'
        '?search_terms=${Uri.encodeComponent(query)}'
        '&json=1&page_size=15'
        '&fields=code,product_name,brands,allergens,ingredients_text,'
        'image_small_url,nutriments',
      );
      final response =
          await http.get(uri).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final products = (data['products'] as List<dynamic>? ?? [])
            .cast<Map<String, dynamic>>()
            .where((p) => (p['product_name'] ?? '').toString().isNotEmpty)
            .toList();
        setState(() {
          _nameResults  = products;
          _nameSearched = true;
          _nameLoading  = false;
        });
      } else {
        setState(() {
          _nameError   = 'Error al conectar';
          _nameLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _nameError    = 'Sin conexión';
        _nameLoading  = false;
        _nameSearched = true;
      });
    }
  }

  // ─────────────────────────────────────────────
  // Código manual
  // ─────────────────────────────────────────────

  void _submitManual() {
    final value = _barcodeController.text.trim();
    if (value.isEmpty) {
      setState(() => _inputError = 'Ingresa un código de barras');
      return;
    }
    if (value.length < 8) {
      setState(() => _inputError = 'El código debe tener al menos 8 dígitos');
      return;
    }
    setState(() => _inputError = null);
    _barcodeController.clear();
    widget.onDetect(value);
  }

  // ─────────────────────────────────────────────
  // Build
  // ─────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // ── TabBar: Cámara primero ──
        Container(
          color: Colors.blue,
          child: TabBar(
            controller: _tabController,
            indicatorColor: Colors.white,
            indicatorWeight: 3,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white60,
            tabs: const [
              Tab(icon: Icon(Icons.camera_alt),  text: 'Cámara'),
              Tab(icon: Icon(Icons.search),       text: 'Buscar'),
              Tab(icon: Icon(Icons.keyboard),     text: 'Código'),
            ],
          ),
        ),
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: [
              _buildCameraTab(),
              _buildNameTab(),
              _buildManualTab(),
            ],
          ),
        ),
      ],
    );
  }

  // ─── Tab Cámara ───────────────────────────────────────────────────────────

  Widget _buildCameraTab() {
    // Solicitando permisos
    if (!_cameraPermissionChecked) {
      return Container(
        color: Colors.black87,
        child: const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.camera_alt, size: 80, color: Colors.white24),
              SizedBox(height: 24),
              Text(
                'Solicitando acceso a la cámara...',
                style: TextStyle(color: Colors.white70, fontSize: 16),
              ),
              SizedBox(height: 8),
              Text(
                'Acepta el permiso en tu navegador',
                style: TextStyle(color: Colors.white38, fontSize: 13),
              ),
              SizedBox(height: 28),
              CircularProgressIndicator(color: Colors.white38),
            ],
          ),
        ),
      );
    }

    // Permiso denegado
    if (_cameraPermissionDenied) return _buildCameraDenied();

    // Cámara activa
    return Stack(
      children: [
        // Video nativo embebido
        SizedBox.expand(
          child: HtmlElementView(viewType: _viewId),
        ),

        // Overlay con marco de escaneo
        IgnorePointer(
          child: CustomPaint(
            painter: _ScanOverlayPainter(found: _barcodeFound),
            child: const SizedBox.expand(),
          ),
        ),

        // Pill de estado (arriba)
        Positioned(
          top: 16,
          left: 0,
          right: 0,
          child: Center(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              padding:
                  const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
              decoration: BoxDecoration(
                color: _barcodeFound
                    ? Colors.green.withOpacity(0.9)
                    : Colors.black.withOpacity(0.65),
                borderRadius: BorderRadius.circular(24),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (!_barcodeFound)
                    const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(
                          color: Colors.white54, strokeWidth: 2),
                    ),
                  if (_barcodeFound)
                    const Icon(Icons.check_circle,
                        color: Colors.white, size: 16),
                  const SizedBox(width: 8),
                  Text(
                    _scanStatus,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w500),
                  ),
                ],
              ),
            ),
          ),
        ),

        // Botones inferiores
        Positioned(
          bottom: 20,
          left: 16,
          right: 16,
          child: Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => _tabController.animateTo(2),
                  icon: const Icon(Icons.keyboard, size: 16),
                  label: const Text('Código manual'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.black54,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20)),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              ElevatedButton.icon(
                onPressed: _restartCamera,
                icon: const Icon(Icons.refresh, size: 16),
                label: const Text('Reiniciar'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.black54,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20)),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCameraDenied() {
    return Container(
      color: Colors.grey[50],
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(28),
              decoration: BoxDecoration(
                  color: Colors.red.shade50, shape: BoxShape.circle),
              child: Icon(Icons.no_photography,
                  size: 72, color: Colors.red.shade400),
            ),
            const SizedBox(height: 28),
            const Text(
              'Cámara bloqueada',
              style:
                  TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Text(
              'Para habilitar la cámara:\n'
              '1. Haz clic en el ícono 🔒 o 📷 en la barra de dirección\n'
              '2. Cambia "Cámara" a "Permitir"\n'
              '3. Recarga la página y vuelve a este tab',
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 14, color: Colors.grey[600], height: 1.7),
            ),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                onPressed: () {
                  setState(() {
                    _cameraPermissionChecked = false;
                    _cameraPermissionDenied  = false;
                    _cameraStarted           = false;
                  });
                  _requestCameraPermission();
                },
                icon: const Icon(Icons.refresh),
                label: const Text('Reintentar',
                    style: TextStyle(fontSize: 15)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () => _tabController.animateTo(2),
              icon: const Icon(Icons.keyboard),
              label: const Text('Usar código manual'),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () => _tabController.animateTo(1),
              icon: const Icon(Icons.search),
              label: const Text('Buscar por nombre'),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Tab Búsqueda por nombre ──────────────────────────────────────────────

  Widget _buildNameTab() {
    return Container(
      color: Colors.grey[50],
      child: Column(
        children: [
          Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _nameController,
                    autofocus: false,
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      hintText: 'Ej: Nutella, leche, cereal...',
                      prefixIcon:
                          const Icon(Icons.search, color: Colors.blue),
                      suffixIcon: _nameController.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear),
                              onPressed: () {
                                _nameController.clear();
                                setState(() {
                                  _nameResults  = [];
                                  _nameSearched = false;
                                  _nameError    = null;
                                });
                              })
                          : null,
                      errorText: _nameError,
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12)),
                      filled: true,
                      fillColor: Colors.grey[50],
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 12),
                    ),
                    onSubmitted: (_) => _searchByName(),
                    onChanged: (_) =>
                        setState(() => _nameError = null),
                  ),
                ),
                const SizedBox(width: 10),
                SizedBox(
                  height: 50,
                  child: ElevatedButton(
                    onPressed: _nameLoading ? null : _searchByName,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                      padding:
                          const EdgeInsets.symmetric(horizontal: 20),
                    ),
                    child: _nameLoading
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                                color: Colors.white, strokeWidth: 2))
                        : const Text('Buscar',
                            style: TextStyle(
                                fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: _nameLoading
                ? const Center(child: CircularProgressIndicator())
                : !_nameSearched
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.manage_search,
                                size: 72,
                                color: Colors.blue.shade200),
                            const SizedBox(height: 16),
                            Text(
                              'Busca un producto por nombre',
                              style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.grey[700]),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Escribe el nombre y presiona Buscar',
                              style: TextStyle(
                                  fontSize: 14,
                                  color: Colors.grey[500]),
                            ),
                          ],
                        ),
                      )
                    : _nameResults.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisAlignment:
                                  MainAxisAlignment.center,
                              children: [
                                Icon(Icons.search_off,
                                    size: 72,
                                    color: Colors.grey.shade300),
                                const SizedBox(height: 16),
                                Text(
                                  'Sin resultados',
                                  style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.grey[600]),
                                ),
                              ],
                            ),
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.symmetric(
                                vertical: 8, horizontal: 12),
                            itemCount: _nameResults.length,
                            itemBuilder: (context, i) =>
                                _buildProductTile(_nameResults[i]),
                          ),
          ),
        ],
      ),
    );
  }

  Widget _buildProductTile(Map<String, dynamic> product) {
    final name    = product['product_name']?.toString() ?? 'Sin nombre';
    final brand   = product['brands']?.toString() ?? '';
    final barcode = product['code']?.toString() ?? '';
    final allergens = product['allergens']?.toString() ?? '';
    final hasAllergens = allergens.isNotEmpty &&
        allergens != 'en:' &&
        allergens.replaceAll('en:', '').trim().isNotEmpty;

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4),
      shape:
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 1,
      child: ListTile(
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: hasAllergens
                ? Colors.red.shade50
                : Colors.green.shade50,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(
            hasAllergens
                ? Icons.warning_amber_rounded
                : Icons.check_circle,
            color: hasAllergens ? Colors.red : Colors.green,
            size: 28,
          ),
        ),
        title: Text(name,
            style: const TextStyle(
                fontWeight: FontWeight.bold, fontSize: 14),
            maxLines: 2,
            overflow: TextOverflow.ellipsis),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (brand.isNotEmpty)
              Text(brand,
                  style:
                      TextStyle(fontSize: 12, color: Colors.grey[600]),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis),
            if (barcode.isNotEmpty)
              Text('Código: $barcode',
                  style:
                      TextStyle(fontSize: 11, color: Colors.grey[400])),
          ],
        ),
        trailing: const Icon(Icons.chevron_right, color: Colors.blue),
        onTap: () {
          if (barcode.isNotEmpty) widget.onDetect(barcode);
        },
      ),
    );
  }

  // ─── Tab Código manual ────────────────────────────────────────────────────

  Widget _buildManualTab() {
    return Container(
      color: Colors.grey[50],
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 16),
          Center(
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                  color: Colors.blue.shade50, shape: BoxShape.circle),
              child: Icon(Icons.qr_code_2,
                  size: 60, color: Colors.blue.shade400),
            ),
          ),
          const SizedBox(height: 24),
          const Center(
            child: Text(
              'Buscar por código de barras',
              style: TextStyle(
                  fontSize: 20, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(height: 8),
          Center(
            child: Text(
              'Ingresa el código numérico que aparece bajo el código de barras.',
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey[600],
                  height: 1.5),
            ),
          ),
          const SizedBox(height: 36),
          TextField(
            controller: _barcodeController,
            keyboardType: TextInputType.number,
            style: const TextStyle(fontSize: 18, letterSpacing: 2),
            decoration: InputDecoration(
              labelText: 'Código EAN / UPC',
              hintText: 'Ej: 7501055300494',
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12)),
              prefixIcon:
                  const Icon(Icons.numbers, color: Colors.blue),
              suffixIcon: _barcodeController.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        _barcodeController.clear();
                        setState(() => _inputError = null);
                      })
                  : null,
              errorText: _inputError,
              filled: true,
              fillColor: Colors.white,
            ),
            onSubmitted: (_) => _submitManual(),
            onChanged: (_) => setState(() => _inputError = null),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton.icon(
              onPressed: _submitManual,
              icon: const Icon(Icons.search),
              label: const Text('Buscar producto',
                  style: TextStyle(
                      fontSize: 16, fontWeight: FontWeight.bold)),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
          const SizedBox(height: 28),
          Text(
            'Prueba con estos productos:',
            style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Colors.grey[700]),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _exampleChip('Nutella',   '3017624010701'),
              _exampleChip('Coca-Cola', '5449000000996'),
              _exampleChip('Oreo',      '7622300489151'),
              _exampleChip('Kit Kat',   '4000417025005'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _exampleChip(String label, String barcode) {
    return ActionChip(
      avatar: const Icon(Icons.search, size: 14),
      label: Text(label, style: const TextStyle(fontSize: 12)),
      backgroundColor: Colors.white,
      side: BorderSide(color: Colors.blue.shade200),
      onPressed: () => widget.onDetect(barcode),
    );
  }

  // ─────────────────────────────────────────────
  // Dispose
  // ─────────────────────────────────────────────

  @override
  void dispose() {
    _stopScanning();
    _tabController.removeListener(_onTabChanged);
    _tabController.dispose();
    _nameController.dispose();
    _barcodeController.dispose();
    _stopVideoStream();
    super.dispose();
  }
}

// ─── Overlay de escaneo ───────────────────────────────────────────────────────

class _ScanOverlayPainter extends CustomPainter {
  final bool found;
  _ScanOverlayPainter({required this.found});

  @override
  void paint(Canvas canvas, Size size) {
    final cutW = size.width * 0.78;
    final cutH = cutW * 0.42;
    final left = (size.width - cutW) / 2;
    final top  = (size.height - cutH) / 2;
    final rect = Rect.fromLTWH(left, top, cutW, cutH);

    // Fondo oscuro con ventana recortada
    final bgPaint = Paint()..color = Colors.black.withOpacity(0.52);
    final path = Path()
      ..addRect(Rect.fromLTWH(0, 0, size.width, size.height))
      ..addRRect(
          RRect.fromRectAndRadius(rect, const Radius.circular(12)))
      ..fillType = PathFillType.evenOdd;
    canvas.drawPath(path, bgPaint);

    // Marco de la ventana
    final framePaint = Paint()
      ..color =
          found ? Colors.greenAccent : Colors.white.withOpacity(0.5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(12)),
        framePaint);

    // Esquinas decorativas
    final cp = Paint()
      ..color = found ? Colors.greenAccent : Colors.blue
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round;
    const c = 20.0;
    canvas.drawLine(Offset(left, top + c), Offset(left, top), cp);
    canvas.drawLine(Offset(left, top), Offset(left + c, top), cp);
    canvas.drawLine(
        Offset(left + cutW - c, top), Offset(left + cutW, top), cp);
    canvas.drawLine(
        Offset(left + cutW, top), Offset(left + cutW, top + c), cp);
    canvas.drawLine(
        Offset(left, top + cutH - c), Offset(left, top + cutH), cp);
    canvas.drawLine(
        Offset(left, top + cutH), Offset(left + c, top + cutH), cp);
    canvas.drawLine(Offset(left + cutW - c, top + cutH),
        Offset(left + cutW, top + cutH), cp);
    canvas.drawLine(Offset(left + cutW, top + cutH),
        Offset(left + cutW, top + cutH - c), cp);

    // Línea de escaneo (solo cuando no ha encontrado)
    if (!found) {
      final lp = Paint()
        ..color = Colors.blueAccent.withOpacity(0.7)
        ..strokeWidth = 1.8;
      final mid = top + cutH / 2;
      canvas.drawLine(
          Offset(left + 8, mid), Offset(left + cutW - 8, mid), lp);
    }
  }

  @override
  bool shouldRepaint(_ScanOverlayPainter old) => old.found != found;
}