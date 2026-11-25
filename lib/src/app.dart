import 'views/dialogs/welcome_dialog.dart';
import 'views/local_ai_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'app_theme.dart';
import 'providers.dart';
import 'services/app_preferences.dart';
import 'services/lan_sync_service.dart';
import 'services/learning_progress.dart';
import 'services/study_reminder_service.dart';
import 'views/courses_view.dart';
import 'views/direito_desenhado.dart';
import 'views/learning_hub.dart';
import 'views/lessons.dart';
import 'views/levels.dart';
import 'views/podcasts.dart';
import 'views/summary.dart';
import 'views/exercises.dart';
import 'views/flashcards.dart';
import 'views/focus_session.dart';
import 'views/study_flows.dart';
import 'views/settings.dart';
import 'views/statistics_page.dart';
import 'views/widgets/workspace_shell.dart';
import 'views/widgets/desktop_window_frame.dart';

bool _isLawStudyFlowSelected(WidgetRef ref) =>
    ref.watch(isLawStudyFlowSelectedProvider);

class App extends ConsumerStatefulWidget {
  const App({super.key});
  @override
  ConsumerState<App> createState() => AppState();
}

class _WorkspaceRouteObserver extends NavigatorObserver {
  final showWorkspaceHeader = ValueNotifier(true);

  @override
  void didChangeTop(Route<dynamic> topRoute, Route<dynamic>? previousTopRoute) {
    if (topRoute is! PageRoute<dynamic>) return;
    final integrated = topRoute.isFirst;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (navigator?.mounted == true && topRoute.isActive) {
        showWorkspaceHeader.value = integrated;
      }
    });
  }
}

class AppState extends ConsumerState<App> with WidgetsBindingObserver {
  static final _lightTheme = AppTheme.light();
  static final _darkTheme = AppTheme.dark();
  static final _oledTheme = AppTheme.dark(oled: true);

  int _index = 0;
  bool _checkedWelcome = false;
  final _visited = <int>{0};
  final _messenger = GlobalKey<ScaffoldMessengerState>();
  final _workspaceRoutes = _WorkspaceRouteObserver();
  void _select(int index) {
    if (index == _index) return;
    setState(() {
      _index = index;
      _visited.add(index);
    });
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _workspaceRoutes.showWorkspaceHeader.dispose();
    final muscle = ref.read(appPreferencesProvider).muscleMemory;
    ref
        .read(learningProgressProvider)
        .cleanOrResetExerciseSelections(muscleMemory: muscle);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.read(learningProgressProvider).refreshDate();
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached ||
        state == AppLifecycleState.hidden) {
      final muscle = ref.read(appPreferencesProvider).muscleMemory;
      ref
          .read(learningProgressProvider)
          .cleanOrResetExerciseSelections(muscleMemory: muscle);
    }
  }

  bool _refreshing = false;
  Future<void> _refresh() async {
    if (_refreshing) return;
    _refreshing = true;
    try {
      await refreshStudyContent(ref, includeFiles: true);
    } catch (_) {
      _messenger.currentState?.showSnackBar(
        const SnackBar(
          content: Text(
            'Não foi possível atualizar a biblioteca. Tente novamente.',
          ),
        ),
      );
    } finally {
      _refreshing = false;
    }
  }

  void _open(BuildContext context, String title, Widget page) =>
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => Scaffold(
            appBar: AppBar(title: Text(title)),
            body: page,
          ),
        ),
      );
  @override
  Widget build(BuildContext context) {
    ref.listen(studyReminderProvider.select((s) => s.openStudyRequest), (
      _,
      next,
    ) {
      if (next > 0) _select(0);
    });
    ref.listen(
      learningProgressProvider.select(
        (p) => p.ready ? p.achievements.level : null,
      ),
      (previous, next) {
        if (previous != null && next != null && next > previous)
          _messenger.currentState?.showSnackBar(
            SnackBar(
              content: Text(
                'Você chegou ao nível $next! Continue sua jornada de estudo.',
              ),
            ),
          );
      },
    );
    ref.listen(lanSyncProvider.select((sync) => sync.revision), (
      previous,
      next,
    ) {
      if (previous != next) _refresh();
    });
    final (appTheme, textScale, reduceMotion) = ref.watch(
      appPreferencesProvider.select(
        (p) => (p.appTheme, p.textScale, p.reduceMotion),
      ),
    );
    return MaterialApp(
      title: 'LearnLoop',
      debugShowCheckedModeBanner: false,
      scaffoldMessengerKey: _messenger,
      navigatorObservers: usesDesktopWindowFrame
          ? [_workspaceRoutes]
          : const [],
      theme: _lightTheme,
      darkTheme: appTheme == AppThemeMode.oled ? _oledTheme : _darkTheme,
      themeMode: appTheme.flutterThemeMode,
      themeAnimationDuration: reduceMotion
          ? Duration.zero
          : const Duration(milliseconds: 200),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(
            MediaQuery.textScalerOf(context).scale(1) * textScale,
          ),
          disableAnimations:
              reduceMotion || MediaQuery.of(context).disableAnimations,
        ),
        child: usesDesktopWindowFrame
            ? ValueListenableBuilder<bool>(
                valueListenable: _workspaceRoutes.showWorkspaceHeader,
                child: child,
                builder: (context, integrated, navigator) =>
                    DesktopWindowFrame.wrap(
                      context,
                      navigator,
                      integrated: integrated,
                    ),
              )
            : child!,
      ),
      home: Builder(
        builder: (context) {
          if (!_checkedWelcome) {
            _checkedWelcome = true;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (context.mounted) {
                WelcomeDialog.showIfNeeded(context).catchError((Object _) {});
              }
            });
          }
          return WorkspaceShell(
            index: _index,
            visited: _visited,
            onSelect: _select,
            onAssistant: () => _select(4),
            onSettings: () => Navigator.of(
              context,
            ).push(MaterialPageRoute(builder: (_) => const Settings())),
            onLevels: () =>
                _open(context, 'Níveis e conquistas', const Levels()),
            onStatistics: () => _select(3),
            onRefresh: _refresh,
            onFocus: () => Navigator.of(
              context,
            ).push(MaterialPageRoute(builder: (_) => const FocusSession())),
            pages: [
              StudyFlows(
                onShowLevels: () =>
                    _open(context, 'Níveis e conquistas', const Levels()),
              ),
              const LearningHub(
                practice: true,
                sections: [
                  HubSection(
                    'Exercícios',
                    Icons.fact_check_outlined,
                    Exercises(showFilter: false),
                  ),
                  HubSection(
                    'Flashcards',
                    Icons.style_outlined,
                    Flashcards(showFilter: false),
                  ),
                  HubSection(
                    'Aulas',
                    Icons.play_lesson_outlined,
                    Lessons(),
                    filterByFlow: false,
                  ),
                  HubSection(
                    'Direito',
                    Icons.gavel_outlined,
                    DireitoDesenhadoStudyPage(),
                    isVisible: _isLawStudyFlowSelected,
                  ),
                ],
              ),
              const LearningHub(
                sections: [
                  HubSection(
                    'Textos',
                    Icons.article_outlined,
                    Summary(showFilter: false),
                  ),
                  HubSection(
                    'Podcasts',
                    Icons.podcasts,
                    Podcasts(showFilter: false),
                  ),
                  HubSection(
                    'Cursos',
                    Icons.school_outlined,
                    CoursesView(showFilter: false),
                  ),
                ],
              ),
              const StatisticsPage(showAppBar: false),
              const LocalAiPage(showAppBar: false),
            ],
          );
        },
      ),
    );
  }
}
