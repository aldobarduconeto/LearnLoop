import 'src/app.dart';
import 'src/services/app_store.dart';
import 'package:flutter/material.dart';
import 'src/services/app_settings.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:window_manager/window_manager.dart';
import 'src/views/widgets/desktop_window_frame.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (usesDesktopWindowFrame) {
    await windowManager.ensureInitialized();
    await windowManager.setTitleBarStyle(
      TitleBarStyle.hidden,
      windowButtonVisibility: false,
    );
  }

  runApp(const ProviderScope(child: AppBootstrap()));
}

class AppBootstrap extends StatefulWidget {
  const AppBootstrap({super.key});

  @override
  State<AppBootstrap> createState() => _AppBootstrapState();
}

class _AppBootstrapState extends State<AppBootstrap> {
  late Future<void> _databaseReady = _initializeDatabase();

  Future<void> _initializeDatabase() async {
    await AppStore.instance.records;
    await AppSettings.getInstance();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<void>(
      future: _databaseReady,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return MaterialApp(
            builder: DesktopWindowFrame.wrap,
            home: const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            ),
          );
        }
        if (snapshot.hasError) {
          return MaterialApp(
            builder: DesktopWindowFrame.wrap,
            home: Scaffold(
              body: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.storage_rounded, size: 48),
                      const SizedBox(height: 16),
                      const Text(
                        'Não foi possível inicializar o banco de dados.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      SelectableText(
                        snapshot.error.toString(),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      FilledButton(
                        onPressed: () => setState(() {
                          _databaseReady = _initializeDatabase();
                        }),
                        child: const Text('Tentar novamente'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }
        return const App();
      },
    );
  }
}
