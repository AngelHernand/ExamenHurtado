import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../models/app_settings.dart';
import '../models/location_data.dart';
import '../providers/app_state_provider.dart';
import '../services/background_service.dart';
import '../services/location_service.dart';
import '../services/storage_service.dart';
import 'history_screen.dart';

/// Pantalla principal con mapa y controles de rastreo
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  final LocationService _locationService = LocationService();
  final StorageService _storageService = StorageService();
  MapController? _mapController;
  bool _mapReady = false;

  LocationData? _currentLocation;
  List<LocationData> _routeHistory = [];
  bool _isTracking = false;
  bool _isLoading = true;
  String? _errorMessage;

  StreamSubscription? _locationSubscription;
  StreamSubscription? _backgroundServiceSubscription;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initialize();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _locationSubscription?.cancel();
    _backgroundServiceSubscription?.cancel();
    _locationService.dispose();
    _mapController?.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _loadRouteHistory();
      _checkTrackingStatus();
    }
  }

  Future<void> _initialize() async {
    setState(() => _isLoading = true);

    // Solicitar permisos de notificación (Android 13+)
    await _requestNotificationPermission();

    // Verificar permisos de ubicación
    final hasPermission = await _checkAndRequestPermissions();
    if (!hasPermission) {
      setState(() {
        _isLoading = false;
        _errorMessage = 'Se requieren permisos de ubicación para usar la app';
      });
      return;
    }

    // Obtener ubicación actual
    await _getCurrentLocation();

    // Cargar historial de ruta
    await _loadRouteHistory();

    // Verificar estado del servicio
    await _checkTrackingStatus();

    // Escuchar actualizaciones del servicio en segundo plano
    _listenToBackgroundService();

    setState(() => _isLoading = false);
  }

  Future<bool> _checkAndRequestPermissions() async {
    // Verificar si el servicio de ubicación está habilitado
    final serviceEnabled = await _locationService.isLocationServiceEnabled();
    if (!serviceEnabled) {
      if (mounted) {
        final result = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('GPS Deshabilitado'),
            content: const Text(
                'El servicio de ubicación está deshabilitado. ¿Desea habilitarlo?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancelar'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Configuración'),
              ),
            ],
          ),
        );
        if (result == true) {
          await _locationService.openLocationSettings();
        }
      }
      return false;
    }

    // Verificar y solicitar permisos
    LocationPermission permission = await Geolocator.checkPermission();

    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        return false;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      if (mounted) {
        final result = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Permisos Denegados'),
            content: const Text(
                'Los permisos de ubicación fueron denegados permanentemente. '
                'Por favor, habilítelos en la configuración de la aplicación.'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancelar'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Configuración'),
              ),
            ],
          ),
        );
        if (result == true) {
          await _locationService.openAppSettings();
        }
      }
      return false;
    }

    return true;
  }

  /// Solicita permisos de notificación (Android 13+)
  Future<void> _requestNotificationPermission() async {
    final FlutterLocalNotificationsPlugin notifications = FlutterLocalNotificationsPlugin();
    final AndroidFlutterLocalNotificationsPlugin? androidPlugin =
        notifications.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    
    if (androidPlugin != null) {
      await androidPlugin.requestNotificationsPermission();
    }
  }

  Future<void> _getCurrentLocation() async {
    try {
      final location = await _locationService.getCurrentLocation();
      if (location != null && mounted) {
        setState(() {
          _currentLocation = location;
          _errorMessage = null;
        });
        _moveMapToLocation(location);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Error al obtener ubicación: $e';
        });
      }
    }
  }

  void _moveMapToLocation(LocationData location) {
    if (_mapReady && _mapController != null) {
      try {
        _mapController!.move(
          LatLng(location.latitude, location.longitude),
          16.0,
        );
      } catch (e) {
        // El mapa aún no está listo
      }
    }
  }

  Future<void> _loadRouteHistory() async {
    final history = await _storageService.getLocationHistory();
    if (mounted) {
      setState(() {
        _routeHistory = history;
      });
    }
  }

  Future<void> _checkTrackingStatus() async {
    final isRunning = await BackgroundService.isRunning();
    if (mounted) {
      setState(() {
        _isTracking = isRunning;
      });
      
      context.read<AppStateProvider>().setTracking(isRunning);
    }
  }

  void _listenToBackgroundService() {
    final service = FlutterBackgroundService();
    _backgroundServiceSubscription = service.on('onLocationUpdate').listen((event) {
      if (event != null && mounted) {
        final locationData = LocationData.fromJson(event);
        setState(() {
          _currentLocation = locationData;
          _routeHistory.add(locationData);
        });
        
        _moveMapToLocation(locationData);
      }
    });
  }

  Future<void> _startTracking() async {
    final appState = context.read<AppStateProvider>();
    
    // Verificar permisos nuevamente
    final hasPermission = await _checkAndRequestPermissions();
    if (!hasPermission) return;

    try {
      // Guardar ubicación actual como primer punto de la ruta
      if (_currentLocation != null) {
        await _storageService.saveLocation(_currentLocation!);
        setState(() {
          if (!_routeHistory.contains(_currentLocation)) {
            _routeHistory.add(_currentLocation!);
          }
        });
      }
      
      await BackgroundService.startService(
        intervalSeconds: appState.updateInterval.seconds,
        showNotification: appState.showNotification,
      );

      setState(() {
        _isTracking = true;
        _errorMessage = null;
      });

      appState.setTracking(true);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
                'Rastreo iniciado - Intervalo: ${appState.updateInterval.displayName}'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Error al iniciar rastreo: $e';
      });
    }
  }

  Future<void> _stopTracking() async {
    try {
      await BackgroundService.stopService();

      setState(() {
        _isTracking = false;
      });

      context.read<AppStateProvider>().setTracking(false);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Rastreo detenido'),
            backgroundColor: Colors.orange,
          ),
        );
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Error al detener rastreo: $e';
      });
    }
  }

  void _showSettingsDialog() {
    final appState = context.read<AppStateProvider>();
    
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => _SettingsSheet(
        currentInterval: appState.updateInterval,
        currentTheme: appState.themeType,
        showNotification: appState.showNotification,
        onIntervalChanged: (interval) async {
          await appState.setUpdateInterval(interval);
          if (_isTracking) {
            await BackgroundService.updateInterval(interval.seconds);
          }
        },
        onThemeChanged: (theme) async {
          await appState.setTheme(theme);
        },
        onNotificationChanged: (show) async {
          await appState.setShowNotification(show);
          if (_isTracking) {
            await BackgroundService.updateNotificationVisibility(show);
          }
        },
      ),
    );
  }

  Future<void> _clearHistory() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Limpiar Historial'),
        content: const Text(
            '¿Está seguro de que desea eliminar todo el historial de ubicaciones?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await _storageService.clearHistory();
      setState(() {
        _routeHistory = [];
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Historial eliminado'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _onMapReady() {
    setState(() {
      _mapReady = true;
    });
    
    // Mover al a ubicación actual si ya la tenemos
    if (_currentLocation != null) {
      Future.delayed(const Duration(milliseconds: 100), () {
        _moveMapToLocation(_currentLocation!);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('GPS Tracker'),
        actions: [
          // Indicador de estado de rastreo
          Container(
            margin: const EdgeInsets.only(right: 8),
            child: Row(
              children: [
                Icon(
                  _isTracking ? Icons.gps_fixed : Icons.gps_off,
                  color: _isTracking ? Colors.greenAccent : Colors.white70,
                ),
                const SizedBox(width: 4),
                Text(
                  _isTracking ? 'Activo' : 'Inactivo',
                  style: TextStyle(
                    color: _isTracking ? Colors.greenAccent : Colors.white70,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: _showSettingsDialog,
            tooltip: 'Configuración',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // Mapa
                Expanded(
                  flex: 3,
                  child: _buildMap(),
                ),
                // Panel de información
                Container(
                  decoration: BoxDecoration(
                    color: theme.cardColor,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.1),
                        blurRadius: 10,
                        offset: const Offset(0, -2),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Coordenadas actuales
                      _buildCoordinatesPanel(),
                      const Divider(height: 1),
                      // Controles
                      _buildControlsPanel(),
                    ],
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildMap() {
    // Usar ubicación actual o Ciudad de México como default
    final initialCenter = _currentLocation != null
        ? LatLng(_currentLocation!.latitude, _currentLocation!.longitude)
        : const LatLng(19.4326, -99.1332);

    // Construir puntos de la ruta incluyendo la ubicación actual
    final routePoints = _routeHistory
        .map((loc) => LatLng(loc.latitude, loc.longitude))
        .toList();
    
    // Agregar ubicación actual al final si existe y es diferente al último punto
    if (_currentLocation != null) {
      final currentPoint = LatLng(_currentLocation!.latitude, _currentLocation!.longitude);
      if (routePoints.isEmpty || routePoints.last != currentPoint) {
        routePoints.add(currentPoint);
      }
    }

    return FlutterMap(
      mapController: _mapController ??= MapController(),
      options: MapOptions(
        initialCenter: initialCenter,
        initialZoom: 16.0,
        minZoom: 3.0,
        maxZoom: 19.0,
        onMapReady: _onMapReady,
      ),
      children: [
        // Capa de mapa base (OpenStreetMap)
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'com.example.gps_tracker',
        ),
        // Línea de la ruta - borde negro para mejor visibilidad
        if (routePoints.length >= 2)
          PolylineLayer(
            polylines: [
              // Borde de la ruta (más grueso y oscuro)
              Polyline(
                points: routePoints,
                strokeWidth: 8.0,
                color: Colors.black.withValues(alpha: 0.5),
              ),
              // Línea principal de la ruta
              Polyline(
                points: routePoints,
                strokeWidth: 5.0,
                color: Theme.of(context).colorScheme.primary,
              ),
            ],
          ),
        // Marcadores
        MarkerLayer(
          markers: _buildMarkers(routePoints),
        ),
      ],
    );
  }

  List<Marker> _buildMarkers(List<LatLng> routePoints) {
    final markers = <Marker>[];
    
    // Marcador de inicio de ruta (verde)
    if (routePoints.isNotEmpty) {
      markers.add(
        Marker(
          point: routePoints.first,
          width: 20,
          height: 20,
          child: Container(
            decoration: BoxDecoration(
              color: Colors.green,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 2),
            ),
          ),
        ),
      );
    }

    // Marcadores intermedios pequeños
    for (int i = 1; i < routePoints.length - 1; i++) {
      markers.add(
        Marker(
          point: routePoints[i],
          width: 8,
          height: 8,
          child: Container(
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.secondary.withValues(alpha: 0.6),
              shape: BoxShape.circle,
            ),
          ),
        ),
      );
    }

    // Marcador de posición actual (principal)
    if (_currentLocation != null) {
      markers.add(
        Marker(
          point: LatLng(_currentLocation!.latitude, _currentLocation!.longitude),
          width: 50,
          height: 50,
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Círculo de precisión
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.2),
                  shape: BoxShape.circle,
                ),
              ),
              // Marcador central
              Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primary,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 3),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.3),
                      blurRadius: 4,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

    return markers;
  }

  Widget _buildCoordinatesPanel() {
    final theme = Theme.of(context);
    
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildCoordinateItem(
                'Latitud',
                _currentLocation?.latitude.toStringAsFixed(6) ?? '--',
                Icons.north,
              ),
              Container(
                height: 40,
                width: 1,
                color: theme.dividerColor,
              ),
              _buildCoordinateItem(
                'Longitud',
                _currentLocation?.longitude.toStringAsFixed(6) ?? '--',
                Icons.east,
              ),
              Container(
                height: 40,
                width: 1,
                color: theme.dividerColor,
              ),
              _buildCoordinateItem(
                'Precisión',
                _currentLocation != null
                    ? '${_currentLocation!.accuracy.toStringAsFixed(1)} m'
                    : '--',
                Icons.my_location,
              ),
            ],
          ),
          if (_errorMessage != null) ...[
            const SizedBox(height: 8),
            Text(
              _errorMessage!,
              style: const TextStyle(color: Colors.red, fontSize: 12),
              textAlign: TextAlign.center,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildCoordinateItem(String label, String value, IconData icon) {
    final theme = Theme.of(context);
    
    return Column(
      children: [
        Icon(icon, size: 18, color: theme.colorScheme.primary),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            color: theme.textTheme.bodySmall?.color,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: theme.colorScheme.primary,
          ),
        ),
      ],
    );
  }

  Widget _buildControlsPanel() {
    final appState = context.watch<AppStateProvider>();
    
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // Selector de intervalo
          Row(
            children: [
              const Text('Intervalo: '),
              const SizedBox(width: 8),
              Expanded(
                child: SegmentedButton<UpdateInterval>(
                  selected: {appState.updateInterval},
                  onSelectionChanged: (selected) async {
                    final interval = selected.first;
                    await appState.setUpdateInterval(interval);
                    if (_isTracking) {
                      await BackgroundService.updateInterval(interval.seconds);
                    }
                  },
                  segments: UpdateInterval.values.map((interval) {
                    return ButtonSegment(
                      value: interval,
                      label: Text(
                        interval == UpdateInterval.seconds10
                            ? '10s'
                            : interval == UpdateInterval.seconds60
                                ? '60s'
                                : '5min',
                        style: const TextStyle(fontSize: 12),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Botones de control
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _isTracking ? _stopTracking : _startTracking,
                  icon: Icon(_isTracking ? Icons.stop : Icons.play_arrow),
                  label: Text(_isTracking ? 'Detener' : 'Iniciar'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _isTracking ? Colors.red : Colors.green,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const HistoryScreen(),
                      ),
                    );
                  },
                  icon: const Icon(Icons.history),
                  label: Text('Historial (${_routeHistory.length})'),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          // Botón para limpiar historial
          if (_routeHistory.isNotEmpty)
            TextButton.icon(
              onPressed: _clearHistory,
              icon: const Icon(Icons.delete_outline, size: 18),
              label: const Text('Limpiar historial'),
              style: TextButton.styleFrom(foregroundColor: Colors.red),
            ),
        ],
      ),
    );
  }
}

/// Hoja de configuración
class _SettingsSheet extends StatefulWidget {
  final UpdateInterval currentInterval;
  final AppThemeType currentTheme;
  final bool showNotification;
  final Function(UpdateInterval) onIntervalChanged;
  final Function(AppThemeType) onThemeChanged;
  final Function(bool) onNotificationChanged;

  const _SettingsSheet({
    required this.currentInterval,
    required this.currentTheme,
    required this.showNotification,
    required this.onIntervalChanged,
    required this.onThemeChanged,
    required this.onNotificationChanged,
  });

  @override
  State<_SettingsSheet> createState() => _SettingsSheetState();
}

class _SettingsSheetState extends State<_SettingsSheet> {
  late AppThemeType _selectedTheme;
  late bool _showNotification;

  @override
  void initState() {
    super.initState();
    _selectedTheme = widget.currentTheme;
    _showNotification = widget.showNotification;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Configuración',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          const SizedBox(height: 20),
          // Tema
          Text(
            'Tema de la aplicación',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          ...AppThemeType.values.map((theme) {
            return RadioListTile<AppThemeType>(
              value: theme,
              groupValue: _selectedTheme,
              title: Text(theme.displayName),
              onChanged: (value) {
                if (value != null) {
                  setState(() => _selectedTheme = value);
                  widget.onThemeChanged(value);
                }
              },
              secondary: Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: theme == AppThemeType.guinda
                      ? const Color(0xFF6D1D3A)
                      : const Color(0xFF1A4B8C),
                  shape: BoxShape.circle,
                ),
              ),
            );
          }),
          const Divider(),
          // Notificación
          SwitchListTile(
            title: const Text('Mostrar notificación'),
            subtitle: const Text('Notificación persistente durante el rastreo'),
            value: _showNotification,
            onChanged: (value) {
              setState(() => _showNotification = value);
              widget.onNotificationChanged(value);
            },
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}
