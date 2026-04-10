import 'package:hive_flutter/hive_flutter.dart';
import '../models/user_allergies.dart';
import 'auth_service.dart';

class StorageService {
  static const String _settingsBox = 'userSettings';
  static const String _historyBox = 'scanHistory';
  static const String _profilesBox = 'familyProfiles';
  static const String _currentProfileId = 'currentProfile';
  static const String _favoritesBox = 'favoriteProducts';
  static const String _notificationsBox = 'notifications';

  // ✅ INIT - SIN ABRIR CAJAS (ya están abiertas en main.dart)
  static Future<void> init() async {
    try {
      print('\n📦 StorageService.init()');
      print('   (Las cajas ya están abiertas en main.dart)');
      print('✅ StorageService listo\n');
    } catch (e) {
      print('❌ ERROR en StorageService.init(): $e\n');
    }
  }

  // ==================== ALERGIAS ====================

  static Future<void> saveAllergies(AllergySettings settings) async {
    try {
      final email = _getCurrentUserEmail();
      if (email == null) return;

      final box = Hive.box(_settingsBox);
      final key = 'allergies_$email';
      await box.put(key, settings.toJson());
    } catch (e) {
      print('❌ ERROR guardando alergias: $e');
    }
  }

  static AllergySettings getAllergies() {
    try {
      final email = _getCurrentUserEmail();
      if (email == null) {
        return AllergySettings(selectedAllergies: []);
      }

      final box = Hive.box(_settingsBox);
      final key = 'allergies_$email';
      final data = box.get(key);

      if (data != null) {
        return AllergySettings.fromJson(Map<String, dynamic>.from(data));
      }
      return AllergySettings(selectedAllergies: []);
    } catch (e) {
      return AllergySettings(selectedAllergies: []);
    }
  }

  // ==================== HISTORIAL ====================

  static Future<void> saveScan(Map<String, dynamic> scan) async {
    try {
      final email = _getCurrentUserEmail();
      if (email == null) return;

      final box = Hive.box(_historyBox);
      final key = 'history_$email';

      final existingData = box.get(key);
      final historyList = existingData != null
          ? List<Map<String, dynamic>>.from(existingData)
          : [];

      historyList.add({
        ...scan,
        'timestamp': DateTime.now().toIso8601String(),
      });

      await box.put(key, historyList);
    } catch (e) {
      print('❌ ERROR guardando escaneo: $e');
    }
  }

