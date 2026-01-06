import 'package:flutter/material.dart';
import '../models/app_settings.dart';
import '../services/preferences_service.dart';
import '../theme/app_theme.dart';

/// Provider para gestionar el estado de la aplicación
class AppStateProvider extends ChangeNotifier {
  final PreferencesService _preferencesService = PreferencesService();
  
  AppSettings _settings = AppSettings();
  bool _isLoading = true;

  AppSettings get settings => _settings;
  bool get isLoading => _isLoading;
  
  AppThemeType get themeType => _settings.themeType;
  UpdateInterval get updateInterval => _settings.updateInterval;
  bool get showNotification => _settings.showNotification;
  bool get isTracking => _settings.isTracking;

  /// Obtiene el tema claro actual
  ThemeData get lightTheme => AppTheme.getLightTheme(_settings.themeType);
  
  /// Obtiene el tema oscuro actual
  ThemeData get darkTheme => AppTheme.getDarkTheme(_settings.themeType);

  /// Inicializa el provider cargando la configuración guardada
  Future<void> initialize() async {
    _isLoading = true;
    notifyListeners();

    _settings = await _preferencesService.getSettings();
    
    _isLoading = false;
    notifyListeners();
  }

  /// Cambia el tema de la aplicación
  Future<void> setTheme(AppThemeType theme) async {
    _settings = _settings.copyWith(themeType: theme);
    await _preferencesService.saveSettings(_settings);
    notifyListeners();
  }

  /// Cambia el intervalo de actualización
  Future<void> setUpdateInterval(UpdateInterval interval) async {
    _settings = _settings.copyWith(updateInterval: interval);
    await _preferencesService.saveSettings(_settings);
    notifyListeners();
  }

  /// Cambia la visibilidad de la notificación
  Future<void> setShowNotification(bool show) async {
    _settings = _settings.copyWith(showNotification: show);
    await _preferencesService.saveSettings(_settings);
    notifyListeners();
  }

  /// Cambia el estado de rastreo
  Future<void> setTracking(bool isTracking) async {
    _settings = _settings.copyWith(isTracking: isTracking);
    await _preferencesService.saveSettings(_settings);
    notifyListeners();
  }

  /// Actualiza toda la configuración
  Future<void> updateSettings(AppSettings settings) async {
    _settings = settings;
    await _preferencesService.saveSettings(_settings);
    notifyListeners();
  }
}
