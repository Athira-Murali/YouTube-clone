import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';

import 'services/background_download_service.dart';
import 'theme/app_themes.dart';
import 'theme/theme_controller.dart';
import 'view/auth_gate.dart';
import 'view/home/app_tab.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  await BackgroundDownloadService.instance.initialize();
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  late final ThemeController _themeController;

  @override
  void initState() {
    super.initState();
    _themeController = ThemeController();
  }

  @override
  void dispose() {
    _themeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppThemeScope(
      controller: _themeController,
      child: ValueListenableBuilder<ThemeMode>(
        valueListenable: _themeController,
        builder: (context, themeMode, child) {
          return MaterialApp(
            debugShowCheckedModeBanner: false,
            themeMode: themeMode,
            theme: AppThemes.light,
            darkTheme: AppThemes.dark,
            onGenerateRoute: (settings) {
              final initialTab = AppTabX.fromRouteName(settings.name);
              return MaterialPageRoute(
                settings: settings,
                builder: (_) => AuthGate(initialTab: initialTab),
              );
            },
            initialRoute: '/',
          );
        },
      ),
    );
  }
}
