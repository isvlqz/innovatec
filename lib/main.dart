import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:hive_flutter/hive_flutter.dart';

import 'services/storage_service.dart';
import 'services/notification_service.dart';
import 'services/auth_service.dart';
import 'screens/profile_screen.dart';
import 'screens/history_screen.dart';
import 'screens/statistics_screen.dart';
import 'screens/result_screen.dart';
import 'screens/login_screen.dart';
import 'screens/account_screen.dart';
import 'models/user_allergies.dart';
import 'services/allergy_detector.dart';
import 'scanner/scanner_stub.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  print('\n╔════════════════════════════════════════╗');
  print('║  🚀 INICIANDO ALERSCAN 🚀          ║');
  print('╚════════════════════════════════════════╝\n');
  
  try {
    // PASO 1: Inicializar Hive Flutter
    print('📦 Paso 1: Inicializando Hive...');
    await Hive.initFlutter();
    print('   ✅ Hive inicializado\n');

    // PASO 2: Abrir las cajas
    print('📦 Paso 2: Abriendo cajas de Hive...');
    await _openAllBoxesCorrectly();
    print('   ✅ Todas las cajas abiertas\n');

    // PASO 3: Inicializar AuthService
    print('📦 Paso 3: Inicializando AuthService...');
    await AuthService.init();
    print('   ✅ AuthService listo\n');

    // PASO 4: Inicializar StorageService
    print('📦 Paso 4: Inicializando StorageService...');
    await StorageService.init();
    print('   ✅ StorageService listo\n');

    // PASO 5: Inicializar NotificationService (opcional)
    if (!kIsWeb) {
      print('📦 Paso 5: Inicializando NotificationService...');
      try {
        await NotificationService.init();
        print('   ✅ NotificationService listo\n');
      } catch (e) {
        print('   ⚠️ NotificationService error (continuando): $e\n');
      }
    }

    // PASO 6: Verificar sesión guardada
    print('📦 Paso 6: Verificando sesión...');
    _verifySession();

    print('╔════════════════════════════════════════╗');
    print('║  ✅ INICIALIZACIÓN COMPLETADA ✅    ║');
    print('╚════════════════════════════════════════╝\n');

  } catch (e, stackTrace) {
    print('\n╔════════════════════════════════════════╗');
    print('║  ❌ ERROR EN INICIALIZACIÓN ❌      ║');
    print('╚════════════════════════════════════════╝\n');
    print('Error: $e');
    print('StackTrace: $stackTrace\n');
  }

  runApp(const MyApp());
}

// ✅ Abrir cajas
Future<void> _openAllBoxesCorrectly() async {
  final boxes = [
    'users',
    'session',
    'userSettings',
    'scanHistory',
    'familyProfiles',
    'favoriteProducts',
    'notifications'
  ];

  for (final boxName in boxes) {
    try {
      if (Hive.isBoxOpen(boxName)) {
        await Hive.box(boxName).close();
        await Future.delayed(const Duration(milliseconds: 50));
      }

      await Hive.openBox(boxName);
      
      if (Hive.isBoxOpen(boxName)) {
        print('   ✅ $boxName');
      } else {
        print('   ❌ $boxName NO SE ABRIÓ');
        throw Exception('$boxName failed to open');
      }
    } catch (e) {
      print('   ❌ ERROR abriendo $boxName: $e');
      rethrow;
    }
  }
}

// ✅ Verificar sesión
void _verifySession() {
  try {
    final sessionBox = Hive.box('session');
    print('   📊 Contenido de session box: ${sessionBox.toMap()}');
    print('   📊 Número de items: ${sessionBox.length}');

    final hasSession = sessionBox.containsKey('currentUser');

    print('   Sesión guardada: ${hasSession ? '✅ SÍ' : '❌ NO'}');

    if (hasSession) {
      final user = sessionBox.get('currentUser');
      print('   Usuario: ${user?['email'] ?? 'desconocido'}');
    }
  } catch (e) {
    print('   ❌ Error verificando sesión: $e');
  }
}

// ✅ MEJORADO: Verificación detallada de sesión

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // Cuando la app se va a pausar/cerrar
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      print('\n🔒 App cerrándose, sincronizando Hive...');
      _syncAndCloseHive();
    }
  }

  // ✅ MEJORADO: Sincronizar con mejor manejo de errores
  Future<void> _syncAndCloseHive() async {
    try {
      final boxes = [
        'users',
        'session',
        'userSettings',
        'scanHistory',
        'familyProfiles',
        'favoriteProducts',
        'notifications'
      ];

      for (final boxName in boxes) {
        try {
          if (Hive.isBoxOpen(boxName)) {
            final box = Hive.box(boxName);
            await box.flush();
            print('   ✅ $boxName sincronizado');
          }
        } catch (e) {
          print('   ⚠️ Error sincronizando $boxName: $e');
        }
      }
    } catch (e) {
      print('   ⚠️ Error sincronizando Hive: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    // Verificar estado de login
    final isLoggedIn = AuthService.isLoggedIn;
    final user = AuthService.getCurrentUser();
    final initialRoute = isLoggedIn ? '/' : '/login';

    print('\n📱 MyApp.build():');
    print('   ¿Logueado? $isLoggedIn');
    print('   Usuario: ${user?.email ?? 'ninguno'}');
    print('   Ruta: $initialRoute\n');

    return MaterialApp(
      title: 'AlerScan',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSwatch(
          primarySwatch: Colors.blue,
        ).copyWith(secondary: Colors.blue),
        useMaterial3: true,
        appBarTheme: const AppBarTheme(elevation: 0, centerTitle: true),
      ),
      initialRoute: initialRoute,
      routes: {
        '/login': (context) => const LoginScreen(),
        '/': (context) => const ScannerScreen(),
        '/profile': (context) => const ProfileScreen(),
        '/history': (context) => const HistoryScreen(),
        '/statistics': (context) => const StatisticsScreen(),
        '/account': (context) => const AccountScreen(),
      },
    );
  }
}

