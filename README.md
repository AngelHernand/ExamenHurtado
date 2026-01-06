# 📍 GPS Tracker - Aplicación de Rastreo de Ubicación

Aplicación Flutter para rastreo GPS en tiempo real con visualización en mapa, servicio en segundo plano y almacenamiento de historial.

## 📱 Características

### Rastreo de Ubicación
- ✅ **Rastreo en tiempo real** con actualización de coordenadas
- ✅ **Servicio en segundo plano** que continúa funcionando con la app minimizada
- ✅ **Intervalos configurables**: 10 segundos, 60 segundos, 5 minutos
- ✅ **Notificación persistente** mostrando ubicación actual

### Visualización en Mapa
- ✅ **Mapa OpenStreetMap** integrado con flutter_map
- ✅ **Ruta visible** como línea en el mapa mostrando el recorrido
- ✅ **Marcadores** de inicio (verde), intermedios y posición actual
- ✅ **Círculo de precisión** indicando exactitud del GPS

### Almacenamiento
- ✅ **Historial de ubicaciones** guardado en archivo JSON
- ✅ **Pantalla de historial** con lista de ubicaciones agrupadas por fecha
- ✅ **Opción para limpiar** el historial

### Temas Personalizados
- ✅ **Tema Guinda IPN** (#6D1D3A)
- ✅ **Tema Azul ESCOM** (#1A4B8C)
- ✅ **Modo claro y oscuro** para cada tema

## 🛠️ Tecnologías Utilizadas

| Paquete | Versión | Descripción |
|---------|---------|-------------|
| flutter_map | ^7.0.2 | Mapas OpenStreetMap |
| geolocator | ^13.0.2 | Servicios de ubicación GPS |
| flutter_background_service | ^5.1.0 | Servicio en segundo plano |
| flutter_local_notifications | ^18.0.1 | Notificaciones locales |
| provider | ^6.1.2 | Gestión de estado |
| shared_preferences | ^2.3.5 | Almacenamiento de preferencias |
| path_provider | ^2.1.5 | Acceso a sistema de archivos |
| latlong2 | ^0.9.1 | Manejo de coordenadas |
| permission_handler | ^11.3.1 | Gestión de permisos |

## 📋 Requisitos

- Flutter SDK >= 3.9.2
- Android SDK 24+ (Android 7.0 Nougat)
- Permisos de ubicación (foreground y background)
- Permisos de notificación (Android 13+)

## 🚀 Instalación

1. **Clonar el repositorio**
```bash
git clone https://github.com/AngelHernand/ExamenHurtado.git
cd ExamenHurtado
```

2. **Instalar dependencias**
```bash
flutter pub get
```

3. **Ejecutar la aplicación**
```bash
flutter run
```

## 📱 Permisos Requeridos

La aplicación solicita los siguientes permisos:

### Android
- `ACCESS_FINE_LOCATION` - Ubicación precisa
- `ACCESS_COARSE_LOCATION` - Ubicación aproximada
- `ACCESS_BACKGROUND_LOCATION` - Ubicación en segundo plano
- `FOREGROUND_SERVICE` - Servicio en primer plano
- `FOREGROUND_SERVICE_LOCATION` - Servicio de ubicación
- `POST_NOTIFICATIONS` - Mostrar notificaciones
- `RECEIVE_BOOT_COMPLETED` - Reiniciar servicio al encender

## 📁 Estructura del Proyecto

```
lib/
├── main.dart                    # Punto de entrada
├── models/
│   ├── app_settings.dart        # Modelo de configuración
│   └── location_data.dart       # Modelo de datos de ubicación
├── providers/
│   └── app_state_provider.dart  # Provider para estado global
├── screens/
│   ├── home_screen.dart         # Pantalla principal con mapa
│   └── history_screen.dart      # Pantalla de historial
├── services/
│   ├── background_service.dart  # Servicio en segundo plano
│   ├── location_service.dart    # Servicio de ubicación
│   ├── preferences_service.dart # Servicio de preferencias
│   └── storage_service.dart     # Servicio de almacenamiento
└── theme/
    └── app_theme.dart           # Definición de temas
```

## 🎨 Temas Disponibles

### Tema Guinda (IPN)
- Color primario: `#6D1D3A`
- Inspirado en los colores del Instituto Politécnico Nacional

### Tema Azul (ESCOM)
- Color primario: `#1A4B8C`
- Inspirado en los colores de la Escuela Superior de Cómputo

## 📸 Uso

1. **Iniciar la app** - Se mostrará el mapa con tu ubicación actual
2. **Presionar "Iniciar"** - Comienza el rastreo GPS
3. **Ver la ruta** - El mapa mostrará una línea con tu recorrido
4. **Configurar intervalo** - Selecciona cada cuánto se actualiza (10s, 60s, 5min)
5. **Ver historial** - Presiona "Historial" para ver todas las ubicaciones guardadas
6. **Cambiar tema** - Abre configuración para cambiar entre Guinda y Azul

## 👨‍💻 Autor

**Angel Hernández**

## 📄 Licencia

Este proyecto es parte de un examen académico.

---

Desarrollado con ❤️ usando Flutter
