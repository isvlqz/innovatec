import 'package:hive_flutter/hive_flutter.dart';
import 'dart:convert';
import 'package:crypto/crypto.dart';

class AuthService {
  static const String _usersBox = 'users';
  static const String _sessionBox = 'session';
  static const String _currentUser = 'currentUser';

  static Future<void> init() async {
    try {
      print('\n🔐 AuthService.init()');
      print('   (Las cajas ya están abiertas)\n');
    } catch (e) {
      print('❌ ERROR en AuthService.init(): $e\n');
    }
  }

  static String _hashPassword(String password) {
    final bytes = utf8.encode(password);
    return sha256.convert(bytes).toString();
  }

  // ✅ REGISTRO
  static Future<AuthResult> register({
    required String name,
    required String email,
    required String password,
  }) async {
    try {
      print('\n📝 AuthService.register()');
      print('   Email: $email');

      final usersBox = Hive.box(_usersBox);
      final emailKey = email.trim().toLowerCase();

      if (usersBox.containsKey(emailKey)) {
        print('   ❌ Email ya existe\n');
        return AuthResult.error('Este correo ya está registrado.');
      }

      if (password.length < 6) {
        print('   ❌ Contraseña muy corta\n');
        return AuthResult.error('La contraseña debe tener al menos 6 caracteres.');
      }

      final user = {
        'name': name.trim(),
        'email': emailKey,
        'password': _hashPassword(password),
        'createdAt': DateTime.now().toIso8601String(),
        'avatar': name.trim().isNotEmpty ? name.trim()[0].toUpperCase() : '?',
      };

      // GUARDAR EN USERS BOX
      print('   💾 Guardando usuario en users box...');
      await usersBox.put(emailKey, user);
      await usersBox.flush();
      print('   ✅ Usuario guardado y sincronizado (flush)');

      // GUARDAR SESIÓN
      await _saveSession(user);

      print('📝 AuthService.register() - ÉXITO\n');
      return AuthResult.success(UserModel.fromMap(user));
    } catch (e) {
      print('❌ ERROR en register(): $e\n');
      return AuthResult.error('Error: $e');
    }
  }

  // ✅ LOGIN
  static Future<AuthResult> login({
    required String email,
    required String password,
  }) async {
    try {
      print('\n🔑 AuthService.login()');
      print('   Email: $email');

      final usersBox = Hive.box(_usersBox);
      final emailKey = email.trim().toLowerCase();

      print('   🔍 Buscando usuario...');
      print('   Total usuarios en DB: ${usersBox.length}');

      // DEBUG: Mostrar todos los usuarios
      for (var key in usersBox.keys) {
        print('      - Usuario guardado: $key');
      }

      final data = usersBox.get(emailKey);
      if (data == null) {
        print('   ❌ Usuario NO encontrado\n');
        return AuthResult.error('No existe una cuenta con este correo.');
      }

      print('   ✅ Usuario encontrado');

      final user = Map<String, dynamic>.from(data);
      if (user['password'] != _hashPassword(password)) {
        print('   ❌ Contraseña incorrecta\n');
        return AuthResult.error('Contraseña incorrecta.');
      }

      print('   ✅ Contraseña correcta');

      await _saveSession(user);

      print('🔑 AuthService.login() - ÉXITO\n');
      return AuthResult.success(UserModel.fromMap(user));
    } catch (e) {
      print('❌ ERROR en login(): $e\n');
      return AuthResult.error('Error: $e');
    }
  }

  // ✅ LOGOUT
  static Future<void> logout() async {
    try {
      print('\n🚪 AuthService.logout()');
      final sessionBox = Hive.box(_sessionBox);
      await sessionBox.delete(_currentUser);
      await sessionBox.flush();
      print('   ✅ Sesión eliminada y sincronizada');
      print('🚪 AuthService.logout() - COMPLETADO\n');
    } catch (e) {
      print('❌ ERROR en logout(): $e\n');
    }
  }