  static List<Map<String, dynamic>> getHistory() {
    try {
      final email = _getCurrentUserEmail();
      if (email == null) return [];

      final box = Hive.box(_historyBox);
      final key = 'history_$email';
      final data = box.get(key);

      if (data != null) {
        return List<Map<String, dynamic>>.from(data);
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  static Future<void> clearHistory() async {
    try {
      final email = _getCurrentUserEmail();
      if (email == null) return;

      final box = Hive.box(_historyBox);
      final key = 'history_$email';
      await box.delete(key);
    } catch (e) {
      print('❌ ERROR limpiando historial: $e');
    }
  }

  static Future<void> removeScan(int index) async {
    try {
      final email = _getCurrentUserEmail();
      if (email == null) return;

      final box = Hive.box(_historyBox);
      final key = 'history_$email';
      final existingData = box.get(key);

      if (existingData != null) {
        final historyList = List<Map<String, dynamic>>.from(existingData);
        if (index >= 0 && index < historyList.length) {
          historyList.removeAt(index);
          await box.put(key, historyList);
        }
      }
    } catch (e) {
      print('❌ ERROR eliminando escaneo: $e');
    }
  }

  // ==================== FAVORITOS ====================

  static Future<void> saveFavorite(Map<String, dynamic> product) async {
    try {
      final email = _getCurrentUserEmail();
      if (email == null) return;

      final box = Hive.box(_favoritesBox);
      final key = 'favorites_$email';

      final existingData = box.get(key);
      final favorites = existingData != null
          ? Map<String, dynamic>.from(existingData)
          : {};

      final barcode = product['barcode'];
      favorites[barcode] = {
        ...product,
        'savedAt': DateTime.now().toIso8601String(),
      };

      await box.put(key, favorites);
    } catch (e) {
      print('❌ ERROR guardando favorito: $e');
    }
  }

  static List<Map<String, dynamic>> getFavorites() {
    try {
      final email = _getCurrentUserEmail();
      if (email == null) return [];

      final box = Hive.box(_favoritesBox);
      final key = 'favorites_$email';
      final data = box.get(key);

      if (data != null && data is Map) {
        return (data as Map).values
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  static Future<void> removeFavorite(String barcode) async {
    try {
      final email = _getCurrentUserEmail();
      if (email == null) return;

      final box = Hive.box(_favoritesBox);
      final key = 'favorites_$email';
      final existingData = box.get(key);

      if (existingData != null && existingData is Map) {
        final favorites = Map<String, dynamic>.from(existingData);
        favorites.remove(barcode);
        await box.put(key, favorites);
      }
    } catch (e) {
      print('❌ ERROR eliminando favorito: $e');
    }
  }

  static bool isFavorite(String barcode) {
    try {
      final email = _getCurrentUserEmail();
      if (email == null) return false;

      final box = Hive.box(_favoritesBox);
      final key = 'favorites_$email';
      final data = box.get(key);

      if (data != null && data is Map) {
        return data.containsKey(barcode);
      }
      return false;
    } catch (e) {
      return false;
    }
  }

  // ==================== PERFILES FAMILIARES ====================

  static Future<void> saveFamilyProfile(FamilyProfile profile) async {
    try {
      final box = Hive.box(_profilesBox);
      await box.put(profile.id, profile.toJson());
    } catch (e) {
      print('❌ ERROR guardando perfil: $e');
    }
  }

  static List<FamilyProfile> getAllProfiles() {
    try {
      final box = Hive.box(_profilesBox);
      return box.values
          .map((e) => FamilyProfile.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } catch (e) {
      return [];
    }
  }

  static Future<void> deleteProfile(String id) async {
    try {
      final box = Hive.box(_profilesBox);
      await box.delete(id);
    } catch (e) {
      print('❌ ERROR eliminando perfil: $e');
    }
  }

  static Future<void> setCurrentProfile(String id) async {
    try {
      final box = Hive.box(_settingsBox);
      await box.put(_currentProfileId, id);
    } catch (e) {
      print('❌ ERROR estableciendo perfil: $e');
    }
  }

  static FamilyProfile? getCurrentProfile() {
    try {
      final box = Hive.box(_settingsBox);
      final profileId = box.get(_currentProfileId);
      if (profileId == null) return null;

      final profilesBox = Hive.box(_profilesBox);
      final profileData = profilesBox.get(profileId);
      if (profileData != null) {
        return FamilyProfile.fromJson(Map<String, dynamic>.from(profileData));
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  // ==================== NOTIFICACIONES ====================

  static Future<void> saveNotificationSettings(bool enabled) async {
    try {
      final box = Hive.box(_notificationsBox);
      await box.put('enabled', enabled);
    } catch (e) {
      print('❌ ERROR guardando notificaciones: $e');
    }
  }

  static bool getNotificationSettings() {
    try {
      final box = Hive.box(_notificationsBox);
      return box.get('enabled', defaultValue: true);
    } catch (e) {
      return true;
    }
  }

  static Future<void> saveLastCheck(DateTime time) async {
    try {
      final box = Hive.box(_notificationsBox);
      await box.put('lastCheck', time.toIso8601String());
    } catch (e) {
      print('❌ ERROR guardando lastCheck: $e');
    }
  }

  static DateTime? getLastCheck() {
    try {
      final box = Hive.box(_notificationsBox);
      final timeStr = box.get('lastCheck');
      if (timeStr != null) {
        return DateTime.parse(timeStr);
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  // ==================== ESTADÍSTICAS ====================

  static Map<String, dynamic> getUserStats() {
    try {
      final email = _getCurrentUserEmail();
      if (email == null) return {};

      final historyBox = Hive.box(_historyBox);
      final historyKey = 'history_$email';
      final historyData = historyBox.get(historyKey);
      final history = historyData ?? [];

      final favBox = Hive.box(_favoritesBox);
      final favKey = 'favorites_$email';
      final favData = favBox.get(favKey);
      final favorites = favData is Map ? favData.length : 0;

      final allergySettings = getAllergies();

      return {
        'email': email,
        'totalScans': history is List ? history.length : 0,
        'totalFavorites': favorites,
        'totalAllergies': allergySettings.selectedAllergies.length,
        'strictMode': allergySettings.enableStrictMode,
        'traceWarnings': allergySettings.enableTraceWarnings,
      };
    } catch (e) {
      return {};
    }
  }

  static Future<void> clearAllUserData() async {
    try {
      final email = _getCurrentUserEmail();
      if (email == null) return;

      final settingsBox = Hive.box(_settingsBox);
      final historyBox = Hive.box(_historyBox);
      final favBox = Hive.box(_favoritesBox);

      await settingsBox.delete('allergies_$email');
      await historyBox.delete('history_$email');
      await favBox.delete('favorites_$email');
    } catch (e) {
      print('❌ ERROR borrando datos: $e');
    }
  }

  // ==================== HELPER ====================

  static String? _getCurrentUserEmail() {
    try {
      final user = AuthService.getCurrentUser();
      return user?.email;
    } catch (e) {
      return null;
    }
  }
}