import 'package:flutter/material.dart';
import '../models/app_settings.dart';

/// Proveedor de temas para la aplicación
/// Incluye temas Guinda (IPN) y Azul (ESCOM) con soporte para modo claro/oscuro
class AppTheme {
  // Colores del tema Guinda (IPN)
  static const Color _guindaPrimary = Color(0xFF6D1D3A);
  static const Color _guindaSecondary = Color(0xFF8B2346);
  static const Color _guindaAccent = Color(0xFFB8293E);
  static const Color _guindaLight = Color(0xFFA64D6C);
  static const Color _guindaDark = Color(0xFF4A1428);

  // Colores del tema Azul (ESCOM)
  static const Color _azulPrimary = Color(0xFF1A4B8C);
  static const Color _azulSecondary = Color(0xFF2563A8);
  static const Color _azulAccent = Color(0xFF3B82F6);
  static const Color _azulLight = Color(0xFF5B9BD5);
  static const Color _azulDark = Color(0xFF0D3A6A);

  /// Obtiene el tema claro para el tipo especificado
  static ThemeData getLightTheme(AppThemeType type) {
    switch (type) {
      case AppThemeType.guinda:
        return _buildLightTheme(
          primary: _guindaPrimary,
          secondary: _guindaSecondary,
          accent: _guindaAccent,
          light: _guindaLight,
          dark: _guindaDark,
          name: 'Guinda',
        );
      case AppThemeType.azul:
        return _buildLightTheme(
          primary: _azulPrimary,
          secondary: _azulSecondary,
          accent: _azulAccent,
          light: _azulLight,
          dark: _azulDark,
          name: 'Azul',
        );
    }
  }

  /// Obtiene el tema oscuro para el tipo especificado
  static ThemeData getDarkTheme(AppThemeType type) {
    switch (type) {
      case AppThemeType.guinda:
        return _buildDarkTheme(
          primary: _guindaPrimary,
          secondary: _guindaSecondary,
          accent: _guindaAccent,
          light: _guindaLight,
          dark: _guindaDark,
          name: 'Guinda',
        );
      case AppThemeType.azul:
        return _buildDarkTheme(
          primary: _azulPrimary,
          secondary: _azulSecondary,
          accent: _azulAccent,
          light: _azulLight,
          dark: _azulDark,
          name: 'Azul',
        );
    }
  }

  /// Construye un tema claro
  static ThemeData _buildLightTheme({
    required Color primary,
    required Color secondary,
    required Color accent,
    required Color light,
    required Color dark,
    required String name,
  }) {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: ColorScheme.light(
        primary: primary,
        secondary: secondary,
        tertiary: accent,
        surface: Colors.white,
        onPrimary: Colors.white,
        onSecondary: Colors.white,
        onSurface: Colors.black87,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: primary,
        foregroundColor: Colors.white,
        elevation: 2,
        centerTitle: true,
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: accent,
        foregroundColor: Colors.white,
      ),
      cardTheme: CardThemeData(
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: primary,
          side: BorderSide(color: primary),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return accent;
          }
          return Colors.grey;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return light.withOpacity(0.5);
          }
          return Colors.grey.withOpacity(0.3);
        }),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: primary,
        thumbColor: accent,
        inactiveTrackColor: light.withOpacity(0.3),
      ),
      iconTheme: IconThemeData(color: primary),
      dividerTheme: DividerThemeData(color: Colors.grey.shade300),
    );
  }

  /// Construye un tema oscuro
  static ThemeData _buildDarkTheme({
    required Color primary,
    required Color secondary,
    required Color accent,
    required Color light,
    required Color dark,
    required String name,
  }) {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: ColorScheme.dark(
        primary: light,
        secondary: secondary,
        tertiary: accent,
        surface: const Color(0xFF1E1E1E),
        onPrimary: Colors.white,
        onSecondary: Colors.white,
        onSurface: Colors.white,
      ),
      scaffoldBackgroundColor: const Color(0xFF121212),
      appBarTheme: AppBarTheme(
        backgroundColor: dark,
        foregroundColor: Colors.white,
        elevation: 2,
        centerTitle: true,
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: accent,
        foregroundColor: Colors.white,
      ),
      cardTheme: CardThemeData(
        elevation: 2,
        color: const Color(0xFF2D2D2D),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: light,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: light,
          side: BorderSide(color: light),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return accent;
          }
          return Colors.grey;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return light.withOpacity(0.5);
          }
          return Colors.grey.withOpacity(0.3);
        }),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: light,
        thumbColor: accent,
        inactiveTrackColor: secondary.withOpacity(0.3),
      ),
      iconTheme: IconThemeData(color: light),
      dividerTheme: DividerThemeData(color: Colors.grey.shade700),
    );
  }
}
