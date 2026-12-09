import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'app/app.dart';
import 'app/theme/theme_notifier.dart';
import 'app/theme/theme_palette.dart';
import 'app/theme/theme_preferences.dart';
import 'core/services/firebase_bootstrap.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Cap decoded image cache memory so low-RAM Android devices stay smooth
  PaintingBinding.instance.imageCache.maximumSizeBytes = 100 << 20;

  // Configure modern edge-to-edge transparent system bars
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
  );

  // Kick off Firebase initialization safely without blocking first-frame render.
  // On Android, native FirebaseInitProvider already initializes [DEFAULT].
  unawaited(FirebaseBootstrap.ensureInitialized());

  // Single SharedPreferences pass for saved theme preset & brightness mode
  ThemePreset initialPreset = AppThemePresets.defaultIndigoGradient;
  ThemeMode initialMode = ThemeMode.light;
  bool preloadedTheme = false;
  try {
    final saved = await ThemePreferences.loadInitial();
    initialPreset = AppThemePresets.findById(saved.presetId);
    initialMode = saved.themeMode;
    preloadedTheme = true;
  } catch (e) {
    debugPrint('Theme pre-load warning: $e');
  }

  runApp(
    ProviderScope(
      overrides: [
        initialThemePresetProvider.overrideWithValue(initialPreset),
        initialThemeModeProvider.overrideWithValue(initialMode),
        hasPreloadedThemeProvider.overrideWithValue(preloadedTheme),
      ],
      child: const LovioApp(),
    ),
  );
}