class ScannerScreen extends StatefulWidget {
  const ScannerScreen({super.key});

  @override
  State<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends State<ScannerScreen> {
  bool _isScanning = true;
  bool _isLoading = false;
  final Map<String, dynamic> _cache = {};

  @override
  void initState() {
    super.initState();
    _logInfo();
    if (!kIsWeb) {
      NotificationService.checkProductChanges();
    }
  }

  void _logInfo() {
    final user = AuthService.getCurrentUser();
    if (user != null) {
      print('\n👤 ScannerScreen - Usuario logueado: ${user.email}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = AuthService.getCurrentUser();

    return Scaffold(
      appBar: AppBar(
        title: const Text('AlerScan'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.analytics),
            onPressed: () => Navigator.pushNamed(context, '/statistics'),
          ),
          IconButton(
            icon: const Icon(Icons.history),
            onPressed: () => Navigator.pushNamed(context, '/history'),
          ),
          IconButton(
            icon: const Icon(Icons.no_food),
            tooltip: 'Mis alergenos',
            onPressed: () => Navigator.pushNamed(context, '/profile'),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: GestureDetector(
              onTap: () => user != null
                  ? Navigator.pushNamed(context, '/account')
                  : Navigator.pushNamed(context, '/login'),
              child: user != null
                  ? _UserAvatar(initials: user.initials)
                  : const Icon(Icons.person_outline),
            ),
          ),
        ],
      ),
      body: Stack(
        children: [
          _buildScanner(),
          if (_isLoading)
            Container(
              color: Colors.black54,
              child: const Center(
                child: CircularProgressIndicator(color: Colors.white),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildScanner() {
    return PlatformScanner(
      onDetect: (barcode) {
        if (_isScanning && !_isLoading) {
          _isScanning = false;
          _buscarProducto(context, barcode);
        }
      },
    );
  }

  Future<void> _buscarProducto(BuildContext context, String barcode) async {
    setState(() => _isLoading = true);

    try {
      if (_cache.containsKey(barcode)) {
        if (!mounted) return;
        _mostrarResultado(_cache[barcode]);
        setState(() => _isLoading = false);
        return;
      }

      final response = await http
          .get(Uri.parse(
              'https://world.openfoodfacts.org/api/v2/product/$barcode.json'))
          .timeout(const Duration(seconds: 10));

      if (!mounted) return;

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['status'] == 1) {
          final product = data['product'];
          _cache[barcode] = product;
          _mostrarResultado(product);
        } else {
          _mostrarNoEncontrado(barcode);
        }
      } else {
        _mostrarError(barcode);
      }
    } catch (e) {
      if (!mounted) return;
      if (e.toString().contains('timeout')) {
        _mostrarError(barcode, mensaje: 'Tiempo de espera agotado');
      } else {
        _mostrarError(barcode);
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _mostrarResultado(Map<String, dynamic> product) {
    final barcode = product['code'] ?? '';
    final nombre = product['product_name'] ?? 'Producto sin nombre';
    final marcas = product['brands'] ?? 'Marca no especificada';

    final alergenos = <String>[];
    if (product['allergens'] != null) {
      alergenos.addAll(
          product['allergens'].toString().split(',').map((e) => e.trim()));
    }

    AllergySettings settings;
    final currentProfile = StorageService.getCurrentProfile();
    if (currentProfile != null) {
      settings = AllergySettings(
        selectedAllergies: currentProfile.selectedAllergies,
        enableStrictMode: currentProfile.enableStrictMode,
        enableTraceWarnings: currentProfile.enableTraceWarnings,
      );
    } else {
      settings = StorageService.getAllergies();
    }

    final result =
        AllergyDetector(settings: settings).checkProduct(product, alergenos);

    StorageService.saveScan({
      'barcode': barcode,
      'productName': nombre,
      'brands': marcas,
      'isSafe': result.isSafe,
      'allergens': result.foundAllergens,
      'warnings': result.warnings,
      'timestamp': DateTime.now().toIso8601String(),
    });

    if (!mounted) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ResultScreen(
          product: product,
          result: result,
          settings: settings,
          activeProfileName: currentProfile?.name,
        ),
      ),
    ).then((_) {
      if (mounted) setState(() => _isScanning = true);
    });
  }

  void _mostrarNoEncontrado(String barcode) {
    if (!mounted) return;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title:
            const Icon(Icons.error_outline, color: Colors.orange, size: 50),
        content: Text(
            'Producto no encontrado\n\nCódigo: $barcode\n\nEste producto no está en la base de datos.'),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              setState(() => _isScanning = true);
            },
            child: const Text('Reintentar'),
          ),
        ],
      ),
    );
  }

  void _mostrarError(String barcode,
      {String mensaje = 'Error de conexión'}) {
    if (!mounted) return;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Icon(Icons.wifi_off, color: Colors.red, size: 50),
        content: Text(
            '$mensaje\n\nCódigo: $barcode\n\nVerifica tu conexión a internet.'),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              setState(() => _isScanning = true);
            },
            child: const Text('Reintentar'),
          ),
        ],
      ),
    );
  }
}

class _UserAvatar extends StatelessWidget {
  final String initials;
  const _UserAvatar({required this.initials});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 34,
      height: 34,
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.25),
        shape: BoxShape.circle,
        border:
            Border.all(color: Colors.white.withOpacity(0.5), width: 1.5),
      ),
      child: Center(
        child: Text(
          initials,
          style: const TextStyle(
              color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
        ),
      ),
    );
  }
}