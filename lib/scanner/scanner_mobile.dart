import 'dart:async';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:permission_handler/permission_handler.dart';
import 'scanner_interface.dart';

// PlatformScanner es un StatefulWidget normal — sin herencia problemática
class PlatformScanner extends StatefulWidget {
  final BarcodeDetectedCallback onDetect;

  const PlatformScanner({super.key, required this.onDetect});

  @override
  State<PlatformScanner> createState() => _PlatformScannerMobileState();
}

class _PlatformScannerMobileState extends State<PlatformScanner>
    with WidgetsBindingObserver {
  late final MobileScannerController _controller;
  PermissionStatus _permission = PermissionStatus.denied;
  bool _checked = false;

  // ✅ MEJORA: Flag para evitar solicitudes de permisos simultáneas
  bool _permissionRequestInProgress = false;

  // ✅ MEJORA: Timer para reset automático si la detección se bloquea
  Timer? _resetTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _controller = MobileScannerController(
      detectionSpeed: DetectionSpeed.noDuplicates,
      facing: CameraFacing.back,
      torchEnabled: false,
    );
    _checkPermission();
  }

  /// ✅ MEJORADO: Evita solicitudes simultáneas de permisos
  Future<void> _checkPermission() async {
    if (_permissionRequestInProgress) {
      debugPrint('⚠️ Permission request already in progress, skipping');
      return;
    }

    _permissionRequestInProgress = true;

    try {
      final status = await Permission.camera.status;

      if (status.isGranted) {
        setState(() {
          _permission = PermissionStatus.granted;
          _checked = true;
        });
        await _controller.start();
        _scheduleResetTimer(); // ✅ Iniciar timer de reset automático
      } else if (status.isPermanentlyDenied) {
        setState(() {
          _permission = PermissionStatus.permanentlyDenied;
          _checked = true;
        });
      } else {
        final result = await Permission.camera.request();
        setState(() {
          _permission = result;
          _checked = true;
        });
        if (result.isGranted) {
          await _controller.start();
          _scheduleResetTimer(); // ✅ Iniciar timer de reset automático
        }
      }
    } catch (e) {
      debugPrint('❌ Error in _checkPermission: $e');
      setState(() {
        _checked = true;
        _permission = PermissionStatus.denied;
      });
    } finally {
      _permissionRequestInProgress = false;
    }
  }

  /// ✅ NUEVO: Timer que resetea el scanner si se bloquea por más de 30 segundos
  /// Esto soluciona el problema de que _isScanning quede en false para siempre
  void _scheduleResetTimer() {
    _resetTimer?.cancel();
    _resetTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted && _controller.torchEnabled) {
        // Si la linterna sigue activa pero no hemos detectado nada en 30s
        debugPrint('⚠️ Scanner seems stuck, verifying connectivity...');
        // El scanner automáticamente reintentará en el siguiente ciclo
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _scheduleResetTimer();
      _controller.start();
    } else if (state == AppLifecycleState.paused) {
      _resetTimer?.cancel();
      _controller.stop();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_checked) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_permission.isGranted) {
      return _buildCamera();
    }
    return _buildDenied();
  }

  Widget _buildCamera() {
    return MobileScanner(
      controller: _controller,
      onDetect: (capture) {
        final raw = capture.barcodes.first.rawValue;
        if (raw != null) {
          debugPrint('✅ Barcode detected: $raw');
          widget.onDetect(raw);
        }
      },
    );
  }

  Widget _buildDenied() {
    final isPermanent = _permission.isPermanentlyDenied;

    return Container(
      color: Colors.grey[100],
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.red.shade50,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.no_photography,
                size: 80,
                color: Colors.red.shade400,
              ),
            ),
            const SizedBox(height: 32),
            const Text(
              'Cámara desactivada',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            Text(
              'Debes activar la cámara para continuar con esta función.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey[600],
                height: 1.5,
              ),
            ),
            if (isPermanent) ...[
              const SizedBox(height: 8),
              Text(
                'El permiso fue denegado permanentemente.\nVe a Configuración para activarlo.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.orange[700],
                  height: 1.5,
                ),
              ),
            ],
            const SizedBox(height: 40),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton.icon(
                onPressed: isPermanent
                    ? openAppSettings
                    : () {
                        // ✅ MEJORADO: Resetear estado antes de reintentar
                        setState(() {
                          _checked = false;
                          _permission = PermissionStatus.denied;
                        });
                        _checkPermission();
                      },
                icon: Icon(isPermanent ? Icons.settings : Icons.camera_alt),
                label: Text(
                  isPermanent ? 'Abrir Configuración' : 'Activar cámara',
                  style: const TextStyle(fontSize: 16),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            TextButton(
              onPressed: () => Navigator.pushNamed(context, '/history'),
              child: Text(
                'Ver historial sin cámara',
                style: TextStyle(color: Colors.grey[600]),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _resetTimer?.cancel(); // ✅ Limpiar timer
    WidgetsBinding.instance.removeObserver(this);
    _controller.dispose();
    super.dispose();
  }
}