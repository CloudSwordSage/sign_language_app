import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'screens/home_screen.dart';
import 'screens/camera_screen.dart';
import 'screens/history_screen.dart';
import 'screens/settings_screen.dart';
import 'services/translation_service.dart';
import 'services/tts_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => TtsService()),
        ChangeNotifierProxyProvider<TtsService, TranslationService>(
          create: (_) => TranslationService(),
          update: (_, ttsService, translationService) {
            final service = translationService ?? TranslationService();
            service.init(ttsService);
            return service;
          },
        ),
      ],
      child: const SignLanguageApp(),
    ),
  );
}

class SignLanguageApp extends StatelessWidget {
  const SignLanguageApp({super.key});

  // ── Claude (Anthropic) Design System ──────────────────────────
  static const _primary = Color(0xFFC96442);        // Terracotta
  static const _primaryLight = Color(0xFFD97757);  // Light Terracotta
  static const _surface = Color(0xFFF5F4ED);        // Parchment
  static const _surfaceContainer = Color(0xFFE8E6DC); // Warm Sand
  static const _surfaceContainerLow = Color(0xFFF0EEE6); // Border Cream
  static const _surfaceDark = Color(0xFF30302E);    // Dark Surface
  static const _onSurface = Color(0xFF141413);       // Near-Black
  static const _onSurfaceVariant = Color(0xFF5E5D59); // Stone Gray
  static const _onDark = Color(0xFFFAF9F5);          // Ivory
  static const _error = Color(0xFFB53333);

  ThemeData _buildTheme(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: _primary,
      onPrimary: _onDark,
      primaryContainer: _primaryLight.withOpacity(0.15),
      onPrimaryContainer: _primary,
      secondary: Color(0xFF8B7355), // Warm Brown
      onSecondary: _onDark,
      secondaryContainer: Color(0xFFE8E0D0),
      onSecondaryContainer: Color(0xFF4A3F2F),
      tertiary: Color(0xFF6B8F71), // Sage Green
      onTertiary: _onDark,
      tertiaryContainer: Color(0xFFD4E8D7),
      onTertiaryContainer: Color(0xFF2D4A32),
      error: _error,
      onError: _onDark,
      errorContainer: Color(0xFFE8D0D0),
      onErrorContainer: _error,
      surface: isDark ? _surfaceDark : _surface,
      onSurface: isDark ? _onDark : _onSurface,
      surfaceContainerHighest: isDark
          ? const Color(0xFF3A3A38)
          : _surfaceContainer,
      surfaceContainerHigh: isDark
          ? const Color(0xFF353533)
          : const Color(0xFFEBE9E0),
      surfaceContainerLow: isDark
          ? const Color(0xFF252523)
          : _surfaceContainerLow,
      surfaceContainer: isDark
          ? const Color(0xFF2E2E2C)
          : _surfaceContainer,
      outline: isDark
          ? const Color(0xFF5A5955)
          : const Color(0xFF87867F),
      outlineVariant: isDark
          ? const Color(0xFF3E3E3C)
          : const Color(0xFFCACAC3),
    );

    return ThemeData(
      colorScheme: colorScheme,
      useMaterial3: true,
      scaffoldBackgroundColor: isDark ? _surfaceDark : _surface,
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: 'Georgia',
          fontSize: 20,
          fontWeight: FontWeight.w500,
          color: isDark ? _onDark : _onSurface,
        ),
        iconTheme: IconThemeData(
          color: isDark ? _onDark : _onSurface,
        ),
      ),
      textTheme: TextTheme(
        // 标题使用 Georgia 衬线体，weight 500
        headlineLarge: TextStyle(
          fontFamily: 'Georgia',
          fontWeight: FontWeight.w500,
          color: isDark ? _onDark : _onSurface,
          fontSize: 32,
        ),
        headlineMedium: TextStyle(
          fontFamily: 'Georgia',
          fontWeight: FontWeight.w500,
          color: isDark ? _onDark : _onSurface,
          fontSize: 28,
        ),
        headlineSmall: TextStyle(
          fontFamily: 'Georgia',
          fontWeight: FontWeight.w500,
          color: isDark ? _onDark : _onSurface,
          fontSize: 24,
        ),
        titleLarge: TextStyle(
          fontFamily: 'Georgia',
          fontWeight: FontWeight.w500,
          color: isDark ? _onDark : _onSurface,
          fontSize: 22,
        ),
        titleMedium: TextStyle(
          fontWeight: FontWeight.w500,
          color: isDark ? _onDark : _onSurface,
          fontSize: 16,
        ),
        titleSmall: TextStyle(
          fontWeight: FontWeight.w500,
          color: isDark ? _onDark : _onSurface,
          fontSize: 14,
        ),
        // 正文使用系统无衬线字体
        bodyLarge: TextStyle(
          color: isDark ? _onDark : _onSurface,
          fontSize: 16,
        ),
        bodyMedium: TextStyle(
          color: isDark ? _onDark : _onSurface,
          fontSize: 14,
        ),
        bodySmall: TextStyle(
          color: isDark ? const Color(0xFFB0AEA5) : _onSurfaceVariant,
          fontSize: 12,
        ),
        labelLarge: TextStyle(
          fontWeight: FontWeight.w500,
          color: isDark ? _onDark : _onSurface,
          fontSize: 14,
        ),
        labelMedium: TextStyle(
          fontWeight: FontWeight.w500,
          color: isDark ? const Color(0xFFB0AEA5) : _onSurfaceVariant,
          fontSize: 12,
        ),
        labelSmall: TextStyle(
          fontWeight: FontWeight.w400,
          color: isDark ? const Color(0xFFB0AEA5) : _onSurfaceVariant,
          fontSize: 11,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: isDark ? const Color(0xFF252523) : _surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: isDark
                ? const Color(0xFF3E3E3C)
                : const Color(0xFFE0DED6),
            width: 1,
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: _primary,
          foregroundColor: _onDark,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: _primary,
          foregroundColor: _onDark,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: _primary,
          side: const BorderSide(color: Color(0xFFD9D7CF), width: 1),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return _primary;
          return isDark ? const Color(0xFF87867F) : const Color(0xFFCACAC3);
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return _primary.withOpacity(0.3);
          }
          return isDark
              ? const Color(0xFF3E3E3C)
              : const Color(0xFFE0DED6);
        }),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: _primary,
        thumbColor: _primary,
        inactiveTrackColor: isDark
            ? const Color(0xFF3E3E3C)
            : const Color(0xFFE0DED6),
        overlayColor: _primary.withOpacity(0.12),
      ),
      dividerTheme: DividerThemeData(
        color: isDark
            ? const Color(0xFF3E3E3C)
            : const Color(0xFFE0DED6),
        thickness: 1,
        space: 1,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: isDark ? _surfaceDark : _surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: isDark ? const Color(0xFF3A3A38) : _onSurface,
        contentTextStyle: const TextStyle(color: _onDark),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '手语翻译',
      debugShowCheckedModeBanner: false,
      theme: _buildTheme(Brightness.light),
      darkTheme: _buildTheme(Brightness.dark),
      themeMode: ThemeMode.system,
      initialRoute: '/',
      routes: {
        '/': (context) => const HomeScreen(),
        '/camera': (context) => const CameraScreen(),
        '/history': (context) => const HistoryScreen(),
        '/settings': (context) => const SettingsScreen(),
      },
    );
  }
}