  // ✅ GUARDAR SESIÓN - CRÍTICO
  static Future<void> _saveSession(Map<String, dynamic> user) async {
    try {
      print('   💾 Guardando sesión...');

      final sessionBox = Hive.box(_sessionBox);
      final email = user['email'];

      final sessionData = Map<String, dynamic>.from(user);
      sessionData.remove('password');

      // PASO 1: Guardar en memory
      await sessionBox.put(_currentUser, sessionData);
      print('   ✅ Sesión guardada en memory');

      // PASO 2: SINCRONIZAR AL DISCO (CRÍTICO)
      await sessionBox.flush();
      print('   ✅ Sesión sincronizada AL DISCO con flush()');

      // PASO 3: VERIFICACIÓN TRIPLE
      // 3a. Verificar que existe
      if (sessionBox.containsKey(_currentUser)) {
        print('   ✅ Verificación 1: Key existe');
      } else {
        print('   ❌ ERROR: Key NO existe después de put');
      }

      // 3b. Verificar contenido
      final verify = sessionBox.get(_currentUser);
      if (verify != null) {
        print('   ✅ Verificación 2: Contenido existe');
        print('   ✅ Email en sesión: ${verify['email']}');
      } else {
        print('   ❌ ERROR: No se puede recuperar la sesión');
      }

      // 3c. Mostrar tamaño de la caja
      print('   ℹ️ Size of session box: ${sessionBox.length} items');
    } catch (e) {
      print('   ❌ ERROR CRÍTICO guardando sesión: $e');
    }
  }

  // ✅ OBTENER USUARIO
  static UserModel? getCurrentUser() {
    try {
      final sessionBox = Hive.box(_sessionBox);

      if (!sessionBox.containsKey(_currentUser)) {
        return null;
      }

      final data = sessionBox.get(_currentUser);

      if (data == null) {
        return null;
      }

      return UserModel.fromMap(Map<String, dynamic>.from(data));
    } catch (e) {
      print('❌ ERROR en getCurrentUser(): $e');
      return null;
    }
  }

  // ✅ VERIFICAR SI ESTÁ LOGUEADO
  static bool get isLoggedIn {
    try {
      final sessionBox = Hive.box(_sessionBox);
      final exists = sessionBox.containsKey(_currentUser);

      if (exists) {
        print('   ✅ isLoggedIn = true');
      } else {
        print('   ❌ isLoggedIn = false');
      }

      return exists;
    } catch (e) {
      print('❌ ERROR en isLoggedIn: $e');
      return false;
    }
  }

  // ✅ CAMBIAR NOMBRE
  static Future<void> updateName(String newName) async {
    try {
      final user = getCurrentUser();
      if (user == null) return;

      final usersBox = Hive.box(_usersBox);
      final sessionBox = Hive.box(_sessionBox);

      final data = Map<String, dynamic>.from(usersBox.get(user.email) ?? {});
      data['name'] = newName.trim();
      data['avatar'] =
          newName.trim().isNotEmpty ? newName.trim()[0].toUpperCase() : '?';

      await usersBox.put(user.email, data);
      await usersBox.flush();

      await sessionBox.put(_currentUser, data);
      await sessionBox.flush();
    } catch (e) {
      print('❌ ERROR en updateName(): $e');
    }
  }

  // ✅ CAMBIAR CONTRASEÑA
  static Future<AuthResult> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    try {
      final user = getCurrentUser();
      if (user == null) return AuthResult.error('No hay sesión activa.');

      final usersBox = Hive.box(_usersBox);
      final data = Map<String, dynamic>.from(usersBox.get(user.email) ?? {});

      if (data['password'] != _hashPassword(currentPassword)) {
        return AuthResult.error('La contraseña actual es incorrecta.');
      }
      if (newPassword.length < 6) {
        return AuthResult.error(
            'La nueva contraseña debe tener al menos 6 caracteres.');
      }

      data['password'] = _hashPassword(newPassword);
      await usersBox.put(user.email, data);
      await usersBox.flush();

      return AuthResult.success(UserModel.fromMap(data));
    } catch (e) {
      return AuthResult.error('Error: $e');
    }
  }
}

// MODELOS
class UserModel {
  final String name;
  final String email;
  final String avatar;
  final String createdAt;

  const UserModel({
    required this.name,
    required this.email,
    required this.avatar,
    required this.createdAt,
  });

  factory UserModel.fromMap(Map<String, dynamic> map) => UserModel(
    name: map['name'] ?? '',
    email: map['email'] ?? '',
    avatar: map['avatar'] ?? '?',
    createdAt: map['createdAt'] ?? '',
  );

  String get displayName => name.isNotEmpty ? name : email;
  String get initials {
    final parts = name.trim().split(' ');
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return name.isNotEmpty ? name[0].toUpperCase() : '?';
  }
}

class AuthResult {
  final bool success;
  final String? errorMessage;
  final UserModel? user;

  const AuthResult._({required this.success, this.errorMessage, this.user});

  factory AuthResult.success(UserModel user) =>
      AuthResult._(success: true, user: user);

  factory AuthResult.error(String message) =>
      AuthResult._(success: false, errorMessage: message);
}