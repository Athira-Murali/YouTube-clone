import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';

import 'services/background_download_service.dart';
import 'theme/app_themes.dart';
import 'theme/theme_controller.dart';
import 'view/home/home_page.dart';
import 'view/login/widgets/email_text.dart';
import 'view/splash/splash_screen.dart';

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
  SplashDestination? _destination;

  @override
  void initState() {
    super.initState();
    _themeController = ThemeController();
    _themeController.loadSavedThemeMode();
  }

  @override
  void dispose() {
    _themeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<ThemeController>.value(
      value: _themeController,
      child: Consumer<ThemeController>(
        builder: (context, controller, child) {
          return ValueListenableBuilder<ThemeMode>(
            valueListenable: controller,
            builder: (context, themeMode, child) {
              return MaterialApp(
                debugShowCheckedModeBanner: false,
                themeMode: themeMode,
                theme: AppThemes.light,
                darkTheme: AppThemes.dark,
                home: Navigator(
                  pages: [
                    if (_destination == null)
                      _FadeSlidePage(
                        key: const ValueKey('splash'),
                        child: SplashScreen(
                          onFinished: (destination) {
                            if (!mounted) return;
                            setState(() {
                              _destination = destination;
                            });
                          },
                        ),
                      ),
                    if (_destination == SplashDestination.authenticated)
                      const _FadeSlidePage(
                        key: ValueKey('home'),
                        child: HomePage(),
                      ),
                    if (_destination == SplashDestination.unauthenticated)
                      const _FadeSlidePage(
                        key: ValueKey('login'),
                        child: EmailAuthPage(),
                      ),
                  ],
                  onDidRemovePage: (page) {},
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _FadeSlidePage extends Page<void> {
  const _FadeSlidePage({required this.child, super.key});

  final Widget child;

  @override
  Route<void> createRoute(BuildContext context) {
    return PageRouteBuilder<void>(
      settings: this,
      transitionDuration: const Duration(milliseconds: 420),
      reverseTransitionDuration: const Duration(milliseconds: 300),
      pageBuilder: (context, animation, secondaryAnimation) => child,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        final fade = CurvedAnimation(parent: animation, curve: Curves.easeOut);
        final slide = Tween<Offset>(
          begin: const Offset(0.035, 0),
          end: Offset.zero,
        ).animate(
          CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
        );
        return FadeTransition(
          opacity: fade,
          child: SlideTransition(position: slide, child: child),
        );
      },
    );
  }
}
