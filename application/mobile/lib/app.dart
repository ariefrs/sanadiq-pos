import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/config/app_config.dart';
import 'core/providers.dart';
import 'core/theme/app_colors.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/brand_logo.dart';
import 'features/auth/auth_controller.dart';
import 'features/auth/device_selection_screen.dart';
import 'features/auth/login_screen.dart';
import 'features/onboarding/onboarding_screen.dart';
import 'features/shell/app_shell.dart';

/// Navigator root dipakai untuk menampilkan dialog pembaruan dari mana pun,
/// termasuk saat `_Splash` sudah berganti layar oleh resolusi auth.
final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>();

class SanadiqPosApp extends ConsumerWidget {
  const SanadiqPosApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authControllerProvider);

    return MaterialApp(
      title: 'SNDQ',
      navigatorKey: rootNavigatorKey,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: ThemeMode.light,
      home: switch (auth.status) {
        AuthStatus.unknown => const _Splash(),
        AuthStatus.authenticated => const AppShell(),
        AuthStatus.unauthenticated => const _UnauthenticatedGate(),
        AuthStatus.selectingDevice => const DeviceSelectionScreen(),
      },
    );
  }
}

class _Splash extends StatelessWidget {
  const _Splash();
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.midnight,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            BrandLogo.full(height: 150, onDark: true),
            const SizedBox(height: 24),
            const SizedBox(
              height: 22,
              width: 22,
              child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.cloudWhite),
            ),
            const SizedBox(height: 20),
            Text(
              'v${AppConfig.appVersion} (${AppConfig.buildNumber})',
              style: TextStyle(
                color: AppColors.cloudWhite.withValues(alpha: 0.55),
                fontSize: 12,
                letterSpacing: 0.3,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Menentukan apakah onboarding perlu ditampilkan sebelum layar login.
class _UnauthenticatedGate extends ConsumerWidget {
  const _UnauthenticatedGate();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final done = ref.watch(onboardingDoneProvider);

    return done.when(
      loading: () => const _Splash(),
      error: (_, __) => const LoginScreen(),
      data: (seen) {
        if (seen) return const LoginScreen();
        return OnboardingScreen(
          onFinish: () => ref.invalidate(onboardingDoneProvider),
        );
      },
    );
  }
}
