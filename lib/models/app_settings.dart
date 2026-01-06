/// Enumeración para los intervalos de actualización
enum UpdateInterval {
  seconds10(10, '10 segundos'),
  seconds60(60, '60 segundos'),
  minutes5(300, '5 minutos');

  final int seconds;
  final String displayName;

  const UpdateInterval(this.seconds, this.displayName);
}

/// Enumeración para los temas de la aplicación
enum AppThemeType {
  guinda('Tema Guinda (IPN)'),
  azul('Tema Azul (ESCOM)');

  final String displayName;

  const AppThemeType(this.displayName);
}

/// Clase para almacenar la configuración de la aplicación
class AppSettings {
  final UpdateInterval updateInterval;
  final AppThemeType themeType;
  final bool showNotification;
  final bool isTracking;

  AppSettings({
    this.updateInterval = UpdateInterval.seconds10,
    this.themeType = AppThemeType.guinda,
    this.showNotification = true,
    this.isTracking = false,
  });

  AppSettings copyWith({
    UpdateInterval? updateInterval,
    AppThemeType? themeType,
    bool? showNotification,
    bool? isTracking,
  }) {
    return AppSettings(
      updateInterval: updateInterval ?? this.updateInterval,
      themeType: themeType ?? this.themeType,
      showNotification: showNotification ?? this.showNotification,
      isTracking: isTracking ?? this.isTracking,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'updateInterval': updateInterval.index,
      'themeType': themeType.index,
      'showNotification': showNotification,
      'isTracking': isTracking,
    };
  }

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    return AppSettings(
      updateInterval: UpdateInterval.values[json['updateInterval'] as int? ?? 0],
      themeType: AppThemeType.values[json['themeType'] as int? ?? 0],
      showNotification: json['showNotification'] as bool? ?? true,
      isTracking: json['isTracking'] as bool? ?? false,
    );
  }
}
