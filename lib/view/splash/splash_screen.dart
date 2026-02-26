import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../services/auth_service.dart';
import '../../services/session_service.dart';

enum SplashDestination { authenticated, unauthenticated }

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key, required this.onFinished});

  final ValueChanged<SplashDestination> onFinished;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<_SplashController>(
      create: (_) => _SplashController(onFinished: onFinished),
      child: Consumer<_SplashController>(
        builder: (context, controller, child) {
          final textTheme = Theme.of(context).textTheme;
          return Scaffold(
            body: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Theme.of(
                      context,
                    ).colorScheme.primaryContainer.withValues(alpha: 0.95),
                    Theme.of(context).colorScheme.surface,
                  ],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AnimatedOpacity(
                      opacity: controller.animateIn ? 1 : 0.25,
                      duration: const Duration(milliseconds: 700),
                      curve: Curves.easeOutCubic,
                      child: AnimatedScale(
                        scale: controller.animateIn ? 1 : 0.76,
                        duration: const Duration(milliseconds: 900),
                        curve: Curves.easeOutBack,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(28),
                          child: Image.asset(
                            'assets/icons/icons.png',
                            width: 120,
                            height: 120,
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _SplashController extends ChangeNotifier {
  _SplashController({required this.onFinished}) {
    _bootstrap();
  }

  final ValueChanged<SplashDestination> onFinished;
  bool animateIn = false;

  Future<void> _bootstrap() async {
    await Future<void>.delayed(Duration.zero);
    animateIn = true;
    notifyListeners();

    await Future<void>.delayed(const Duration(milliseconds: 1700));
    final hasSavedLogin = await SessionService.instance.hasSavedLoginState();
    final hasValidSession = await SessionService.instance.isSessionValidFor(
      AuthService.instance.currentUser,
    );
    onFinished(
      hasSavedLogin && hasValidSession
          ? SplashDestination.authenticated
          : SplashDestination.unauthenticated,
    );
  }
}
