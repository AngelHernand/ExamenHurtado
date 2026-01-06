import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import '../models/location_data.dart';

/// Servicio para almacenar y recuperar el historial de ubicaciones en formato JSON
class StorageService {
  static const String _fileName = 'location_history.json';

  /// Obtiene el directorio de documentos de la aplicación
  Future<Directory> get _localDirectory async {
    return await getApplicationDocumentsDirectory();
  }

  /// Obtiene el archivo de historial
  Future<File> get _localFile async {
    final directory = await _localDirectory;
    return File('${directory.path}/$_fileName');
  }

  /// Guarda una nueva ubicación en el historial
  Future<void> saveLocation(LocationData location) async {
    try {
      final locations = await getLocationHistory();
      locations.add(location);
      await _saveLocations(locations);
    } catch (e) {
      print('Error al guardar ubicación: $e');
      rethrow;
    }
  }

  /// Guarda una lista de ubicaciones
  Future<void> _saveLocations(List<LocationData> locations) async {
    try {
      final file = await _localFile;
      final jsonData = locations.map((loc) => loc.toJson()).toList();
      await file.writeAsString(jsonEncode(jsonData));
    } catch (e) {
      print('Error al guardar ubicaciones: $e');
      rethrow;
    }
  }

  /// Obtiene el historial completo de ubicaciones
  Future<List<LocationData>> getLocationHistory() async {
    try {
      final file = await _localFile;
      
      if (!await file.exists()) {
        return [];
      }

      final contents = await file.readAsString();
      if (contents.isEmpty) {
        return [];
      }

      final List<dynamic> jsonData = jsonDecode(contents);
      return jsonData
          .map((json) => LocationData.fromJson(json as Map<String, dynamic>))
          .toList();
    } catch (e) {
      print('Error al leer historial: $e');
      return [];
    }
  }

  /// Limpia todo el historial de ubicaciones
  Future<void> clearHistory() async {
    try {
      final file = await _localFile;
      if (await file.exists()) {
        await file.delete();
      }
    } catch (e) {
      print('Error al limpiar historial: $e');
      rethrow;
    }
  }

  /// Obtiene el número de ubicaciones guardadas
  Future<int> getLocationCount() async {
    final locations = await getLocationHistory();
    return locations.length;
  }

  /// Exporta el historial a una cadena JSON formateada
  Future<String> exportToJson() async {
    final locations = await getLocationHistory();
    final jsonData = locations.map((loc) => loc.toJson()).toList();
    return const JsonEncoder.withIndent('  ').convert(jsonData);
  }
}
