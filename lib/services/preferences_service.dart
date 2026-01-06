import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/app_settings.dart';

/// Servicio para gestionar las preferencias de la aplicación
class PreferencesService {
  static const String _settingsKey = 'app_settings';
  
  SharedPreferences? _prefs;

  /// Inicializa SharedPreferences
  Future<void> init() async {
    _prefs ??= await SharedPreferences.getInstance();
  }

  /// Obtiene la configuración actual
  Future<AppSettings> getSettings() async {
    await init();
    final jsonString = _prefs?.getString(_settingsKey);
    
    if (jsonString == null) {
      return AppSettings();
    }

    try {
      final json = jsonDecode(jsonString) as Map<String, dynamic>;
      return AppSettings.fromJson(json);
    } catch (e) {
      return AppSettings();
    }
  }

  /// Guarda la configuración
  Future<void> saveSettings(AppSettings settings) async {
    await init();
    final jsonString = jsonEncode(settings.toJson());
    await _prefs?.setString(_settingsKey, jsonString);
  }

  /// Actualiza el intervalo de actualización
  Future<void> setUpdateInterval(UpdateInterval interval) async {
    final settings = await getSettings();
    await saveSettings(settings.copyWith(updateInterval: interval));
  }

  /// Actualiza el tema
  Future<void> setTheme(AppThemeType theme) async {
    final settings = await getSettings();
    await saveSettings(settings.copyWith(themeType: theme));
  }

  /// Actualiza la visibilidad de notificaciones
  Future<void> setShowNotification(bool show) async {
    final settings = await getSettings();
    await saveSettings(settings.copyWith(showNotification: show));
  }

  /// Actualiza el estado de rastreo
  Future<void> setTracking(bool isTracking) async {
    final settings = await getSettings();
    await saveSettings(settings.copyWith(isTracking: isTracking));
  }
}
