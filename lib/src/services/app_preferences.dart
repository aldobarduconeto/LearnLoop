import 'package:flutter/material.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'app_settings.dart';

final appPreferencesProvider = ChangeNotifierProvider(
  (ref) => AppPreferences(),
);

enum AppThemeMode {
  system('Sistema', 'Acompanha o tema do sistema', Icons.brightness_auto_outlined),
  light('Claro', 'Visual claro e brilhante', Icons.light_mode_outlined),
  dark('Escuro', 'Grafite e ardósia confortáveis', Icons.dark_mode_outlined),
  oled('Escuro OLED', 'Preto absoluto (#000000) para telas OLED', Icons.contrast_rounded);

  final String label;
  final String description;
  final IconData icon;
  const AppThemeMode(this.label, this.description, this.icon);

  ThemeMode get flutterThemeMode {
    switch (this) {
      case AppThemeMode.light:
        return ThemeMode.light;
      case AppThemeMode.dark:
      case AppThemeMode.oled:
        return ThemeMode.dark;
      case AppThemeMode.system:
        return ThemeMode.system;
    }
  }
}

enum StudyFlowsViewMode {
  auto('Automático', 'Grade quando houver muitos estudos, lista se forem poucos', Icons.auto_awesome_mosaic_outlined),
  grid('Grade de Cards', 'Mostra todos os estudos em cards lado a lado', Icons.grid_view_rounded),
  list('Lista Compacta', 'Mostra os estudos em lista vertical detalhada', Icons.view_agenda_outlined);

  final String label;
  final String description;
  final IconData icon;
  const StudyFlowsViewMode(this.label, this.description, this.icon);
}

class AppPreferences extends ChangeNotifier {
  AppThemeMode appTheme = AppThemeMode.system;
  StudyFlowsViewMode studyFlowsView = StudyFlowsViewMode.auto;
  double textScale = 1;
  bool reduceMotion = false;
  bool muscleMemory = false;
  String language = 'Português';
  bool ready = false;
  String? error;

  ThemeMode get themeMode => appTheme.flutterThemeMode;

  AppPreferences() {
    load();
  }

  Future<void> load() async {
    try {
      final prefs = await AppSettings.getInstance();
      final mode = prefs.getString('appearance_theme_mode') ??
          prefs.getString('appearance_theme');
      if (mode != null) {
        appTheme = AppThemeMode.values.where((v) => v.name == mode).firstOrNull ??
            (mode == 'dark'
                ? AppThemeMode.dark
                : mode == 'light'
                    ? AppThemeMode.light
                    : AppThemeMode.system);
      }
      final viewStr = prefs.getString('studyflows_view_mode');
      if (viewStr != null) {
        studyFlowsView = StudyFlowsViewMode.values
                .where((v) => v.name == viewStr)
                .firstOrNull ??
            StudyFlowsViewMode.auto;
      }
      textScale = (prefs.getDouble('appearance_text_scale') ?? 1).clamp(
        0.85,
        1.4,
      );
      reduceMotion = prefs.getBool('appearance_reduce_motion') ?? false;
      muscleMemory = prefs.getBool('exercise_muscle_memory') ?? false;
      language = prefs.getString('default_language') ?? 'Português';
      error = null;
    } catch (_) {
      error = 'Não foi possível carregar suas preferências.';
    }
    ready = true;
    notifyListeners();
  }

  Future<void> update({
    AppThemeMode? theme,
    StudyFlowsViewMode? viewMode,
    double? scale,
    bool? motion,
    bool? muscleMemory,
    String? contentLanguage,
  }) async {
    final prefs = await AppSettings.getInstance();
    var changed = false;
    if (theme != null && theme != appTheme) {
      await prefs.setString('appearance_theme_mode', theme.name);
      await prefs.setString('appearance_theme', theme.flutterThemeMode.name);
      appTheme = theme;
      changed = true;
    }
    if (viewMode != null && viewMode != studyFlowsView) {
      await prefs.setString('studyflows_view_mode', viewMode.name);
      studyFlowsView = viewMode;
      changed = true;
    }
    if (scale != null && scale != textScale) {
      if (!await prefs.setDouble('appearance_text_scale', scale))
        throw StateError('Falha ao salvar tamanho');
      textScale = scale;
      changed = true;
    }
    if (motion != null && motion != reduceMotion) {
      if (!await prefs.setBool('appearance_reduce_motion', motion))
        throw StateError('Falha ao salvar movimento');
      reduceMotion = motion;
      changed = true;
    }
    if (muscleMemory != null && muscleMemory != this.muscleMemory) {
      if (!await prefs.setBool('exercise_muscle_memory', muscleMemory))
        throw StateError('Falha ao salvar memória muscular');
      this.muscleMemory = muscleMemory;
      changed = true;
    }
    if (contentLanguage != null && contentLanguage != language) {
      if (!await prefs.setString('default_language', contentLanguage))
        throw StateError('Falha ao salvar idioma');
      language = contentLanguage;
      changed = true;
    }
    if (changed) notifyListeners();
  }

  Future<void> reset() async {
    await update(
      theme: AppThemeMode.system,
      viewMode: StudyFlowsViewMode.auto,
      scale: 1,
      motion: false,
      muscleMemory: false,
      contentLanguage: 'Português',
    );
  }
}
