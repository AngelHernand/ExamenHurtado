import 'dart:async';
import 'dart:io';
import 'package:geolocator/geolocator.dart';
import '../models/location_data.dart';

/// Servicio para obtener la ubicación del dispositivo
class LocationService {
  StreamSubscription<Position>? _positionSubscription;
  final StreamController<LocationData> _locationController =
      StreamController<LocationData>.broadcast();
  
  // Configuración para Android con mayor precisión
  AndroidSettings get _androidSettings => AndroidSettings(
    accuracy: LocationAccuracy.best,
    distanceFilter: 0,
    forceLocationManager: false,
    intervalDuration: const Duration(seconds: 1),
    useMSLAltitude: false,
  );

  /// Stream de actualizaciones de ubicación
  Stream<LocationData> get locationStream => _locationController.stream;

  /// Verifica si los servicios de ubicación están habilitados
  Future<bool> isLocationServiceEnabled() async {
    return await Geolocator.isLocationServiceEnabled();
  }

  /// Solicita permisos de ubicación
  Future<LocationPermission> requestPermission() async {
    LocationPermission permission = await Geolocator.checkPermission();
    
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    
    return permission;
  }

  /// Verifica si tenemos los permisos necesarios
  Future<bool> hasPermission() async {
    final permission = await Geolocator.checkPermission();
    return permission == LocationPermission.always ||
        permission == LocationPermission.whileInUse;
  }

  /// Obtiene la ubicación actual con máxima precisión
  Future<LocationData?> getCurrentLocation() async {
    try {
      final permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return null;
      }

      // Verificar si el servicio de ubicación está habilitado
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        print('Servicio de ubicación deshabilitado');
        return null;
      }

      Position position;
      
      if (Platform.isAndroid) {
        // En Android, usar configuración específica para mayor precisión
        position = await Geolocator.getCurrentPosition(
          locationSettings: _androidSettings,
        );
      } else {
        // Para otras plataformas
        position = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.best,
            timeLimit: Duration(seconds: 30),
          ),
        );
      }

      print('📍 Ubicación obtenida: ${position.latitude}, ${position.longitude}');
      print('📍 Precisión: ${position.accuracy}m');
      print('📍 Proveedor: ${position.isMocked ? "SIMULADA" : "GPS REAL"}');

      return LocationData(
        latitude: position.latitude,
        longitude: position.longitude,
        timestamp: DateTime.now(),
        accuracy: position.accuracy,
      );
    } catch (e) {
      print('Error obteniendo ubicación: $e');
      return null;
    }
  }

  /// Inicia el rastreo continuo de ubicación
  void startTracking({required int intervalSeconds}) {
    stopTracking();

    late LocationSettings locationSettings;
    
    if (Platform.isAndroid) {
      locationSettings = AndroidSettings(
        accuracy: LocationAccuracy.best,
        distanceFilter: 0,
        forceLocationManager: false,
        intervalDuration: Duration(seconds: intervalSeconds),
        useMSLAltitude: false,
      );
    } else if (Platform.isIOS) {
      locationSettings = AppleSettings(
        accuracy: LocationAccuracy.best,
        activityType: ActivityType.fitness,
        distanceFilter: 0,
        pauseLocationUpdatesAutomatically: false,
        showBackgroundLocationIndicator: true,
      );
    } else {
      locationSettings = LocationSettings(
        accuracy: LocationAccuracy.best,
        distanceFilter: 0,
        timeLimit: Duration(seconds: intervalSeconds + 5),
      );
    }

    _positionSubscription = Geolocator.getPositionStream(
      locationSettings: locationSettings,
    ).listen(
      (Position position) {
        print('📍 Stream ubicación: ${position.latitude}, ${position.longitude}');
        final locationData = LocationData(
          latitude: position.latitude,
          longitude: position.longitude,
          timestamp: DateTime.now(),
          accuracy: position.accuracy,
        );
        _locationController.add(locationData);
      },
      onError: (error) {
        print('Error en stream de ubicación: $error');
      },
    );
  }

  /// Detiene el rastreo de ubicación
  void stopTracking() {
    _positionSubscription?.cancel();
    _positionSubscription = null;
  }

  /// Libera los recursos
  void dispose() {
    stopTracking();
    _locationController.close();
  }

  /// Abre la configuración de ubicación del dispositivo
  Future<bool> openLocationSettings() async {
    return await Geolocator.openLocationSettings();
  }

  /// Abre la configuración de la aplicación
  Future<bool> openAppSettings() async {
    return await Geolocator.openAppSettings();
  }
}
