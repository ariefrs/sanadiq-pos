import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/config/app_config.dart';
import 'core/providers.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_colors.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/auth_controller.dart';

class SndqAdminApp extends ConsumerWidget {
  const SndqAdminApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    final authStatus = ref.watch(authControllerProvider).status;
    final router = ref.watch(routerProvider);

    // Logout otomatis saat API mengembalikan 401 (token tidak sah/kadaluarsa).
    ref.listen<int>(unauthorizedSignalProvider, (prev, next) {
      if (next > (prev ?? 0)) {
        ref.read(authControllerProvider.notifier).logout();
      }
    });

    // Splash saat sesi sedang dipulihkan.
    if (authStatus == AuthStatus.unknown) {
      return MaterialApp(
        title: AppConfig.appName,
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        themeMode: themeMode,
        home: const _SplashScreen(),
      );
    }

    return MaterialApp.router(
      title: AppConfig.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: themeMode,
      routerConfig: router,
    );
  }
}

class _SplashScreen extends StatelessWidget {
  const _SplashScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Image.asset('assets/images/sndq_logo.png', width: 160, height: 134),
            const SizedBox(height: 20),
            Text(
              AppConfig.appName,
              style: const TextStyle(
                fontFamily: 'Plus Jakarta Sans',
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: AppColors.onSurface,
              ),
            ),
            const SizedBox(height: 16),
            const CircularProgressIndicator(strokeWidth: 2),
          ],
        ),
      ),
    );
  }
}