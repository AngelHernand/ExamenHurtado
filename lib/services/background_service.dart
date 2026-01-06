import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/location_data.dart';
import 'storage_service.dart';

/// Servicio para el rastreo en segundo plano
class BackgroundService {
  static const String _notificationChannelId = 'gps_tracker_foreground';
  static const String _notificationChannelName = 'GPS Tracker Rastreo';
  static const int _notificationId = 888;

  static final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();

  /// Inicializa el servicio en segundo plano
  static Future<void> initialize() async {
    final service = FlutterBackgroundService();

    // Inicializar plugin de notificaciones locales
    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    
    const InitializationSettings initializationSettings = InitializationSettings(
      android: initializationSettingsAndroid,
    );
    
    await _notifications.initialize(initializationSettings);

    // Crear canal de notificaciones con alta prioridad
    final AndroidFlutterLocalNotificationsPlugin? androidPlugin = 
        _notifications.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    
    if (androidPlugin != null) {
      await androidPlugin.createNotificationChannel(
        const AndroidNotificationChannel(
          _notificationChannelId,
          _notificationChannelName,
          description: 'Notificación de rastreo GPS activo',
          importance: Importance.high,
          playSound: false,
          enableVibration: false,
          showBadge: true,
        ),
      );
    }

    await service.configure(
      androidConfiguration: AndroidConfiguration(
        onStart: onStart,
        autoStart: false,
        isForegroundMode: true,
        notificationChannelId: _notificationChannelId,
        initialNotificationTitle: '📍 GPS Tracker',
        initialNotificationContent: 'Iniciando rastreo...',
        foregroundServiceNotificationId: _notificationId,
        foregroundServiceTypes: [AndroidForegroundType.location],
      ),
      iosConfiguration: IosConfiguration(
        autoStart: false,
        onForeground: onStart,
        onBackground: onIosBackground,
      ),
    );
  }

  /// Inicia el servicio
  static Future<void> startService({
    required int intervalSeconds,
    required bool showNotification,
  }) async {
    final service = FlutterBackgroundService();
    
    // Guardar configuración
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('interval_seconds', intervalSeconds);
    await prefs.setBool('show_notification', showNotification);
    
    await service.startService();
  }

  /// Detiene el servicio
  static Future<void> stopService() async {
    final service = FlutterBackgroundService();
    service.invoke('stop');
  }

  /// Verifica si el servicio está ejecutándose
  static Future<bool> isRunning() async {
    final service = FlutterBackgroundService();
    return await service.isRunning();
  }

  /// Actualiza el intervalo de rastreo
  static Future<void> updateInterval(int intervalSeconds) async {
    final service = FlutterBackgroundService();
    service.invoke('updateInterval', {'interval': intervalSeconds});
  }

  /// Actualiza la visibilidad de la notificación
  static Future<void> updateNotificationVisibility(bool show) async {
    final service = FlutterBackgroundService();
    service.invoke('updateNotification', {'show': show});
  }
}

/// Callback para iOS en segundo plano
@pragma('vm:entry-point')
Future<bool> onIosBackground(ServiceInstance service) async {
  WidgetsFlutterBinding.ensureInitialized();
  DartPluginRegistrant.ensureInitialized();
  return true;
}

/// Punto de entrada del servicio
@pragma('vm:entry-point')
void onStart(ServiceInstance service) async {
  DartPluginRegistrant.ensureInitialized();

  final prefs = await SharedPreferences.getInstance();
  int intervalSeconds = prefs.getInt('interval_seconds') ?? 10;
  bool showNotification = prefs.getBool('show_notification') ?? true;

  final storageService = StorageService();
  Timer? locationTimer;

  // Función para obtener y guardar ubicación
  Future<void> updateLocation() async {
    try {
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );

      final locationData = LocationData(
        latitude: position.latitude,
        longitude: position.longitude,
        timestamp: DateTime.now(),
        accuracy: position.accuracy,
      );

      // Guardar en archivo
      await storageService.saveLocation(locationData);

      // Enviar actualización a la app
      service.invoke('onLocationUpdate', locationData.toJson());

      // Actualizar notificación - siempre actualizar para mostrar progreso
      if (service is AndroidServiceInstance) {
        final timestamp = DateTime.now();
        final timeStr = '${timestamp.hour.toString().padLeft(2, '0')}:${timestamp.minute.toString().padLeft(2, '0')}:${timestamp.second.toString().padLeft(2, '0')}';
        
        service.setForegroundNotificationInfo(
          title: '📍 GPS Tracker - Rastreando',
          content: 'Lat: ${position.latitude.toStringAsFixed(6)}, Lng: ${position.longitude.toStringAsFixed(6)} | $timeStr',
        );
      }
    } catch (e) {
      print('Error en servicio de ubicación: $e');
    }
  }

  // Iniciar timer
  void startTimer() {
    locationTimer?.cancel();
    locationTimer = Timer.periodic(
      Duration(seconds: intervalSeconds),
      (_) => updateLocation(),
    );
    // Primera actualización inmediata
    updateLocation();
  }

  startTimer();

  // Escuchar comandos
  service.on('stop').listen((event) {
    locationTimer?.cancel();
    service.stopSelf();
  });

  service.on('updateInterval').listen((event) {
    if (event != null && event['interval'] != null) {
      intervalSeconds = event['interval'] as int;
      prefs.setInt('interval_seconds', intervalSeconds);
      startTimer();
    }
  });

  service.on('updateNotification').listen((event) {
    if (event != null && event['show'] != null) {
      showNotification = event['show'] as bool;
      prefs.setBool('show_notification', showNotification);
    }
  });
}
